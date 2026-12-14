# Live Activity

While a simulation runs, the Dynamic Island and Lock Screen show:
- the place name, and route progress if any,
- a timer for how long it has been running,
- the status: Active, Paused, Connecting, Reconnecting or *Mobile data off to connect*,
- whether it's Whole iPhone or Loki only,
- how long until the app needs renewing ([[Expiry reminders]]).

iOS ends any Live Activity after about 8 hours; opening Loki brings it back. Turn it off in
*Settings ▸ Loki ▸ Live Activities*.

Code: `LokiWidgets/` and `Loki/Services/LiveActivityController.swift` ([[ARCHITECTURE]]).

## Related
- [[Whole iPhone mode]] · [[Mobile data]]
- Added in [[CHANGELOG]] 1.0.1
- Up: [[Loki]]
