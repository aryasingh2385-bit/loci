<img src="Loci/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" width="120" alt="Loci icon">

# Loci

Loci makes your iPhone think it's somewhere else. Pick any place on the map, tap Start, and Maps,
Weather and every other app see you there. It doesn't need a jailbreak or a paid developer account.

There are two apps, and you can use either one on its own:

| | Loci (iPhone app) | Loci Desktop (Windows) |
|---|---|---|
| Changes your location from | The iPhone itself, anywhere | A PC, while the iPhone stays connected |
| Installed on | The iPhone | The PC, with nothing on the phone |
| Needs | The free Clash Mi app | iTunes from apple.com |
| Renewing | Every 7 days with a free Apple ID | Never |
| Download | [Newest `loci-x.x.x.ipa`](https://github.com/aryasingh2385-bit/loci/releases/latest) | [Newest `desktop-v` release](https://github.com/aryasingh2385-bit/loci/releases?q=desktop) |

[What's new](CHANGELOG.md) lists the changes in every version. Loci Desktop has its own guide in
[docs/DESKTOP.md](docs/DESKTOP.md). The rest of this page is about the iPhone app, and you don't
need to know how to code to follow it.

> Use Loci only on your own iPhone. The pairing file works like a key to your phone, so never share
> it.

## Contents

1. [What Loci does](#1-what-loci-does)
2. [What you need](#2-what-you-need)
3. [Install from Windows](#3-install-from-windows)
4. [Install from a Mac](#4-install-from-a-mac)
5. [Set up Whole iPhone](#5-set-up-whole-iphone)
6. [Using Loci](#6-using-loci)
7. [Every 7 days: renew the app](#7-every-7-days-renew-the-app)
8. [After the iPhone restarts](#8-after-the-iphone-restarts)
9. [Getting a new version](#9-getting-a-new-version)
10. [Troubleshooting](#10-troubleshooting)
11. [Limits](#11-limits)
12. [For developers](#12-for-developers)

## 1. What Loci does

- Find a place by searching, tapping the map, typing coordinates, or pasting a Google or Apple Maps
  link.
- Tap Start to go there, and Move here to jump somewhere else without stopping.
- Walk, run, bike or drive around with an on-screen joystick.
- Play a route from a GPX file, a built-in sample or your saved places.
- Save places you use often. The last 10 you visited are kept too.
- See the place and a timer on the Lock Screen and in the Dynamic Island.
- Stop automatically after 30 minutes, 1, 2 or 4 hours.
- Get an alert if the connection drops, and another when it's back.
- See what's wrong when Loci can't connect, and open Clash Mi with one tap if it's off.

A parked location drifts a few metres, like real GPS, and a battery saver slows the updates down
while you stay in one place. The app is black, white and grey throughout.

## 2. What you need

- An iPhone on iOS 17.4 or later. Loci was built and tested on iOS 27.
- A USB cable.
- A free Apple ID.
- A Windows PC or a Mac, to install Loci and renew it every 7 days.
- [Clash Mi](https://apps.apple.com/app/clash-mi/id6744321968), free on the App Store. Loci turns
  it on when you tap Start.

## 3. Install from Windows

1. Install these on the PC:
   - iTunes and iCloud from apple.com. The Microsoft Store versions don't work for this.
   - [Sideloadly](https://sideloadly.io), which signs Loci and puts it on the iPhone.
   - [Loci Desktop](https://github.com/aryasingh2385-bit/loci/releases?q=desktop), only if
     your iPhone is older than iOS 27 or something doesn't work on the phone.
2. Download the newest `loci-x.x.x.ipa` from
   [Releases ▸ Latest](https://github.com/aryasingh2385-bit/loci/releases/latest).
3. Plug in the iPhone, unlock it and tap Trust.
4. Open Sideloadly and drag the `.ipa` in. Type your Apple ID. Under Advanced Options, untick
   *Use automatic bundle ID* and enter one of your own, such as `com.yourname.loci`. Write it down,
   because you need the same one every time you renew. Click Start.
5. On the iPhone, go to Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust.
6. Turn on Settings ▸ Privacy & Security ▸ Developer Mode. The phone restarts, and then you tap
   Turn On. If the switch isn't there, click Show the switch in Loci Desktop's Setup tab.

Your Apple ID password only goes to Apple. Carry on with
[section 5](#5-set-up-whole-iphone).

## 4. Install from a Mac

1. Install the Xcode version that matches your iPhone. iOS 27.3, for example, needs Xcode 27.3. It's
   in the Mac App Store or at
   [developer.apple.com/download/applications](https://developer.apple.com/download/applications/).
   Open it once so it can install its extra parts, including the iOS platform.
2. In Xcode ▸ Settings ▸ Accounts, press + and sign in with your Apple ID.
3. Open Terminal and paste:

   ```bash
   cd ~
   git clone https://github.com/aryasingh2385-bit/loci.git
   cd loci
   ./scripts/fetch-idevice.sh
   ```

   The last line downloads the library that Whole iPhone needs. If the Mac offers to install the
   Command Line Developer Tools, accept and run the lines again.
4. Run this on its own, because it asks you a question:

   ```bash
   ./scripts/setup-signing.sh
   ```

   It finds your Team ID and asks for a bundle ID, a unique name such as `com.yourname.loci`.
5. Plug in the iPhone, unlock it and tap Trust. Turn on Settings ▸ Privacy & Security ▸ Developer
   Mode, let the phone restart, and tap Turn On.
6. Run `open Loci.xcodeproj`, choose your iPhone at the top of Xcode and press Run (⌘R).
7. The first time, the phone blocks the app. Go to Settings ▸ General ▸ VPN & Device Management ▸
   your Apple ID ▸ Trust, then press Run again.

[docs/SETUP-MAC.md](docs/SETUP-MAC.md) explains each step in more detail, including how to remove
Xcode afterwards.

## 5. Set up Whole iPhone

You do this once. Until it's done, the fake location only shows inside Loci and the main screen has
a *Set up Whole iPhone* link. Tap that link, or the gear ▸ Whole iPhone setup. Loci shows one step at
a time and opens the next one when you finish it.

### 5.1 Developer Mode and pairing

1. If Developer Mode isn't on yet, turn it on in Settings ▸ Privacy & Security ▸ Developer Mode.
2. On iOS 27 or later, join Wi-Fi and tap Pair in Loci's setup screen. Allow notifications and the
   local network when iOS asks.
3. Go to Settings ▸ Privacy & Security ▸ Developer Mode. Under Other Devices, tap Loci and enter
   your passcode.
4. A notification shows a 6-digit code. Type it in. If you miss it, it's also on Loci's setup
   screen.

You don't need a computer for this. On older iOS versions, or if pairing on the phone doesn't work,
use a [pairing file](docs/notes/Pairing%20file.md) from a computer instead.

### 5.2 Clash Mi

1. In Loci's setup screen, tap Get Clash Mi and install it.
2. Back in Loci, tap Add Profile. Clash Mi opens with the profile filled in. If it asks about
   overwriting, choose No Overwrite, because Clash Mi's own settings can remove the address Loci
   needs. Save the profile, select it, and keep the mode on Rule. If nothing is filled in, add a
   profile in Clash Mi from this link:

   ```
   https://raw.githubusercontent.com/StikDebug/StikDebug/main/loopback.yaml?overwrite=false
   ```
3. Back in Loci, tap Connect, and allow the VPN configuration when iOS asks.
4. Go back to Loci's setup screen. *Connect Clash Mi* gets a tick when it's working. If Clash Mi
   opened but stayed off, turn it on inside Clash Mi.

If you added the profile before Loci 1.0.7, delete it in Clash Mi and add it again this way.

The profile gives Loci a way to reach the iPhone's own developer service. The rest of your internet
traffic goes straight out, with no proxy server in between.

### 5.3 Finish

Stay on Wi-Fi. Loci tests the connection by itself and loads Apple's developer image if it's
missing, a 20 MB download the first time. When the screen says *Loci is ready*, close it. From now
on, every simulation applies to the whole iPhone. If it fails, the message says what to fix, and
[Troubleshooting](#10-troubleshooting) has more.

## 6. Using Loci

1. Pick a place.
2. Tap Start. If the VPN is off, Clash Mi opens and connects.
3. When the banner says *Your location is on*, tap it to go back to Loci. Clash Mi can't switch back
   by itself. ◀ Loci in the top left corner also works.
4. Open Apple Maps to check. The blue dot should be at the place you picked.
5. Tap Stop when you're done. Your real location comes back within a few seconds, and Loci opens
   Clash Mi to turn it off.

If you don't want to see Clash Mi at all, iOS can connect the VPN whenever you open Loci. The
[Clash Mi note](docs/notes/Clash%20Mi.md#skip-the-app-switch-optional) has the steps.

Keep Loci open in the background while a simulation runs. Swiping it away ends the simulation. The
fake location applies to every app, so tap Stop before you need real directions.

### The buttons

| Button | What it does |
|---|---|
| # | Type or paste coordinates |
| ☆ under the card | Your saved places |
| ☆ on the card | Save the place you picked |
| Route | Import a GPX file, pick a sample or build a route, then choose a speed |
| Gear | Whole iPhone setup, natural wobble, battery saver, app expiry, GPX export and logs |
| Timer, next to Start and Stop | Stop automatically |
| Controller, on the right of the map | The joystick, while you're parked. Tap the speed under it to switch between Walk, Run, Bike and Drive |

Tap the empty search bar to see your recent places. Long-press the place name to copy its
coordinates.

### On mobile data

iOS won't open this connection while mobile data is the only network, but one that's already open
keeps working. If you start without Wi-Fi, Loci asks you to do this:

1. Check that Clash Mi is connected while Mobile Data is still on. iOS won't start a VPN with no
   network at all.
2. Turn Mobile Data off in Control Center and leave Clash Mi on.
3. Wait a few seconds for *Connected. Turn Mobile Data back on*.
4. Turn it back on. The simulation keeps running.

## 7. Every 7 days: renew the app

With a free Apple ID, apps you install yourself stop opening after 7 days. Loci notifies you a day
before and 2 hours before, and shows the exact time under the gear ▸ App signature. Renewing keeps
your saved places and pairing.

- On Windows, run Sideloadly again with the newest `.ipa` and the same bundle ID. If the bundle ID
  changes, you get a second, empty copy of Loci. If you first installed from a Mac, use the bundle
  ID you chose there. Sideloadly can also renew over Wi-Fi while the PC is on.
- On a Mac, plug in the iPhone, open `Loci.xcodeproj` and press Run.
- On the iPhone itself, SideStore can renew and update Loci. It takes more setup, which
  [docs/SIDESTORE.md](docs/SIDESTORE.md) covers.

A paid Apple Developer account ($99 a year) makes installs last a year.

## 8. After the iPhone restarts

A restart brings your real location back and removes Apple's developer image, which the location
service is part of. Open Loci on Wi-Fi and tap Start again. Loci loads the image by itself, which
takes a little longer than a normal start.

Some iOS versions, mostly betas, may refuse the image. If Loci says it couldn't load it:

- On Windows, plug in the iPhone, open Loci Desktop ▸ Setup and click Set up under *Set up location
  access*.
- On a Mac, plug in the iPhone with Xcode open for a moment. This also works when Loci Desktop is
  refused.

## 9. Getting a new version

On Windows, download the newest `.ipa` from
[Releases ▸ Latest](https://github.com/aryasingh2385-bit/loci/releases/latest) and install it with
Sideloadly, using the same bundle ID.

On a Mac, close Xcode and run this, then plug in the iPhone and press Run:

```bash
cd ~/loci
git pull
./scripts/fetch-idevice.sh
open Loci.xcodeproj
```

If you're coming from 1.0.5 or older, do [5.2](#52-clash-mi) once after updating. Loci used to rely
on LocalDevVPN and now uses Clash Mi. You can delete LocalDevVPN unless you use SideStore.

## 10. Troubleshooting

| Problem | Fix |
|---|---|
| Loci won't open after a week | The 7 days ran out. See [section 7](#7-every-7-days-renew-the-app). |
| *Untrusted Developer* | Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust. |
| Developer Mode isn't in Settings | Click Show the switch in Loci Desktop, or plug into a Mac with Xcode open. |
| Test Connection is greyed out | Pair first (5.1). If you built Loci on a Mac, also run `./scripts/fetch-idevice.sh` and build again. |
| *Clash Mi isn't connected* or *Clash Mi's tunnel is off* | Tap the message to open Clash Mi. If it stays off, select the loopback profile there and turn it on yourself. |
| *No network, so Clash Mi is off* | Join any Wi-Fi, or turn Mobile Data on and connect Clash Mi before you turn Mobile Data off again. |
| *Clash Mi is on, but 10.7.0.1 didn't answer* | In Clash Mi, set the loopback profile to No Overwrite and reconnect. It can also happen after a restart: if you have LocalDevVPN, turn it on once, run the test, then switch back to Clash Mi. |
| *The iPhone's developer service isn't answering* | Check that Developer Mode is on and you're on Wi-Fi, then restart the iPhone. Loci 1.0.6 shows this as *device socket io failed*. |
| Loci stays on Connecting | iOS runs one VPN at a time, so turn off any other VPN. Then check Clash Mi as above. If it opens without connecting, turn it on inside Clash Mi. |
| Loci isn't under Other Devices | Stay on Wi-Fi and keep Loci's setup screen open behind Settings. Check that Loci is on in Settings ▸ Privacy & Security ▸ Local Network, then tap Cancel and Pair again. |
| The code doesn't work | Tap Loci under Other Devices again to get a new code. |
| Pairing rejected | Pair again (5.1). Changing your passcode, resetting the phone or turning off Developer Mode makes the old pairing useless. |
| *Couldn't load Apple's developer image* | Keep the iPhone unlocked and on Wi-Fi, and try again. If it still fails, see [section 8](#8-after-the-iphone-restarts). |
| Loci Desktop: *The iPhone refused the developer image* | Unlock the phone, stay on the Home Screen and try again. If it still fails, plug into a Mac with Xcode open once. |
| *Turn off Mobile Data for a moment* | See [On mobile data](#on-mobile-data). |
| No banner after Start | Allow notifications in Settings ▸ Loci ▸ Notifications. |
| Nothing on the Lock Screen or Dynamic Island | Turn on Settings ▸ Loci ▸ Live Activities. iOS ends the card after about 8 hours, and opening Loci brings it back. |
| One app ignores the fake location | Some apps check for simulated locations. See [Limits](#11-limits). |
| Xcode: *requires a development team* | Add your Apple ID in Xcode ▸ Settings ▸ Accounts, then run `./scripts/setup-signing.sh`. |
| Xcode: *bundle identifier is not available* | Run `./scripts/setup-signing.sh` and pick a more unusual one. |
| Xcode: *iOS xx is not installed* | Your Xcode is older than your iOS. Install the matching one. |

## 11. Limits

- Apple doesn't offer this as an official feature. Loci uses the developer location service that
  Xcode uses, so an iOS update can break it until Loci is updated.
- Apps can tell. iOS marks every simulated location, and many games and some banking and delivery
  apps refuse it. Loci doesn't hide the mark.
- You can't keep your real location in some apps and a fake one in others.
- A free Apple ID allows 3 self-installed apps at a time and 10 new app IDs a week. Loci uses 2 app
  IDs, one for the app and one for its Lock Screen card.
- Loci can't go on the App Store.

Follow the rules of the apps you use it with. [docs/CAPABILITIES.md](docs/CAPABILITIES.md) has more
detail.

## 12. For developers

The iPhone app is SwiftUI, MapKit, CoreLocation and ActivityKit, targets iOS 17 and has no package
dependencies. Whole iPhone links the MIT-licensed [idevice](https://github.com/jkcoxson/idevice)
Rust library (v0.1.68). Loci Desktop is Tauri 2 with the same library.
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) shows how the parts fit together.

| Folder | What's in it |
|---|---|
| `Loci/Core` | Coordinates, GPX, route timing, update policy, expiry and the pairing port search, in plain Swift with unit tests |
| `Loci/App`, `Views`, `Services`, `Models`, `Support` | The app |
| `Loci/Device` | Whole iPhone: pairing, developer image, Clash Mi, connection |
| `Loci/Shared`, `LociWidgets` | The Lock Screen and Dynamic Island card |
| `LociTests` | Unit tests |
| `Config` | The version, signing defaults and your own `Local.xcconfig` (git-ignored) |
| `Vendor/idevice` | Where the idevice library goes (downloaded, never committed) |
| `scripts` | Fetch or build idevice, signing, project generator, SideStore source, Simulator helper |
| `desktop` | Loci Desktop |
| `docs` | Guides, and linked notes in `docs/notes` |

GitHub Actions builds both apps. [build.yml](.github/workflows/build.yml) runs on a Mac for every
code change: it builds idevice, runs the tests in the iOS Simulator and packages an unsigned
`loci-<version>.ipa`. On `main`, a second job on Linux publishes it as release `v<version>` and
updates `sidestore.json`. The version is in `Config/Version.xcconfig`.

GitHub's Macs are often all busy. You can start the workflow by hand (Actions ▸ Build Loci ▸ Run
workflow) and choose another Mac, such as `macos-26-intel` or `macos-15-intel`. Intel Macs skip the
Simulator tests. To publish a build that already finished, put its run number in `from_run`.

[desktop.yml](.github/workflows/desktop.yml) builds the Windows installer and publishes it as
`desktop-v<version>`.

Run `./scripts/build-idevice.sh` to build idevice yourself (needs Rust), and
`ruby scripts/generate-project.rb .` to regenerate the Xcode project after adding files (needs
`gem install xcodeproj`).

## More guides

[Install from Windows](docs/SETUP-WINDOWS.md) · [Install from a Mac](docs/SETUP-MAC.md) ·
[Loci Desktop](docs/DESKTOP.md) · [SideStore](docs/SIDESTORE.md) · [Signing](docs/SIGNING.md) ·
[GPX](docs/GPX.md) · [Capabilities](docs/CAPABILITIES.md) · [Architecture](docs/ARCHITECTURE.md) ·
[Changelog](CHANGELOG.md)

If you open this folder in Obsidian, start at [[Loci]].
