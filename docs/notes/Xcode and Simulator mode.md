# Xcode and Simulator mode

This mode is for developers. Export a GPX file from Loci and play it with Xcode's
*Debug ▸ Simulate Location*, or in the iOS Simulator with `xcrun simctl location`
(`scripts/simulate.sh` wraps it). Only the app being debugged, or the Simulator, sees the location.

## Related
- [[GPX]]: file format and testing guide
- [[Routes]]: build or import routes to export
- Up: [[Loci]]
