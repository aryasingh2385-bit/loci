# What Loci can and can't do

The research behind this (how Locus and similar tools work, with sources) is in the
[feasibility report](https://claude.ai/artifact/7mTtm2ab968Lx9jcVt2pDZ).

## Where the location applies

| Mode | Who sees the location | Needs |
|---|---|---|
| Not set up yet | Only Loci's own map | Nothing |
| Whole iPhone | Every app that reads location from iOS (Maps, Weather, Find My…) | Developer Mode, a pairing, Clash Mi connected, Developer Disk Image mounted |
| Xcode / Simulator | The app being debugged, or everything in the iOS Simulator | A Mac with Xcode |

## How whole-iPhone mode works

Loci links the MIT-licensed [idevice](https://github.com/jkcoxson/idevice) library. Through the
Clash Mi loopback tunnel (10.7.0.1) it connects to the phone's own RemotePairing port, uses the
pairing to prove it's a trusted host, opens Apple's encrypted developer tunnel and starts
the DVT *LocationSimulation* service. That's the same service Xcode's Simulate Location uses, so
`locationd` then hands Loci's coordinates to every app.

Loci re-sends the position at least every 5 seconds (8 with battery saver), sends up to 2 updates a
second on a route, reconnects after a drop, and clears the location when you tap Stop.

## Limits

Whole-iPhone mode isn't a public iOS feature. It relies on Developer Mode and developer pairing,
and Apple can change either in any iOS update. Loci was built against iOS 27 and hasn't been tested
on every version. It needs iOS 17.4 or later.

Apps can see that the location is simulated, because every simulated fix carries
`isSimulatedBySoftware = true`. Apps that check it (many games, some banking and delivery apps)
can refuse it, and Loci doesn't try to hide it.

The simulation lasts only as long as the session. Turning off Clash Mi, restarting the phone or
iOS suspending Loci ends it. While it's active, Loci keeps a background location session open (the
blue pill in the status bar) and notifies you if the session drops.

The Developer Disk Image has to be mounted, and a restart unmounts it. Loci mounts it again by
itself. The files come from the public DeveloperDiskImage repository on GitHub, and Apple signs them
for the iPhone. If iOS refuses, clicking
Set up in [[DESKTOP|Loci Desktop]], plugging into a Mac with Xcode open, opening StikDebug, or
running `pymobiledevice3 mounter auto-mount` mounts it again.

The RemotePairing port is normally 49152, but iOS can move it. Loci then searches the other dynamic
ports (49152 to 65535) for the one that answers the pairing handshake, and remembers it. Loci 1.0.6
and older only try 49152, and need an iPhone restart when that happens.

The pairing is a credential. It stays in Loci's private storage, is left out of backups and
is never uploaded. Changing your passcode makes it invalid.

On iOS 27 Loci can pair on the device itself. It announces itself over Bonjour
(`_remotepairing-pairable-host._tcp`) as a computer the iPhone can pair with, and Settings connects to
it over Wi-Fi. Older versions need a file from a computer.

Use Loci on your own device and within the terms of the apps you use.

## Dynamic Island and Lock Screen

While a simulation runs, Loci shows a Live Activity with the place, a timer and the status. iOS
ends any Live Activity after about 8 hours. The simulation keeps going, and the card comes back the
next time you open Loci. You can turn Live Activities off for Loci in
*Settings ▸ Loci ▸ Live Activities*.

## Related
- [[Whole iPhone mode]] · [[Loci only mode]] · [[Xcode and Simulator mode]]
- [[Mobile data]] · [[Live Activity]] · [[ARCHITECTURE]]
- Up: [[Loci]]
