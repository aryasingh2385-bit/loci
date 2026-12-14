# Wobble and auto-stop

**Natural wobble.** Real GPS never sits perfectly still, so while you're parked on a spot Loci lets
the location drift slowly within about 5 metres. It's on by default. Turn it off under the gear ▸
Natural wobble. Routes don't wobble.

**Auto-stop.** The timer button next to Start/Stop stops the simulation on its own after 30
minutes, 1, 2 or 4 hours. While a session runs, the button counts down. When it runs out, Loci
stops, your real location comes back (also in [[Whole iPhone mode]]), and you get a notification.

The code is in `Loci/Services/SimulationEngine.swift` ([[ARCHITECTURE]]).

## Related
- Added in [[CHANGELOG]] 1.0.3
- [[Live Activity]] · [[Routes]]
- Up: [[Loci]]
