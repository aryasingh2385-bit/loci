# Mobile data

When mobile data is the only network, iOS won't open a new connection to the phone's developer
service. A connection that's already open keeps working, though.

Clash Mi has to be connected before you turn Mobile Data off, because iOS won't start a VPN with no
network at all. Any Wi-Fi avoids all of this.

So on data only, Loci asks you to turn off Mobile Data for a moment:
1. With [[Clash Mi]] connected, turn Mobile Data off in Control Center.
2. Within a few seconds Loci connects and says *Connected. Turn Mobile Data back on*.
3. Turn it back on. The simulation keeps running.

If the connection drops later while you're on data, Loci asks again, and Stop does the same if it
has to reconnect.

## Related
- [[Whole iPhone mode]] · [[Live Activity]]
- Added in [[CHANGELOG]] 1.0.1
- Up: [[Loci]]
