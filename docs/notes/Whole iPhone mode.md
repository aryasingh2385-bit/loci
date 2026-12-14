# Whole iPhone mode

Every app on the iPhone (Maps, Weather and the rest) sees the simulated location.

Loki talks to Apple's own developer location service, the one Xcode uses, through a tunnel on
the phone itself. That needs three things:
1. Developer Mode on ([[SIGNING]])
2. A [[Pairing file]] imported into Loki
3. [[LocalDevVPN]] connected (Loki connects it for you)

On mobile data only, iOS needs a short break from data to connect: see [[Mobile data]].

Stop puts your real location back. A phone restart also clears it.

Limits: apps can tell the location is simulated, and an iOS update could break it. See
[[CAPABILITIES]].

## Related
- Code: `Loki/Device` ([[ARCHITECTURE]])
- [[Loki only mode]] · [[Xcode and Simulator mode]]
- Up: [[Loki]]
