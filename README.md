# Loki: Location Simulator for iOS

Loki is a SwiftUI, MapKit and CoreLocation app for picking any place on Earth and simulating being there: inside Loki, across your whole iPhone through Apple's developer location service, or in Xcode and the iOS Simulator.

- **Interactive world map**: standard, hybrid and satellite styles, 3D elevation, compass, scale and pitch controls.
- **Search with autocomplete** for countries, cities, streets, addresses and points of interest. You can also paste coordinates or a map link straight into the search bar.
- **Drop a pin** by tapping anywhere on the map. The pin shows its latitude and longitude (tap to switch between decimal and DMS) and its reverse-geocoded address.
- **Manual entry** of latitude and longitude, with validation. It also accepts `37.33, -122.03`, `40°41'21"N 74°2'40"W`, `35.66° N, 139.70° E` and Google/Apple Maps links.
- **Saved locations**: save, rename, reorder, search and delete places. One tap switches the running simulation to any saved place.
- **Start / Stop Simulation**: a fixed simulated location that emits a fresh fix every second. **Move Here** relocates a running simulation to the current pin.
- **Route simulation**: import a GPX file, use one of four bundled samples, or build a route from saved places. Movement uses realistic speed and heading. You can play it at walk, run, cycle, drive or highway speed, or use the timing recorded in the GPX file. It supports pause, resume, restart, loop and ½× to 25× playback.
- **GPX export** of any location or route in the format Xcode's *Debug ▸ Simulate Location* plays back.
- **Developer panel**: shows the in-app simulated feed next to the real CoreLocation feed, and detects when Xcode or the Simulator is simulating the location (`CLLocationSourceInformation.isSimulatedBySoftware`). It also has copy-ready `simctl` commands and a live log of simulated updates.
- **Dynamic Island and Lock Screen**: a Live Activity shows the simulated place, how long it has been running, and whether it is active, paused or reconnecting.
- **Expiry reminders**: shows when a free-Apple-ID install expires and notifies you a day before.
- Dark-mode-first, glass-material interface with spring animations, haptics and a custom app icon. The layout adapts from iPhone SE to Pro Max.

## Three ways Loki simulates a location

| Mode | What sees the fake location | What it needs |
|---|---|---|
| **Loki only** | Loki's own map and panels | Nothing. Works anywhere. |
| **Whole iPhone** | Every app on your iPhone (Maps, weather, etc.) | Developer Mode on, a pairing file from idevice_pair, and LocalDevVPN connected. Uses Apple's developer LocationSimulation service, the same one Xcode uses. |
| **Xcode / Simulator** | The app being debugged, or the iOS Simulator | A Mac with Xcode. Export a GPX from Loki and play it with *Debug ▸ Simulate Location* or `xcrun simctl location`. |

Whole-iPhone mode stays on while Loki runs in the background. If the iPhone restarts, iOS clears the simulated location and you may need to reconnect (see [docs/CAPABILITIES.md](docs/CAPABILITIES.md)). Use it only on your own device.

## Install

- **With a Mac (recommended):** [docs/SETUP-MAC.md](docs/SETUP-MAC.md)
- **Windows only:** [docs/SETUP-WINDOWS.md](docs/SETUP-WINDOWS.md), using the IPA that GitHub Actions builds and Sideloadly
- **Signing and the 7-day free Apple ID limit:** [docs/SIGNING.md](docs/SIGNING.md)
- **Testing with GPX files:** [docs/GPX.md](docs/GPX.md)
- **What works and what doesn't:** [docs/CAPABILITIES.md](docs/CAPABILITIES.md)

Quick start on a Mac:

```bash
git clone https://github.com/aryasingh2385-bit/loki.git
cd loki
./scripts/fetch-idevice.sh
open Loki.xcodeproj
```

Add your Apple ID in *Xcode ▸ Settings ▸ Accounts*, run `./scripts/setup-signing.sh` once, plug in the iPhone and press Run. To update later: `git pull`, then Run.

## Builds

Every push runs [.github/workflows/build.yml](.github/workflows/build.yml) on a GitHub macOS machine. It builds the idevice library, runs the unit tests in the iOS Simulator, builds an unsigned `Loki.ipa`, and on `main` publishes both to the [latest release](../../releases/tag/latest).

## Removing Xcode from a borrowed Mac afterwards

Once Loki is on your iPhone you don't need the Mac day to day. To clean up:

1. In Xcode, open *Settings ▸ Accounts*, select your Apple ID and press **−**.
2. Quit Xcode, then drag **Xcode** and **idevice_pair** from Applications to the Trash.
3. In Finder press ⇧⌘G, go to `~/Library/Developer` and delete that folder (simulators and build files, often 20+ GB).
4. Delete the `loki` folder you cloned, and empty the Trash.

With a free Apple ID the app expires after 7 days. Re-sign it from Windows with Sideloadly (see [docs/SETUP-WINDOWS.md](docs/SETUP-WINDOWS.md)) or from the Mac again. Keep your pairing file: it stays inside Loki and keeps working until you reset the iPhone or turn off Developer Mode.

## Project layout

- `Loki/Core`: pure Swift (coordinate parsing, GPX, route timing, update policy), unit tested
- `Loki/App`, `Loki/Views`, `Loki/Services`: the SwiftUI app
- `Loki/Device`: whole-iPhone engine (pairing store, tunnel check, idevice bridge)
- `LokiWidgets`: the Live Activity (Dynamic Island + Lock Screen); `Loki/Shared` is compiled into both
- `Config/Signing.xcconfig`: signing defaults; your own Team and bundle ID go in `Config/Local.xcconfig`
- `Vendor/idevice`: where the idevice library goes (fetched, not committed)
- `scripts/`: build and fetch the library, regenerate the Xcode project, `simulate.sh` for simctl
