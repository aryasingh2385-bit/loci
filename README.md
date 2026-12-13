# Loki: Location Simulator for iOS

Loki is a SwiftUI, MapKit and CoreLocation app for picking any place on Earth and simulating being there, inside the app and in Apple's developer testing tools (Xcode and the iOS Simulator).

- **Interactive world map**: standard, hybrid and satellite styles, 3D elevation, compass, scale and pitch controls.
- **Search with autocomplete** for countries, cities, streets, addresses and points of interest. You can also paste coordinates or a map link straight into the search bar.
- **Drop a pin** by tapping anywhere on the map. The pin shows its latitude and longitude (tap to switch between decimal and DMS) and its reverse-geocoded address.
- **Manual entry** of latitude and longitude, with validation. It also accepts `37.33, -122.03`, `40°41'21"N 74°2'40"W`, `35.66° N, 139.70° E` and Google/Apple Maps links.
- **Saved locations**: save, rename, reorder, search and delete places. One tap switches the running simulation to any saved place.
- **Start / Stop Simulation**: a fixed simulated location that emits a fresh fix every second. **Move Here** relocates a running simulation to the current pin.
- **Route simulation**: import a GPX file, use one of four bundled samples, or build a route from saved places. Movement uses realistic speed and heading. You can play it at walk, run, cycle, drive or highway speed, or use the timing recorded in the GPX file. It supports pause, resume, restart, loop and ½× to 25× playback.
- **GPX export** of any location or route in the format Xcode's *Debug ▸ Simulate Location* plays back.
- **Developer panel**: shows the in-app simulated feed next to the real CoreLocation feed, and detects when Xcode or the Simulator is simulating the location (`CLLocationSourceInformation.isSimulatedBySoftware`). It also has copy-ready `simctl` commands and a live log of simulated updates.
- Dark-mode-first, glass-material interface with spring animations, haptics and a custom app icon. The layout adapts from iPhone SE to Pro Max.

## What "simulation" means here

iOS does not let one app change the location that other apps see, and Loki doesn't try to. There are two layers:

| Layer | What it affects | How |
|---|---|---|
| **In-app simulation** | Loki only: its map, status, update stream and log | The Start Simulation button |
| **Apple developer tools** | CoreLocation for the app being debugged (on a device, while Xcode is attached) or the whole iOS Simulator | Xcode *Debug ▸ Simulate Location* with a GPX file, or `xcrun simctl location` |

Loki makes the second layer easy: it exports GPX files Xcode understands, ships sample GPX files inside the project, prints the `simctl` commands, and shows when the developer-tool simulation is active. **Other apps on your iPhone are not affected by Loki itself. The only effect on them comes from Xcode's debugger location simulation, and only while Xcode is simulating.**

## Requirements

- A Mac with **Xcode 15 or later** (Xcode 16 or 26 recommended).
- An iPhone on **iOS 17 or later**, or the iOS Simulator.
- A free Apple ID is enough. A paid developer account isn't needed.
- **No third-party dependencies**: no CocoaPods, no Swift packages. It uses only SwiftUI, MapKit, CoreLocation, Combine and UniformTypeIdentifiers.

## Project structure

```
Loki/
├── Loki.xcodeproj               ← open this
├── project.yml                  ← optional XcodeGen spec (not needed)
├── scripts/simulate.sh          ← simctl helper for the iOS Simulator
├── Loki/
│   ├── App/        LokiApp.swift, AppModel.swift (selection, search, camera, GPX import)
│   ├── Core/       GeoCoordinate, CoordinateParser, GPX (parser + writer), RouteTimeline
│   │               (pure Swift with no Apple-only frameworks, so it's unit-testable anywhere)
│   ├── Services/   SimulationEngine, DeviceLocationMonitor, SearchCompleter,
│   │               FavoritesStore, GPXExport, PlacemarkFormatter
│   ├── Models/     SavedLocation, RouteDraft, MapStyleOption
│   ├── Views/      ContentView, MapCanvas, SearchPanel, LocationCard, ManualEntryView,
│   │               FavoritesView, RouteView, DeveloperToolsView, Components
│   ├── Support/    Theme (colours, glass cards, button styles), Extensions
│   ├── Resources/  Assets.xcassets (icon, accent), GPX/ (4 sample routes and places)
│   └── Info.plist  location permission text, GPX document type
└── LokiTests/      17 unit tests for parsing, GPX round-trips and route playback
```

## Build and install on your iPhone (free Apple ID)

1. **Open** `Loki.xcodeproj` in Xcode.
2. **Add your Apple ID**: *Xcode ▸ Settings ▸ Accounts ▸ +* ▸ Apple ID.
3. **Signing**: select the **Loki** project ▸ **Loki** target ▸ *Signing & Capabilities*.
   - Tick **Automatically manage signing**.
   - Set **Team** to *Your Name (Personal Team)*.
   - Change **Bundle Identifier** from `com.example.loki` to something unique, such as `com.yourname.loki`. Free teams can't use `com.example`.
   - Do the same for the **LokiTests** target (Team, and a bundle ID like `com.yourname.loki.tests`) if you want to run tests on the device.
4. **Connect the iPhone** by USB (or over the same Wi-Fi after the first pairing). Unlock it and tap **Trust This Computer**.
5. **Enable Developer Mode** (iOS 16 and later): on the iPhone go to *Settings ▸ Privacy & Security ▸ Developer Mode*, turn it on, and restart. The option appears after the phone has been connected to Xcode once.
6. In Xcode's toolbar, choose your iPhone as the run destination and press **Run (⌘R)**.
7. The first launch is blocked until you trust your certificate: on the iPhone go to *Settings ▸ General ▸ VPN & Device Management ▸ Developer App ▸ [your Apple ID] ▸ Trust*. Then run again.
8. When asked, allow location access **While Using the App**. Loki uses it only to show your real position and to detect Xcode's simulation.

**Free-account limits:** the app's provisioning profile expires after **7 days**. After that, re-run it from Xcode to refresh it. A free team can have up to 3 sideloaded apps installed at once.

## Configure location simulation

### A. In-app simulation (works anywhere, no Mac needed after install)
1. Search, tap the map, or open **Coordinates** to choose a place.
2. Tap **Start Simulation**. A pulsing dot marks the simulated position, and the top banner shows a timer and the coordinates.
3. Pick another place and tap **Move Here**, or tap ▶︎ next to a saved location, to switch instantly.
4. For movement, open **Route**, then choose **Import GPX**, **From Saved** or **Samples**. Pick a speed (or *Use GPX timing*) and tap **Start Route**.
5. Tap **Stop Simulation** to end it.

You can also open a `.gpx` file from the Files app or from AirDrop with Loki.

### B. Xcode: simulate the location CoreLocation reports (device or Simulator)
1. Run Loki (or any app you're testing) from Xcode.
2. In the debug bar at the bottom of Xcode, click the **location arrow** (or *Debug ▸ Simulate Location*). The four sample GPX files in `Loki/Resources/GPX` are listed there. Pick one.
3. To use your own place: in Loki, open **Developer ▸ Export current location** (or **Route ▸ Export for Xcode**), then AirDrop or save the `.gpx` to your Mac. Drag it into the Xcode project navigator, and it will appear in the same menu.
4. Open Loki's **Developer** panel. *Device CoreLocation* now shows **Xcode / Simulator**, because CoreLocation flags the fix as simulated by software.
5. To start with a location every launch: *Product ▸ Scheme ▸ Edit Scheme ▸ Run ▸ Options*, then set **Default Location** to one of the GPX files. "Allow Location Simulation" is already enabled in the shared scheme.
6. To stop: in the same menu, choose **Don't Simulate Location**, or stop the debug session.

Single-`<wpt>` files hold a fixed location. Files with several `<wpt>` elements carrying `<time>` values are played as movement. Loki's exports always use this format.

### C. iOS Simulator
- Menu: *Simulator ▸ Features ▸ Location ▸ Custom Location…*, or one of the built-in drives.
- Terminal (Xcode 14 and later), or copy the commands from Loki's Developer panel:
  ```bash
  xcrun simctl location booted set 48.858370,2.294481
  xcrun simctl location booted start --speed=14 51.5081,-0.0759 51.5076,-0.0870 51.5085,-0.0990
  xcrun simctl location booted clear
  ```
- Helper script:
  ```bash
  scripts/simulate.sh set 35.6595 139.7005
  scripts/simulate.sh route "Loki/Resources/GPX/London Thames Drive.gpx" 14
  scripts/simulate.sh clear
  ```

## Running the tests

In Xcode press **⌘U**, or from Terminal:

```bash
xcodebuild test -project Loki.xcodeproj -scheme Loki \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

(Use any simulator name from `xcrun simctl list devices`.)

## Using the pattern in your own app

`SimulationEngine` publishes `CLLocation` values through `updates` (a Combine publisher) and `location`. To test location-dependent features in another app, give that app a small protocol such as `protocol LocationProviding { var updates: AnyPublisher<CLLocation, Never> { get } }`, with one implementation backed by `CLLocationManager` and one backed by a simulation engine like this one. Swap them in debug builds. The `Core/` folder (GPX parsing and writing, route timing) can be copied as is.

## Testing status and known limitations

**Verified (on Linux, Swift 6.1):**
- All 17 unit tests in `LokiTests` pass: coordinate parsing in every supported format, DMS formatting, distance and bearing, antimeridian interpolation, GPX parsing (Xcode-style waypoints, namespaced tracks, timestamps, invalid points, malformed files), GPX writer round-trips and XML escaping, and route timeline sampling (constant speed, recorded timestamps, non-monotonic fallback, degenerate routes).
- The bundled GPX samples parse and play: Golden Gate walk 2.8 km/33 min, Shibuya–Harajuku 1.4 km/16 min, Thames drive 4.6 km/7 min, plus the Eiffel Tower fixed point.
- Every Swift file passes the Swift syntax parser.
- `Loki.xcodeproj` was generated with the CocoaPods `xcodeproj` library and re-opened to check that every Swift file belongs to the right target, every referenced file exists, resources are in the app's bundle phase, and the shared scheme builds, tests and allows location simulation. `Info.plist` and `project.yml` are valid.

**Not verified:** the SwiftUI, MapKit and UIKit code has **not been compiled or run**, because those frameworks only exist in Xcode on macOS. The code targets documented iOS 17 APIs, but the first build in Xcode is the real compile check. If Xcode reports an error, send me the message and I'll fix it.

**Expected warnings on Xcode 26 / iOS 26 SDK:** `CLGeocoder` and `MKMapItem.placemark` are deprecated there in favour of new MapKit APIs. They still work, and are used so the project also builds on Xcode 15 and 16.

**Platform limits (by design of iOS):**
- Loki can't change the location other apps see. Use Xcode's Simulate Location for the app you're testing.
- Xcode's on-device simulation lasts only while Xcode is simulating. It's a debugging feature.
- Address lookup and search need an internet connection and are rate-limited by Apple. Loki debounces pin drops to stay within the limit.
- Free-team builds expire after 7 days (see above).

## Troubleshooting

- **"Failed to register bundle identifier"**: change the bundle ID to something unique (step 3).
- **"Untrusted Developer"**: trust the certificate (step 7).
- **The phone isn't listed in Xcode**: unlock it, trust the Mac, enable Developer Mode, and check *Window ▸ Devices and Simulators*.
- **Simulate Location menu is greyed out**: the app must be running under the debugger. *Edit Scheme ▸ Run ▸ Options ▸ Allow Location Simulation* must be on (it is in the shared scheme).
- **The map is blank**: check the network connection. MapKit tiles need internet.
