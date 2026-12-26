# How Loci works

```
 SwiftUI views ──► AppModel (selection, search, sheets)
       │
       ▼
 SimulationEngine ── fixed point or route, 10 updates/s ──► map, banner, Live Activity
       │ every fix
       ▼
 DeviceSimulationController ── throttles, keeps alive, reconnects
       │
       ▼
 DeveloperLocationService ── idevice (Rust) ──► Clash Mi tunnel ──► iPhone's
                                                                   LocationSimulation service
```

| Part | Where | Job |
|---|---|---|
| Core | `Loci/Core` | Pure Swift: coordinates, GPX, route timing, update policy, profile expiry, pairing port search, setup steps. Unit tested. |
| Simulation | `Loci/Services/SimulationEngine.swift` | Produces every simulated position ([[Loci only mode]], [[Routes]]). |
| Device engine | `Loci/Device` | [[Whole iPhone mode]]: pairing on the phone (`PhonePairing`), [[Pairing file]] store, Apple's developer image, [[Clash Mi]] control, [[Mobile data]] detection, idevice bridge. |
| Live Activity | `LociWidgets`, `Loci/Shared`, `LiveActivityController.swift` | [[Live Activity]] on the Dynamic Island and Lock Screen. |
| Reminders | `ExpiryReminder.swift` | [[Expiry reminders]]. |
| Signing | `Config/*.xcconfig`, `scripts/setup-signing.sh` | Your Team and bundle ID, kept out of git ([[SIGNING]]). |
| Build | `.github/workflows/build.yml` | Builds idevice, runs tests and packages the app on a Mac, then publishes `loci-<version>.ipa` and updates `sidestore.json` from Linux ([[CHANGELOG]]). |
| Loci Desktop | `desktop/` | The Windows app: Tauri 2 and the same idevice library, over USB instead of a tunnel ([[DESKTOP]]). |

The device engine follows the simulation. It sends the first fix straight away, then at most twice
a second while moving, plus a keep-alive every 5 seconds (8 with battery
saver). If the tunnel is down, it opens Clash Mi once and waits up to 20 seconds for it, or 3 once
you're back in Loci, then shows that Clash Mi isn't connected. Before connecting,
`PairingPortFinder` checks which port the iPhone's pairing service is on. If Apple's developer image
is missing, it downloads and mounts it, at most once per start. On Stop it
clears the location before Clash Mi disconnects, since clearing needs the tunnel.

## Related
- [[README]] · [[CAPABILITIES]] · [[GPX]]
- Up: [[Loci]]
