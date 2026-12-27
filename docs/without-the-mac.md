# Start Rove without the Mac

iPadOS lets an app run Linux only after a debugger approves it. The app has a helper that does this on the iPad itself. Set it up once, at home, on Wi-Fi.

> **Status: not tried end to end yet.** The app is ready for it, and its checks pass on the Mac. Nobody has completed these steps on the iPad.

## Before you start

- iPadOS 27 or later, and the app built from [our fork](https://github.com/thecmdrunner/henge-ngx), branch `rove`.
- Changing the iPad's passcode undoes the pairing. If you plan to change it, do that first.
- Shut Linux down, then close the app and open it again from the Home Screen.

## Set it up once

1. In the app, open **Settings** and tap **Set up JIT**. Choose **Pair on this iPad** and tap **Start pairing**.
2. In the iPad's Settings, open **Privacy & Security**, then **Developer Mode**. Tap **Pair with henge-ngx** and enter the code the app shows.
3. Back in the app, continue to **Connect Clash Mi**. Install [Clash Mi](https://apps.apple.com/app/clash-mi/id6744321968), which is free, and open it once.
4. Tap **Add the Rove profile**. Save it in Clash Mi, and select it.
5. Tap **Connect Clash Mi**, allow the VPN, and return to the app.
6. Tap **It's connected**, then **Check setup**, then **Enable JIT**. The first check downloads a file from Apple.
7. In the app's **Settings**, under **JIT**, turn on **Turn on JIT when henge-ngx opens**.

Clash Mi is a third-party VPN app from Supernova Nebula LLC, with [public source code](https://github.com/KaringX/clashmi). While it is on, the iPad's traffic passes through it, so decide whether you trust it. If you don't, keep starting Rove from the Mac. It is only here because the helper has to reach the iPad through a local address. [The profile](https://github.com/thecmdrunner/henge-ngx/blob/rove/docs/loopback.yaml) has no server: other traffic goes straight out.

## Each time

Open Rove, let it open Clash Mi, and return. Then start Linux. Once it runs, you can turn the VPN off.

iPadOS runs one VPN at a time, so the iPad's own Tailscale app disconnects while Clash Mi is on. Tailscale inside Linux is separate.

## If it does not connect

- Check that Clash Mi is on with the Rove profile selected.
- On mobile data, turn Cellular Data off and on again, or join any Wi-Fi.
- If the app says the iPad closed the connection, pair again.
- With a free Apple account, the app stops opening 7 days after it was signed. Install it again from the Mac.
