# How Loki works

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
 DeveloperLocationService ── idevice (Rust) ──► LocalDevVPN tunnel ──► iPhone's
                                                                     LocationSimulation service
```

| Part | Where | Job |
|---|---|---|
| Core | `Loki/Core` | Pure Swift: coordinates, GPX, route timing, update policy, profile expiry. Unit tested. |
| Simulation | `Loki/Services/SimulationEngine.swift` | The single source of simulated positions ([[Loki only mode]], [[Routes]]). |
| Device engine | `Loki/Device` | [[Whole iPhone mode]]: [[Pairing file]] store, [[LocalDevVPN]] control, [[Mobile data]] detection, idevice bridge. |
| Live Activity | `LokiWidgets`, `Loki/Shared`, `LiveActivityController.swift` | [[Live Activity]] on the Dynamic Island and Lock Screen. |
| Reminders | `ExpiryReminder.swift` | [[Expiry reminders]]. |
| Signing | `Config/*.xcconfig`, `scripts/setup-signing.sh` | Your Team and bundle ID, kept out of git ([[SIGNING]]). |
| Build | `.github/workflows/build.yml` | Builds idevice, runs tests, publishes `loki-<version>.ipa` ([[CHANGELOG]]). |

The device engine follows the simulation: it sends the first fix at once, then at most twice a
second while moving, and a keep-alive every 5 seconds. Stop clears the location before the VPN is
disconnected, because clearing needs the tunnel.

## Related
- [[README]] · [[CAPABILITIES]] · [[GPX]]
- Up: [[Loki]]
