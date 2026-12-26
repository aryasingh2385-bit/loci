# Whole iPhone mode

Every app on the iPhone (Maps, Weather and the rest) sees the simulated location. Since 1.0.3 this
is the only mode: once it's set up, every simulation uses it, and there's no switch.

Loci talks to Apple's own developer location service, the one Xcode uses, through a tunnel on the
phone itself. For that it needs Developer Mode on ([[SIGNING]]), a pairing ([[Pairing file]]),
and [[Clash Mi]] connected. Loci opens Clash Mi on Start and again on Stop to
turn it off.

If iOS has moved its developer service to another port, Loci searches for it, which can take up to
45 seconds the first time. Before 1.0.7 that needed an iPhone restart.

The location service is part of Apple's developer image, which iOS drops at every restart. Loci loads
it again on the next Start. That needs the internet, because Apple signs it for your iPhone.

On mobile data only, iOS needs a short break from data before it lets Loci connect. See
[[Mobile data]].

If the connection drops while a simulation runs, Loci alerts you straight away, since other apps
may see your real location until it's back. The Lock Screen card shows Reconnecting, Loci retries
every 2 seconds at first, and a second alert says when it reconnected and how long it was off.

Stop puts your real location back, and so does restarting the phone.

Apps can tell the location is simulated, and an iOS update could break this mode. [[CAPABILITIES]]
has the details.

## Related
- Code: `Loci/Device` ([[ARCHITECTURE]])
- [[Loci only mode]] · [[Xcode and Simulator mode]]
- Up: [[Loci]]
