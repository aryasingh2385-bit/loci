# Changelog

Each release is published on [GitHub Releases](https://github.com/aryasingh2385-bit/loci/releases)
as `loci-<version>.ipa`. [[Updating Loci]] explains how to install a new one. [Loci Desktop](#loci-desktop) has
its own versions, at the end.

## 1.0.8 (not released yet)
- Pair on the iPhone itself, without a computer, on iOS 27 or later. Loci shows up in the Developer Mode settings and gives you a 6-digit code to type in. A [[Pairing file]] still works.
- Loci loads Apple's developer image by itself, during setup and after an iPhone restart. Before, that needed Loci Desktop or Xcode.
- Setup shows one step at a time and moves on when a step is done. The last step runs the connection test for you.

## 1.0.7 (2026-12-26)
- Loci finds the iPhone's developer service when iOS moves it to another port. Before, that needed a restart.
- Loci now says when Clash Mi isn't connected, and one tap opens it to connect. Before, it kept showing Connecting or asking you to turn off Mobile Data.
- With no Wi-Fi and no mobile data, Loci explains that iOS can't start a VPN and what to do. [[Mobile data]]
- Add Profile asks Clash Mi not to overwrite the loopback profile, because its own settings can remove the address Loci needs. [[Clash Mi]]
- Test Connection says whether Clash Mi's tunnel is off or its settings are wrong, instead of a plain timeout.

## 1.0.6 (2026-12-23)
- Loci now uses Clash Mi instead of LocalDevVPN. Start turns Clash Mi on and Stop turns it off. Clash Mi can't switch back by itself, so Loci shows a banner once your location is on: tap it to go back. [[Clash Mi]]
- Whole iPhone setup has buttons to get Clash Mi, add its loopback profile and connect. The old "Apply simulation to whole iPhone" switch is gone, since Whole iPhone is always on.
- Fixed: tapping Start right after Stop could turn the VPN off again, or show Active while your real location was showing.
- Fixed: a dropped connection couldn't come back while the iPhone was locked.
- Fixed: an auto-stop in the background could be cut off before your real location was restored.
- Fixed: battery saver still re-sent a parked location every 5 seconds. It's now every 8.
- Fixed: the Lock Screen card could stay on "Simulated location" if the place name didn't load the first time.
- Fixed: the joystick got stuck at the date line. Places started from Saved or typed coordinates now show under Recent.

## 1.0.5 (2026-12-17)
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
- LocalDevVPN connects on Start and disconnects on Stop, then switches back to Loci.
- Works on mobile data: Loci asks you to turn Mobile Data off briefly while it connects, and the session keeps running after you turn it back on. [[Mobile data]]
- Signing settings moved to `Config/Local.xcconfig`, filled in by `scripts/setup-signing.sh`, so `git pull` never conflicts. [[SIGNING]]
- The version shows under Developer ▸ App signature, and releases are named `loki-<version>.ipa`.
- A [[README]] that covers every step from install to daily use.

## 1.0 (2026-12-13)
- First version: map, search with autocomplete, pins, coordinates, [[Saved places]], [[Routes]] and GPX.
- [[Loci only mode]], [[Whole iPhone mode]] (idevice with a [[Pairing file]] and LocalDevVPN), and [[Xcode and Simulator mode]].
- GitHub Actions builds the app in the cloud. You install it from a Mac, or from Windows with Sideloadly.

## Loci Desktop

Published as `desktop-v<version>`. See [[DESKTOP]].

- 1.0.3 (2026-12-23): the Setup tab covers Clash Mi instead of LocalDevVPN.
- 1.0.2 (2026-12-16): skips loading the developer image when it's already there, and explains better when the iPhone refuses it.
- 1.0.1 (2026-12-16): a map that needs no key, a pin icon, a cleaner iPhone menu, and Sideloadly steps in Setup.
- 1.0.0 (2026-12-16): first version, with the map, saved places, the Setup tab and pairing file export.

Up: [[Loci]]
