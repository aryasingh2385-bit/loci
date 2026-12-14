# GPX testing

GPX is an XML format for GPS points. Loki reads `<wpt>` (waypoints), `<trkpt>` (tracks) and
`<rtept>` (routes), with optional `<time>` and `<ele>` values.

## In Loki

- **Route ▸ Import GPX** (or open a `.gpx` file from Files, AirDrop or Mail with Loki).
- **Route ▸ Samples** has four bundled files: Golden Gate Bridge walk, Shibuya to Harajuku,
  a London Thames drive, and the Eiffel Tower (a single point).
- Choose **Use GPX timing** to replay the recorded pace, or pick Walk, Run, Cycle, Drive or
  Highway speed. Playback can run from ½× to 25×, loop, pause and restart.
- With **Whole iPhone** selected, the route moves the location every app sees.

## Export for Xcode

**Route ▸ Export for Xcode** and **Developer ▸ Export current location** write GPX files in
the format Xcode's *Debug ▸ Simulate Location* plays: one `<wpt>` for a fixed place, or several
`<wpt>` with `<time>` for movement. Add the file to an Xcode project and pick it from the
Simulate Location menu while debugging.

## iOS Simulator (Mac)

```bash
xcrun simctl location booted set 48.858370,2.294481
scripts/simulate.sh route "Loki/Resources/GPX/London Thames Drive.gpx" 14
xcrun simctl location booted clear
```

## Writing your own file

```xml
<?xml version="1.0" encoding="UTF-8"?>
<gpx version="1.1" creator="me" xmlns="http://www.topografix.com/GPX/1/1">
  <wpt lat="51.5007" lon="-0.1246"><time>2024-01-01T09:00:00Z</time></wpt>
  <wpt lat="51.5033" lon="-0.1196"><time>2024-01-01T09:05:00Z</time></wpt>
</gpx>
```

## Related
- [[Routes]] · [[Xcode and Simulator mode]]
- Up: [[Loki]]
