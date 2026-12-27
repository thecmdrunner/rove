# Henge's helper

Copied from `tools/arch` in [our henge-ngx fork](https://github.com/thecmdrunner/henge-ngx) (GPL-2.0). Edit it there. `install-layout.sh` compiles it in the guest, because the copy inside the app always draws its own bar.

`--no-bar` keeps the clipboard, Shared folder and iPad controls working without the bar, and writes the iPad's battery level to `$XDG_RUNTIME_DIR/henge-status`.
