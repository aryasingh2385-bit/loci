# Changelog

Each release is published as `loki-<version>.ipa` on
[GitHub Releases](https://github.com/aryasingh2385-bit/loki/releases). How to install a new one:
[[Updating Loki]].

## 1.0.1 (2026-12-14)
- **Dynamic Island and Lock Screen** card while simulating: place, timer, status, mode. [[Live Activity]]
- **Expiry reminders**: shows when the free install expires; notifies 1 day and 2 hours before. [[Expiry reminders]]
- **LocalDevVPN automation**: connects on Start and disconnects on Stop, switching back to Loki. [[LocalDevVPN]]
- **Mobile data support**: guides a short Mobile Data off while connecting; the session survives turning it back on. [[Mobile data]]
- Signing settings moved to `Config/Local.xcconfig` with `scripts/setup-signing.sh`, so `git pull` never conflicts. [[SIGNING]]
- Version shown under Developer ▸ App signature; releases now named `loki-<version>.ipa`.
- Full start-to-finish [[README]].

## 1.0 (2026-12-13)
- First version: map, search with autocomplete, pins, coordinates, [[Saved places]], [[Routes]] and GPX.
- [[Loki only mode]], [[Whole iPhone mode]] (idevice + [[Pairing file]] + [[LocalDevVPN]]), and [[Xcode and Simulator mode]].
- Cloud build on GitHub Actions; installs from a Mac or from Windows with Sideloadly.

Up: [[Loki]]
