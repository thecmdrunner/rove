# Start Rove without the Mac

iPadOS lets an app run Linux only after a paired computer approves it. Rove pairs the iPad with itself, so you need no computer. You do this once. It works: on an M5 iPad Pro with iPadOS 27.2, Linux was up 20 seconds after the code was typed in.

## Before you start

- You need iPadOS 27 or later, and the app built from [our fork](https://github.com/thecmdrunner/henge-ngx/tree/rove) with a paid Apple developer account. Free accounts can't sign the local VPN it needs.
- Changing the iPad's passcode undoes the pairing. If you plan to change it, do that first.
- Turn on Wi-Fi, and turn off any other VPN.

## Approve it once

1. Open Rove and tap **Start**, then **Begin**. Allow what the iPad asks.
2. Tap **Open Settings**. Go to **Privacy & Security**, then **Developer Mode**, and tap **Pair with Rove** at the bottom. The button may leave you elsewhere in Settings; search there for Developer Mode.
3. Type in the code. Rove shows it in a notification too.
4. Go back to Rove and allow the VPN when the iPad asks. The first time, Rove also downloads a file from Apple. Then Linux starts.

## Each time

Open Rove. Linux starts by itself. To start it by hand instead, turn off **Start when Rove opens** in Settings.

## About the VPN

Rove has to reach the iPad through a network address, and iPadOS refuses connections an app makes to its own device. Rove's VPN carries one address, 10.7.0.1, and sends its packets straight back. It has no server, and no other traffic goes through it. [The code](https://github.com/thecmdrunner/henge-ngx/tree/rove/ios/LoopbackTunnel) is about 60 lines.

iPadOS runs one VPN at a time, so another VPN on the iPad, such as the Tailscale app, disconnects while Rove turns on. Tailscale inside Linux is separate and stays connected.

## If Linux doesn't start

- Turn off other VPNs, then try again.
- On mobile data, turn Cellular Data off and on again, or join any Wi-Fi.
- If Rove offers **Approve again**, the iPad has forgotten the pairing. Do the steps once more.
- **Developer mode** in Settings shows the exact error, and has the log to share.
