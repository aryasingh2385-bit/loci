# Clash Mi

[Clash Mi](https://apps.apple.com/app/clash-mi/id6744321968) is a free App Store app. With the
loopback profile selected, it routes a local address (10.7.0.1) back into the iPhone, so Loci can
reach the phone's own developer service. The profile sends everything else straight out, with no
proxy server in between.

## Set it up once
1. In Loci, open the gear ▸ Whole iPhone setup and tap **Get Clash Mi**.
2. Back in Loci, tap **Add Profile**. Clash Mi opens with the profile filled in. If it asks about
   overwriting, choose **No Overwrite**, or its own settings can replace the loopback address. Save it,
   select it, and keep the mode on Rule. If nothing is filled in, add a profile in Clash Mi from this
   link:
   `https://raw.githubusercontent.com/StikDebug/StikDebug/main/loopback.yaml?overwrite=false`
3. Tap **Connect** and allow the VPN configuration when iOS asks. Step 3 in Loci gets a tick when it's working.

## After that
Loci drives it for you. If you tap Start while the VPN is off, Loci opens Clash Mi and it connects
(`clashmi://connect`). Loci turns your location on behind it, then shows a banner: tap it, or
**◀ Loci** in the top left corner, to go back. Clash Mi can't switch back by itself.

When you tap Stop, Loci restores your real location first and then opens Clash Mi to disconnect it
(`clashmi://disconnect`). You can turn that off in Whole iPhone setup.

## If it doesn't connect
- Clash Mi can open without connecting, mostly when it was fully closed. Loci then says *Clash Mi
  isn't connected*. Tap that message, or turn it on inside Clash Mi.
- With no Wi-Fi and no mobile data, iOS won't start a VPN. Connect Clash Mi first ([[Mobile data]]).
- iOS runs one VPN at a time, so another VPN turns Clash Mi off.
- If step 3 is ticked but Test Connection times out, delete the profile and add it again with
  No Overwrite.

## Skip the app switch (optional)
iOS can turn the VPN on whenever you open Loci, so Clash Mi never comes up:
1. In Shortcuts, go to Automation ▸ + ▸ App, choose Loci, **Is Opened** and **Run Immediately**.
2. Add the **Set VPN** action, set it to Connect and pick Clash Mi.
3. In Loci's Whole iPhone setup, turn off *Turn off Clash Mi on Stop*.

The VPN then stays on until you turn it off yourself. This needs iOS 16.4 or later.

## Related
- [[Mobile data]]: what changes without Wi-Fi
- [[Pairing file]]
- Up: [[Loci]]
