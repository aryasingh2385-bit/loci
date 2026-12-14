# Mobile data

When mobile data is the only network, iOS won't open a new connection to the phone's developer
service. A connection that's already open keeps working, though.

So on data only, Loci asks you to turn off Mobile Data for a moment:
1. Turn Mobile Data off in Control Center and leave [[LocalDevVPN]] on.
2. Within a few seconds Loci connects and says *Connected. Turn Mobile Data back on*.
3. Turn it back on. The simulation keeps running.

If the connection drops later while you're on data, Loci asks again, and Stop does the same if it
has to reconnect. On Wi-Fi you don't need any of this. Locus handles mobile data the same way.

## Related
- [[Whole iPhone mode]] · [[Live Activity]]
- Added in [[CHANGELOG]] 1.0.1
- Up: [[Loci]]
