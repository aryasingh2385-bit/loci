# Wobble and auto-stop

**Natural wobble.** Real GPS never sits perfectly still, so while you're parked on a spot Loci lets
the location drift slowly within about 5 metres. It's on by default. Turn it off under the gear ▸
Natural wobble. Routes don't wobble.

**Auto-stop.** The timer button next to Start/Stop stops the simulation on its own after 30
minutes, 1, 2 or 4 hours. While a session runs, the button counts down. When it runs out, Loci
stops, your real location comes back (also in [[Whole iPhone mode]]), and you get a notification.

## Battery saver

Settings ▸ Battery saver makes a parked location update every 8 seconds instead of every
second, and asks for your real location only roughly (it still runs, because that's what
keeps Loci alive in the background). iOS keeps the fake spot between updates, so nothing
visible changes. The joystick and routes still update at full speed. Added in 1.0.5.

The code is in `Loci/Services/SimulationEngine.swift` ([[ARCHITECTURE]]).

## Related
- Added in [[CHANGELOG]] 1.0.3
- [[Live Activity]] · [[Routes]]
- Up: [[Loci]]
