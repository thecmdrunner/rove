/* A stand-in for the iPad side of Henge's display, for tests without an iPad.
 * SPDX-License-Identifier: GPL-2.0
 *
 * Preload it into Phoc. It answers for /dev/henge-metal, draws the packets that
 * Phoc sends the way Henge's Metal shader does (devices/wayland_metal.m), and
 * keeps the picture in $HENGE_STUB/frame: width, height, frames, rejected
 * packets as uint32, then BGRA pixels. Write "1032 1376 2" to $HENGE_STUB/size
 * to rotate or resize the screen.
 *
 * Registers are a page without access rights. Each load or store faults, and
 * the handler carries it out, as Henge does for its virtual machine.
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <fcntl.h>
#include <pthread.h>
#include <signal.h>
#include <stdarg.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <ucontext.h>
#include <unistd.h>
#include "metal-wire.h"

#define DEVICE "/dev/henge-metal"

static struct { uint32_t width, height, frames, rejected, pixels[HM_MAX_PIXELS]; } *screen;
static uint32_t *desktop; /* what the packets draw on, shown on present */
static uint8_t *registers, *upload, *cache;
static uint32_t cached[HM_SLOTS], mode, rows;
static _Atomic uint32_t viewport;
static int device = -1, host = -1;
static long page;

static void draw(const struct hm_packet *packet, const struct hm_draw *d) {
    for (uint32_t y = 0; y < d->height; y++) {
        uint32_t *to = desktop + (size_t)(d->y + y) * screen->width + d->x;
        for (uint32_t x = 0; x < d->width; x++) {
            uint32_t p = d->bgra;
            if (d->flags & HM_CACHED) p = ((uint32_t *)cache)[d->offset / 4 + y * d->bgra + x];
            else if (!(d->flags & HM_SOLID)) p = ((const uint32_t *)packet)[d->offset / 4 + y * d->width + x];
            if (d->flags & HM_SWAP_RB) p = (p & 0xff00ff00) | (p >> 16 & 255) | (p & 255) << 16;
            if (d->flags & HM_OPAQUE) p |= 0xff000000;
            uint32_t a = (p >> 24) * d->alpha / 255, out = 0xff000000;
            if (d->flags & HM_COPY) a = 255;
            for (int shift = 0; shift < 24; shift += 8) {
                uint32_t c = (p >> shift & 255) * d->alpha / 255 + (to[x] >> shift & 255) * (255 - a) / 255;
                out |= (c > 255 ? 255 : c) << shift;
            }
            to[x] = out;
        }
    }
}

/* The checks of valid_packet() in Henge, which drops a bad packet silently. */
static int valid(const struct hm_packet *packet, size_t length) {
    if (length < sizeof *packet || length > HM_CAPACITY || packet->count > HM_MAX_DRAWS) return 0;
    for (uint32_t i = 0; i < packet->count; i++) {
        const struct hm_draw *d = &packet->draws[i];
        if (!d->width || d->width > screen->width || d->x > screen->width - d->width ||
            !d->height || d->height > screen->height || d->y > screen->height - d->height || d->alpha > 255)
            return 0;
        if (d->flags & HM_CACHED) {
            uint32_t slot = d->offset / HM_SLOT_BYTES, start = d->offset % HM_SLOT_BYTES;
            if (slot >= HM_SLOTS || d->bgra < d->width || d->bgra > HM_WIDTH ||
                start + 4 * (d->bgra * (d->height - 1) + d->width) > cached[slot]) return 0;
        } else if (!(d->flags & HM_SOLID) && (d->offset < sizeof *packet || d->offset > length ||
                   4 * d->width * d->height > length - d->offset)) return 0;
    }
    return 1;
}

static uint32_t load(uint32_t reg) {
    switch (reg) {
    case 0: return HM_MAGIC;
    case HM_VIEWPORT: return viewport & ~HM_RETINA;
    case HM_SCALED_VIEWPORT: return viewport;
    case HM_OUTPUT: return mode;
    case HM_CAPTURE_ROW: return rows;
    case 4:
        if (4 * (size_t)screen->width * screen->height > HM_CAPACITY - sizeof(struct hm_packet)) return 0;
        memcpy(upload + sizeof(struct hm_packet), desktop, 4 * (size_t)screen->width * screen->height);
        return 1;
    }
    return 0;
}

static void store(uint32_t reg, uint32_t value) {
    struct hm_packet *packet = (struct hm_packet *)upload;
    if (reg == 0) {
        if (!valid(packet, value & ~HM_PRESENT)) { screen->rejected++; return; }
        for (uint32_t i = 0; i < packet->count; i++) draw(packet, &packet->draws[i]);
        if (value & HM_PRESENT) {
            memcpy(screen->pixels, desktop, 4 * (size_t)screen->width * screen->height);
            screen->frames++;
        }
    } else if (reg >= HM_SLOT_REG && reg < HM_SLOT_REG + 4 * HM_SLOTS) {
        uint32_t slot = (reg - HM_SLOT_REG) / 4;
        memcpy(cache + slot * HM_SLOT_BYTES, packet->pixels, value);
        cached[slot] = value;
    } else if (reg == HM_OUTPUT && hm_valid_size(value >> 16, value & 0xffff)) {
        mode = value;
        screen->width = value >> 16;
        screen->height = value & 0xffff;
        memset(desktop, 0, sizeof screen->pixels);
    } else if (reg == HM_CAPTURE_ROW && value < screen->height) {
        rows = hm_packet_rows(screen->width);
        if (rows > screen->height - value) rows = screen->height - value;
        memcpy(packet->pixels, desktop + (size_t)value * screen->width, 4 * (size_t)rows * screen->width);
    }
}

static void fault(int number, siginfo_t *info, void *context) {
    mcontext_t *cpu = &((ucontext_t *)context)->uc_mcontext;
    uintptr_t offset = (uintptr_t)info->si_addr - (uintptr_t)registers;
    uint32_t code = offset < (uintptr_t)page ? *(uint32_t *)cpu->pc : 0;
    unsigned rt = code & 31;
    if ((code & 0xffc00000) == 0xb9400000 || (code & 0xffe00c00) == 0xb8600800 || (code & 0xffe00c00) == 0xb8400000) {
        uint32_t value = load(offset);
        if (rt < 31) cpu->regs[rt] = value;
    } else if ((code & 0xffc00000) == 0xb9000000 || (code & 0xffe00c00) == 0xb8200800 || (code & 0xffe00c00) == 0xb8000000) {
        store(offset, rt < 31 ? (uint32_t)cpu->regs[rt] : 0);
    } else {
        signal(number, SIG_DFL);
        return;
    }
    cpu->pc += 4;
}

static void *resizes(void *path) {
    for (;;) {
        FILE *f = fopen(path, "r");
        unsigned w, h, scale;
        while (f && fscanf(f, "%u %u %u", &w, &h, &scale) == 3) {
            uint32_t one = 1;
            viewport = hm_mode(w, h) | (scale == 2 ? HM_RETINA : 0);
            if (write(host, &one, sizeof one) < 0) perror("henge-stub");
        }
        if (f) fclose(f);
    }
    return NULL;
}

static void start(void) {
    static char path[4096];
    const char *dir = getenv("HENGE_STUB");
    int ends[2];
    page = sysconf(_SC_PAGESIZE);
    snprintf(path, sizeof path, "%s/frame", dir ? dir : ".");
    int fd = open(path, O_RDWR | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (fd < 0 || ftruncate(fd, sizeof *screen) || socketpair(AF_UNIX, SOCK_DGRAM | SOCK_CLOEXEC | SOCK_NONBLOCK, 0, ends)) {
        perror("henge-stub");
        exit(1);
    }
    screen = mmap(NULL, sizeof *screen, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    registers = mmap(NULL, page, PROT_NONE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    upload = mmap(NULL, HM_CAPACITY + HM_SLOTS * HM_SLOT_BYTES, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    cache = upload + HM_CAPACITY;
    desktop = calloc(HM_MAX_PIXELS, sizeof *desktop);
    device = ends[0];
    host = ends[1];
    mode = hm_mode(HM_WIDTH, HM_HEIGHT);
    screen->width = HM_WIDTH;
    screen->height = HM_HEIGHT;
    viewport = hm_mode(1376, 1032) | HM_RETINA;
    struct sigaction action = {.sa_sigaction = fault, .sa_flags = SA_SIGINFO | SA_NODEFER};
    sigaction(SIGSEGV, &action, NULL);
    snprintf(path, sizeof path, "%s/size", dir ? dir : ".");
    mkfifo(path, 0600);
    pthread_t thread;
    pthread_create(&thread, NULL, resizes, path);
    unsetenv("LD_PRELOAD"); /* Phoc's children are not on Henge's display. */
}

int open(const char *path, int flags, ...) {
    va_list args;
    va_start(args, flags);
    mode_t bits = flags & O_CREAT ? va_arg(args, mode_t) : 0;
    va_end(args);
    if (strcmp(path, DEVICE)) return openat(AT_FDCWD, path, flags, bits);
    if (!screen) start();
    return fcntl(device, F_DUPFD_CLOEXEC, 0);
}
int open64(const char *path, int flags, ...) __attribute__((alias("open")));

int access(const char *path, int how) {
    return strcmp(path, DEVICE) ? faccessat(AT_FDCWD, path, how, 0) : 0;
}

void *mmap(void *at, size_t length, int prot, int flags, int fd, off_t offset) {
    static void *(*real)(void *, size_t, int, int, int, off_t);
    struct stat a, b;
    if (!real) real = dlsym(RTLD_NEXT, "mmap");
    if (device >= 0 && fd >= 0 && !fstat(fd, &a) && !fstat(device, &b) && a.st_ino == b.st_ino && a.st_dev == b.st_dev)
        return offset ? upload : registers;
    return real(at, length, prot, flags, fd, offset);
}
void *mmap64(void *, size_t, int, int, int, off_t) __attribute__((alias("mmap")));

/* The compositor unmaps its registers when it drops an output. */
int munmap(void *at, size_t length) {
    static int (*real)(void *, size_t);
    if (!real) real = dlsym(RTLD_NEXT, "munmap");
    return at && at == (void *)registers ? 0 : real(at, length);
}
