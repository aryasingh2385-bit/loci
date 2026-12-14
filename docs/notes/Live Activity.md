# Live Activity

While a simulation runs, the Dynamic Island and Lock Screen show three things in black and white:
the place name, a timer for how long it has been running, and Active or Connecting (Paused or
Arrived on a route). Coordinates aren't shown. Renewal warnings come as notifications instead
([[Expiry reminders]]).

iOS ends any Live Activity after about 8 hours, and opening Loci brings it back. You can turn it off
in *Settings ▸ Loci ▸ Live Activities*.

The code is in `LociWidgets/` and `Loci/Services/LiveActivityController.swift` ([[ARCHITECTURE]]).

## Related
- [[Whole iPhone mode]] · [[Mobile data]]
- Added in [[CHANGELOG]] 1.0.1
- Up: [[Loci]]
