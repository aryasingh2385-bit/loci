# What Loki can and can't do

The research behind this (how Locus and similar tools work, with sources) is in the
[feasibility report](https://claude.ai/artifact/7mTtm2ab968Lx9jcVt2pDZ).

## Three kinds of simulation

| Mode | Who sees the location | Needs |
|---|---|---|
| Loki only | Loki's map, status and update stream | Nothing |
| Whole iPhone | Every app that reads location from iOS (Maps, Weather, Find My…) | Developer Mode, an RPPairing file, LocalDevVPN connected, Developer Disk Image mounted |
| Xcode / Simulator | The app being debugged, or everything in the iOS Simulator | A Mac with Xcode |

## How whole-iPhone mode works

Loki links the MIT-licensed [idevice](https://github.com/jkcoxson/idevice) library. Through the
LocalDevVPN loopback tunnel (10.7.0.1) it connects to the phone's own RemotePairing port, uses the
RPPairing file to prove it's a trusted host, opens Apple's encrypted developer tunnel and starts
the DVT *LocationSimulation* service. That's the same service Xcode's Simulate Location uses, so
`locationd` then hands Loki's coordinates to every app.

Loki re-sends the position at least every 5 seconds, sends up to 2 updates a second on a route,
reconnects after a drop, and clears the location when you tap Stop.

## Limits

Whole-iPhone mode isn't a public iOS feature. It relies on Developer Mode and developer pairing,
and Apple can change either in any iOS update. Loki was built against iOS 27 and hasn't been tested
on every version. It needs iOS 17.4 or later.

Apps can see that the location is simulated, because every simulated fix carries
`isSimulatedBySoftware = true`. Apps that check it (many games, some banking and delivery apps)
can refuse it, and Loki doesn't try to hide it.

The simulation lasts only as long as the session. Turning off LocalDevVPN, restarting the phone or
iOS suspending Loki ends it. While it's active, Loki keeps a background location session open (the
blue pill in the status bar) and notifies you if the session drops.

The Developer Disk Image has to be mounted, and a restart unmounts it. Plugging into a Mac with
Xcode open, opening StikDebug, or running `pymobiledevice3 mounter auto-mount` mounts it again.

The pairing file is a credential. It stays in Loki's private storage, is left out of backups and
is never uploaded. Changing your passcode makes it invalid.

idevice can pair on the device itself on iOS 27, without a computer, but Loki doesn't do that yet.

Use Loki on your own device and within the terms of the apps you use.

## Dynamic Island and Lock Screen

While a simulation runs, Loki shows a Live Activity with the place, a timer and the status. iOS
ends any Live Activity after about 8 hours. The simulation keeps going, and the card comes back the
next time you open Loki. You can turn Live Activities off for Loki in
*Settings ▸ Loki ▸ Live Activities*.

## Related
- [[Whole iPhone mode]] · [[Loki only mode]] · [[Xcode and Simulator mode]]
- [[Mobile data]] · [[Live Activity]] · [[ARCHITECTURE]]
- Up: [[Loki]]
