# What Loki can and can't do

The full research (how Locus and similar tools work, with sources) is in the
[feasibility report](https://claude.ai/artifact/7mTtm2ab968Lx9jcVt2pDZ).

## Three kinds of simulation

| Mode | Who sees the location | Needs |
|---|---|---|
| **Loki only** | Loki's map, status and update stream | Nothing |
| **Whole iPhone** | Every app that reads location from iOS (Maps, Weather, Find My…) | Developer Mode, an RPPairing file, LocalDevVPN connected, Developer Disk Image mounted |
| **Xcode / Simulator** | The app being debugged, or everything in the iOS Simulator | A Mac with Xcode |

## How whole-iPhone mode works

Loki links the MIT-licensed [idevice](https://github.com/jkcoxson/idevice) library. Through the
LocalDevVPN loopback tunnel (10.7.0.1), Loki connects to the phone's own RemotePairing port,
proves it is a trusted host with the RPPairing file, opens Apple's encrypted developer tunnel,
and starts the DVT *LocationSimulation* service — the same service Xcode's Simulate Location
uses. `locationd` then reports Loki's coordinates to every app. Loki re-sends the position at
least every 5 seconds, follows routes at up to 2 updates per second, reconnects after a drop,
and clears the location when you tap Stop.

## Limits

- **Not a public iOS feature.** It depends on Developer Mode and developer pairing. Apple can
  change it in any iOS update; this was built against iOS 27 but hasn't been tested on every
  version. iOS 17.4 or later is required.
- **Visible to apps.** Every simulated fix carries `isSimulatedBySoftware = true`. Apps that
  check it (many games, some banking and delivery apps) can refuse it. Loki doesn't hide it.
- **Ends with the session.** Turning off LocalDevVPN, restarting the phone or iOS suspending
  Loki stops it. Loki keeps a background location session open while it is active (blue pill
  in the status bar) and notifies you if the session drops.
- **Developer Disk Image** must be mounted; restarting the phone unmounts it. Plugging into a
  Mac with Xcode open, opening StikDebug, or `pymobiledevice3 mounter auto-mount` mounts it.
- **Pairing file is a credential.** It stays in Loki's private storage, is excluded from
  backups and is never uploaded. Changing your passcode invalidates it.
- **On-device pairing on iOS 27** (no computer) is possible with idevice but not built into
  Loki yet.
- **Use it on your own device and within the terms of the apps you use.**

## Dynamic Island and Lock Screen

While a simulation runs, Loki shows a Live Activity with the place, a running timer and the
status. iOS ends any Live Activity after about 8 hours; the simulation keeps running, and the
card comes back the next time you open Loki. Live Activities can be turned off per app in
*Settings ▸ Loki ▸ Live Activities*.

## Related
- [[Whole iPhone mode]] · [[Loki only mode]] · [[Xcode and Simulator mode]]
- [[Mobile data]] · [[Live Activity]] · [[ARCHITECTURE]]
- Up: [[Loki]]
