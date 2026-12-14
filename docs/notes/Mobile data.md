# Mobile data

iOS refuses to open a **new** connection to the phone's developer service when mobile data is the
only network. A connection that is already open keeps working afterwards.

So on data only, Loki shows **Turn off Mobile Data for a moment**:
1. Turn Mobile Data off in Control Center (keep [[LocalDevVPN]] on).
2. Loki connects within seconds and says **Connected. Turn Mobile Data back on**.
3. Turn it back on. The simulation keeps running.

If the connection drops later on data, Loki asks again. Stop works the same way if it needs to
reconnect. On Wi-Fi none of this is needed. Locus uses the same trick.

## Related
- [[Whole iPhone mode]] · [[Live Activity]]
- Added in [[CHANGELOG]] 1.0.1
- Up: [[Loki]]
