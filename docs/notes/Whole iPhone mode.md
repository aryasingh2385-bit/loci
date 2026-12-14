# Whole iPhone mode

Every app on the iPhone (Maps, Weather and the rest) sees the simulated location.

Loki talks to Apple's own developer location service, the one Xcode uses, through a tunnel on the
phone itself. For that it needs Developer Mode on ([[SIGNING]]), a [[Pairing file]] imported into
Loki, and [[LocalDevVPN]] connected, which Loki does for you.

On mobile data only, iOS needs a short break from data before it lets Loki connect. See
[[Mobile data]].

Stop puts your real location back, and so does restarting the phone.

Apps can tell the location is simulated, and an iOS update could break this mode. [[CAPABILITIES]]
has the details.

## Related
- Code: `Loki/Device` ([[ARCHITECTURE]])
- [[Loki only mode]] · [[Xcode and Simulator mode]]
- Up: [[Loki]]
