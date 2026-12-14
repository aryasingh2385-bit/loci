# Live Activity

While a simulation runs, the Dynamic Island and Lock Screen show the place name (plus progress on a
route), a timer for how long it has been running, and whether it's Whole iPhone or Loci only. The
status reads Active, Paused, Connecting, Reconnecting or *Mobile data off to connect*. When renewal
gets close, the card also shows how long is left ([[Expiry reminders]]).

iOS ends any Live Activity after about 8 hours, and opening Loci brings it back. You can turn it off
in *Settings ▸ Loci ▸ Live Activities*.

The code is in `LociWidgets/` and `Loci/Services/LiveActivityController.swift` ([[ARCHITECTURE]]).

## Related
- [[Whole iPhone mode]] · [[Mobile data]]
- Added in [[CHANGELOG]] 1.0.1
- Up: [[Loci]]
