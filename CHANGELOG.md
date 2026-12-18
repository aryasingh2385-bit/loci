# Changelog

Each release is published on [GitHub Releases](https://github.com/aryasingh2385-bit/loci/releases)
as `loci-<version>.ipa`. [[Updating Loci]] explains how to install a new one.

## 1.0.6 (2026-12-18)
- Clash Mi works like LocalDevVPN: if LocalDevVPN isn't installed (it isn't on every country's App Store), Loci turns Clash Mi on when you press Start and off when you press Stop. Tap "◀ Loci" at the top left to come back after it connects. Setup step 3 has a button that adds the loopback profile to Clash Mi.

## 1.0.5 (2026-12-15)
- Battery saver (Settings): while you're parked on a spot, Loci updates the location every 8 seconds instead of every second, and checks your real location only roughly. The joystick and routes still run at full speed. [[Wobble and auto-stop]]

## 1.0.4 (2026-12-14)
- Joystick: while parked on a spot, tap the controller button on the right to walk around with an on-screen stick. Tap the speed under it to switch between Walk, Run, Bike and Drive. [[Joystick and recents]]
- Connection-drop alerts: if Whole iPhone drops mid-simulation, you get an alert right away (apps may see your real location meanwhile), the Lock Screen card says Reconnecting, Loci retries every 2 seconds at first, and a second alert tells you when it's back and how long it was off.
- Recent places: tap the search bar to see the last 10 places you simulated, with a Clear button.

## 1.0.3 (2026-12-14)
- SideStore source: add `sidestore.json` in SideStore to install Loci and update it with one tap. See [[SIDESTORE]].
- Black, white and grey everywhere: the app, the map pins, the Dynamic Island and the icon.
- The Lock Screen card shows only the place, the timer, and Active or Connecting. No coordinates.
- A simpler main screen: Start and Stop, the place name, and four icon shortcuts. Coordinates moved to a long-press, and Developer is now Settings (gear icon). [[Live Activity]]
- The Loci only / Whole iPhone switch is gone. Loci always uses Whole iPhone once a pairing file is in, and shows a "Set up Whole iPhone" link until then.
- Fixed a black screen on a fresh install.
- Natural wobble: a parked location drifts within about 5 metres, like real GPS. On by default, switch under the gear.
- Auto-stop timer next to Start/Stop: 30 minutes, 1, 2 or 4 hours. Loci stops and notifies you when it runs out.
- The map opens on your real location, a few km across, with a white dot marking where you are.
- The 2D/3D button moved from the top corner down to the round map buttons on the right, where it's easy to reach.
- See [[Wobble and auto-stop]].

## 1.0.2 (2026-12-14)
- The app is now called Loci (it was Loki). Releases are named `loci-<version>.ipa`.
- New icon: a trickster mask shaped like a map pin, with the ᛚ rune on its forehead.
- Saved places, your last location, Whole iPhone settings and the pairing file carry over. Keep the bundle ID you already use (for example `com.arya.loki`) when you install.
- The URL scheme is now `loci://`, so LocalDevVPN switches back to Loci after it connects.

## 1.0.1 (2026-12-14)
- A card on the Dynamic Island and Lock Screen while simulating, with the place, a timer, the status and the mode. [[Live Activity]]
- Loci shows when the free install expires and notifies you 1 day and 2 hours before. [[Expiry reminders]]
- LocalDevVPN connects on Start and disconnects on Stop, then switches back to Loci. [[LocalDevVPN]]
- Works on mobile data: Loci asks you to turn Mobile Data off briefly while it connects, and the session keeps running after you turn it back on. [[Mobile data]]
- Signing settings moved to `Config/Local.xcconfig`, filled in by `scripts/setup-signing.sh`, so `git pull` never conflicts. [[SIGNING]]
- The version shows under Developer ▸ App signature, and releases are named `loki-<version>.ipa`.
- A [[README]] that covers every step from install to daily use.

## 1.0 (2026-12-13)
- First version: map, search with autocomplete, pins, coordinates, [[Saved places]], [[Routes]] and GPX.
- [[Loci only mode]], [[Whole iPhone mode]] (idevice with a [[Pairing file]] and [[LocalDevVPN]]), and [[Xcode and Simulator mode]].
- GitHub Actions builds the app in the cloud. You install it from a Mac, or from Windows with Sideloadly.

Up: [[Loci]]
