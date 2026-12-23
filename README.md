<img src="Loci/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" width="120" alt="Loci icon">

# Loci: location simulator for iPhone

Loci lets you pick any place on Earth and make your iPhone act as if it's there. The fake location
can stay inside Loci, or it can apply to the whole iPhone (Maps, Weather and every other app)
through Apple's own developer location service, the same one Xcode uses.

This README covers everything from a fresh setup to daily use. You don't need to know how to code.

Loci used to be called Loki. If you installed Loki before, install Loci with the same bundle ID you used then and your saved places and settings carry over.

**Loci Desktop** changes your iPhone's location from a Windows PC while the phone is plugged in,
with no app needed on the phone. It also makes the pairing file and loads Apple's developer image
for you. Download `Loci-Desktop-x.x.x-Windows-setup.exe` from
[Releases](https://github.com/aryasingh2385-bit/loci/releases) (the `desktop-v` ones) and see
[docs/DESKTOP.md](docs/DESKTOP.md).

> Use it only on your own iPhone. Whole-iPhone mode relies on Developer Mode and a pairing file
> that works like a key to your phone, so never share that file.

## Contents

1. [What Loci does](#1-what-loci-does)
2. [What you need](#2-what-you-need)
3. [Install with a Mac (recommended)](#3-install-with-a-mac-recommended)
4. [Install from Windows (no Mac)](#4-install-from-windows-no-mac)
5. [Turn on whole-iPhone mode](#5-turn-on-whole-iphone-mode)
6. [Using Loci](#6-using-loci)
7. [Every 7 days: renew the app](#7-every-7-days-renew-the-app)
8. [After the iPhone restarts](#8-after-the-iphone-restarts)
9. [Getting a new version](#9-getting-a-new-version)
10. [Troubleshooting](#10-troubleshooting)
11. [Removing Xcode from a borrowed Mac](#11-removing-xcode-from-a-borrowed-mac)
12. [Limits](#12-limits)
13. [For developers](#13-for-developers)

## 1. What Loci does

You get a map that opens on where you are (standard, hybrid or satellite, with a 2D/3D button by
the other map buttons, a compass and a scale) and a search
bar that suggests countries, cities, streets, addresses and places as you type. You can also paste
coordinates or a Google or Apple Maps link into it, tap the map to drop a pin, or type a latitude
and longitude by hand in formats like `37.33, -122.03` or `40°41'21"N 74°2'40"W`. The card shows
the place name and address; long-press it to copy the coordinates.

From there you start a simulation at that spot, or tap Move here to jump somewhere else while one
is running. Places you use often can be saved, renamed, reordered and deleted, and one tap moves
the simulation to any of them.

Routes let the location travel instead of sitting still. Import a GPX file, use one of the four
built-in samples, or build a route from saved places, then play it at walking, running, cycling,
driving or highway speed. You can pause it or loop it.

The map opens on where you really are, marked with a white dot. The whole app is black, white and
grey. The main screen keeps to the essentials: a search bar,
the place you picked, Start or Stop, and four icon shortcuts (coordinates, saved places, routes and
settings). While a simulation runs, the Lock Screen and Dynamic Island show just the place, a timer,
and Active or Connecting. Loci also notifies you before your free install expires. Under the gear
there's GPX export for Xcode and a panel with live location feeds and logs.

### Where the fake location applies

Once Whole iPhone is set up, every simulation applies to the whole iPhone. There's no switch for
it. Until then, the location only moves inside Loci's own map, and the card shows a
*Set up Whole iPhone* link.

| Setup | What sees the fake location | What it needs |
|---|---|---|
| Whole iPhone (normal) | Every app on the iPhone | Developer Mode, a pairing file, and the free Clash Mi app |
| Not set up yet | Only Loci's own map | Nothing |
| Xcode / Simulator | An app you're debugging, or the iOS Simulator | A Mac with Xcode |

## 2. What you need

- An iPhone on iOS 17.4 or later. Loci was built and tested on iOS 27.
- A USB cable for the iPhone.
- A free Apple ID. You don't need a paid developer account.
- A Mac (section 3) or a Windows PC (section 4). The Mac route is simpler, and you only need the
  Mac for setup and for renewing every 7 days.
- For whole-iPhone mode, the free Clash Mi app from the App Store.

## 3. Install with a Mac (recommended)

### 3.1 Install Xcode

1. Install the Xcode version that matches your iPhone's iOS version. iOS 27.3, for example, needs
   Xcode 27.3. It's in the Mac App Store, and versions for beta iOS releases are at
   [developer.apple.com/download/applications](https://developer.apple.com/download/applications/)
   (sign in with any Apple ID).
2. Open Xcode once and let it install its extra components, including the iOS platform.
3. Go to Xcode ▸ Settings ▸ Accounts, press +, choose Apple ID and sign in. You type the password
   into Xcode, and it only goes to Apple.

It doesn't matter which Apple ID the Mac itself uses. Xcode keeps its own list of accounts.

### 3.2 Download Loci

Open Terminal (press ⌘-Space and type Terminal) and paste:

```bash
cd ~
git clone https://github.com/aryasingh2385-bit/loci.git
cd loci
./scripts/fetch-idevice.sh
```

If the Mac offers to install the Command Line Developer Tools, click Install and run the commands
again.

No git? On the GitHub page click Code ▸ Download ZIP, unzip it into your home folder and rename the
folder to `loci`. Then run `cd ~/loci` and `./scripts/fetch-idevice.sh` in Terminal.

`fetch-idevice.sh` downloads the library behind whole-iPhone mode. Loci builds without it, but the
location will then only move inside Loci.

### 3.3 Set up signing (once)

Still in the `loci` folder, run this line on its own, because it may ask you a question:

```bash
./scripts/setup-signing.sh
```

The script finds your Team ID from the Apple ID you added to Xcode and asks for a bundle ID: a
unique name for your copy of the app, such as `com.yourname.loci` (letters, numbers and dots). It
saves both in `Config/Local.xcconfig`, which stays on your computer.

If it can't find your Team ID, press Enter to skip it. Then pick your Personal Team in Xcode under
Signing & Capabilities for the Loci target.

### 3.4 Prepare the iPhone

1. Plug the iPhone into the Mac, unlock it and tap Trust. Enter your passcode if it asks.
2. Turn on Settings ▸ Privacy & Security ▸ Developer Mode. The switch shows up near the bottom once
   the phone has been connected to Xcode. The phone restarts, and afterwards you tap Turn On.

### 3.5 Build and install

1. Run `open Loci.xcodeproj`, or double-click `Loci.xcodeproj` in Finder.
2. Choose your iPhone as the run destination at the top of Xcode.
3. Press Run (the ▶ button, or ⌘R). The first build takes a few minutes.
4. The first time, the phone blocks the app. Go to Settings ▸ General ▸ VPN & Device Management,
   tap your Apple ID, tap Trust, and press Run again.

Loci is now on your iPhone. Allow Location and Notifications when it asks. For whole-iPhone mode,
carry on with [section 5](#5-turn-on-whole-iphone-mode).

## 4. Install from Windows (no Mac)

Windows can't build iPhone apps, so GitHub builds Loci for you. You sign and install that build
from Windows.

### 4.1 Install the tools on Windows

- iTunes and iCloud from apple.com, not the Microsoft Store versions. They provide the iPhone USB
  drivers.
- [Sideloadly](https://sideloadly.io), which signs and installs the app.
- [idevice_pair for Windows](https://github.com/jkcoxson/idevice_pair/releases), which makes the
  pairing file.

### 4.2 Download and install Loci

1. Download the newest `loci-x.x.x.ipa` (for example `loci-1.0.5.ipa`) from
   [Releases ▸ Latest](https://github.com/aryasingh2385-bit/loci/releases/latest).
2. Plug in the iPhone, unlock it and tap Trust.
3. Open Sideloadly, drag the `.ipa` in and enter your Apple ID. Under Advanced Options you can set
   your own Bundle ID (for example `com.yourname.loci`) or leave it on automatic. Whichever you
   pick, use the same one every time you renew. Click Start. Your password only goes to Apple.
4. On the phone, go to Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust.
5. Turn on Settings ▸ Privacy & Security ▸ Developer Mode. The phone restarts.

Then carry on with [section 5](#5-turn-on-whole-iphone-mode).

## 5. Turn on whole-iPhone mode

Without this, the fake location only shows inside Loci.

### 5.1 Make the pairing file

1. Keep the iPhone plugged in and unlocked.
2. Open idevice_pair on the Mac or PC and pick your iPhone. It should say *Developer mode:
   Enabled*.
3. Under Pairing file, choose Remote pairing (also called RPPairing) and click Create. Approve any
   prompt on the phone.
4. Save the file.
5. Get it onto the iPhone. From a Mac, AirDrop it and choose Loci. From Windows, put it in iCloud
   Drive or OneDrive or email it to yourself, then in Loci open the gear ▸ Whole iPhone setup ▸
   Import File and pick it.

Loci Desktop can make the same file: plug in the iPhone, open the Setup tab and click Save pairing
file.

Keep the file private. Once Loci has it, delete the copy on the computer or store it somewhere safe.

### 5.2 Set up Clash Mi

1. In Loci, open the gear ▸ Whole iPhone setup and tap Get Clash Mi.
2. Back in Loci, tap Add Profile. Clash Mi opens with the loopback profile filled in. Save it, then
   select it. If nothing is filled in, add a profile in Clash Mi from this link:
   `https://raw.githubusercontent.com/StikDebug/StikDebug/main/loopback.yaml`
3. Back in Loci, tap Connect. Allow the VPN configuration the first time.

From then on Loci takes care of it. If you tap Start while the VPN is off, Loci opens Clash Mi and
it connects. Clash Mi can't switch back by itself, so tap the banner that says your location is on,
or ◀ Loci in the top left corner. To skip that step, let iOS connect the VPN whenever you open
Loci: [[Clash Mi]] has the three steps.

With this profile, Clash Mi routes a local address back into the iPhone so Loci can reach the
phone's developer services. Everything else goes straight out, with no proxy server in between.

### 5.3 Test and turn it on

1. In Loci, open the gear ▸ Whole iPhone setup.
2. Check that every step is marked done, then tap Test Connection.
3. When the test passes, you're done. Every simulation now applies to the whole iPhone, and the
   *Set up Whole iPhone* link on the main screen goes away.

## 6. Using Loci

1. Find a place: search for it, tap the map, paste coordinates into the search bar, or tap the
   # icon and type them.
2. Tap Start. The line under the place shows Connecting, then Active, and the Dynamic Island and
   Lock Screen show the place and a timer.
3. Open Apple Maps to check. Your blue dot should be at the simulated place.
4. To jump somewhere else without stopping, pick the new place and tap Move here.
   While you're parked, the spot drifts a few metres like real GPS (turn it off under the gear ▸
   Natural wobble). Tap the timer next to Start/Stop to stop automatically after 30 minutes to
   4 hours.
   To walk around from where you are, tap the controller button on the right and use the joystick.
   Tap the speed label under it to switch between Walk, Run, Bike and Drive.
   To save battery while parked, turn on the gear ▸ Battery saver. Loci then re-sends a still
   location every 8 seconds instead of every second and stops tracking your real GPS closely.
   Moving routes and the joystick aren't affected.
   Tapping the empty search bar lists your recent places.
5. For a route, tap the route icon, import a GPX file or pick a sample, choose a speed and tap
   Start.
6. Tap Stop to end. Your real location comes back within a few seconds, and Loci opens
   Clash Mi to disconnect it. You can turn that off in Whole iPhone setup if you'd rather keep the
   VPN on.

### On mobile data (no Wi-Fi)

iOS won't let Loci open its connection to the phone's developer service when mobile data is the
only network, but a connection that's already open keeps working on mobile data. So when you start
on data only, Loci asks you to turn off Mobile Data for a moment:

1. Swipe down to Control Center and turn Mobile Data off. Leave Clash Mi connected.
2. Within a few seconds Loci says *Connected. Turn Mobile Data back on*.
3. Turn Mobile Data back on. The simulation keeps running.

If the connection drops later while you're on data only, Loci asks again. On Wi-Fi you can ignore
all of this.

### Tips

Keep Loci running in the background while you simulate the whole iPhone; don't swipe it away. If
Clash Mi drops, Loci reconnects it the next time you open Loci.

Whole-iPhone mode changes the location for every app, Apple Maps and Google Maps included. You
can't keep your real location in some apps only, so tap Stop when you need real navigation.

To save a place, tap ☆ on the location card. Saved places are under Saved.

## 7. Every 7 days: renew the app

With a free Apple ID, apps you install yourself stop opening after 7 days. Loci shows the exact
time under the gear ▸ App signature, and it sends you a notification
a day before and again 2 hours before.

To renew from Windows, run Sideloadly again with the newest `loci-x.x.x.ipa` and the same Bundle ID
setting as last time. If you first installed from a Mac, open Advanced Options in Sideloadly and
set the Bundle ID to the one you used there (for example `com.yourname.loci`). If the Bundle ID
changes, you'll end up with a second copy of Loci that has no pairing file and no saved places.
Sideloadly can also renew automatically over Wi-Fi while your PC is on.

To renew from a Mac, plug in the iPhone, open `Loci.xcodeproj` and press Run.

SideStore can also renew Loci on the phone itself, using the source
`https://raw.githubusercontent.com/aryasingh2385-bit/loci/main/sidestore.json`. Its setup is
harder; [docs/SIDESTORE.md](docs/SIDESTORE.md) has the steps.

Renewing keeps your saved places and pairing file. A paid Apple Developer account ($99 a year)
makes installs last a year.

## 8. After the iPhone restarts

A restart clears the simulated location. Open Loci and start a simulation again; Loci opens
Clash Mi to connect.

If Test Connection says Apple's location service isn't available, the phone's Developer Disk Image
needs mounting again after the restart. On a Mac, plug the iPhone in with Xcode open for a moment.
On Windows, plug the iPhone in, open Loci Desktop and click Set up under Set up location access.
If the phone refuses the image (this can happen on iOS betas), plug it into a Mac with Xcode open
once instead.

## 9. Getting a new version

On a Mac, close Xcode and run this in Terminal:

```bash
cd ~/loci
git pull
./scripts/fetch-idevice.sh
open Loci.xcodeproj
```

Plug in the iPhone and press Run. Your settings in `Config/Local.xcconfig` are kept.

> If your copy is older than the Live Activity update, you probably set Team and Bundle ID in
> Xcode, and `git pull` will refuse to overwrite them. Run these instead; `setup-signing.sh` reads
> your old values back:
> ```bash
> cd ~/loci
> git stash
> git pull
> ./scripts/setup-signing.sh
> ./scripts/fetch-idevice.sh
> open Loci.xcodeproj
> ```

On Windows, download the newest `loci-x.x.x.ipa` from Releases and install it with Sideloadly.

Don't change Team or Bundle Identifier in Xcode's Signing & Capabilities from now on. Run
`./scripts/setup-signing.sh` instead.

## 10. Troubleshooting

| Problem | Fix |
|---|---|
| Xcode: *Signing for "Loci" requires a development team* | Add your Apple ID in Xcode ▸ Settings ▸ Accounts, then run `./scripts/setup-signing.sh`. |
| Xcode: *bundle identifier is not available* | Someone else has that ID. Run `./scripts/setup-signing.sh` and pick a more unusual bundle ID. |
| Xcode: *iOS xx is not installed*, or the phone shows as unsupported | Your Xcode is older than your iOS. Install the matching Xcode. |
| Phone says *Untrusted Developer* | Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust. |
| Loci won't open after a week | The 7-day signature ran out. See section 7. |
| Developer Mode isn't in Settings | Plug the phone into the Mac with Xcode open, or install once with Sideloadly. The switch shows up after that. |
| Whole iPhone is greyed out | Import the pairing file (5.1). The build also needs the engine, so run `./scripts/fetch-idevice.sh` before building. |
| Test Connection: tunnel not reachable | Open Clash Mi, check that the loopback profile is the selected one, and connect. |
| Test Connection: pairing rejected | Make a new Remote pairing file with idevice_pair and import it. Resetting the phone or turning off Developer Mode makes the old one useless. |
| Test Connection: location service not available | Mount the Developer Disk Image again (section 8). |
| Loci Desktop: *The iPhone refused the developer image* | Unlock the phone, stay on the Home Screen and click Set up again. If it still fails, open Xcode on a Mac with the phone plugged in once. |
| No Dynamic Island or Lock Screen card | Turn on Settings ▸ Loci ▸ Live Activities. iOS ends a Live Activity after about 8 hours; opening Loci brings it back. |
| On mobile data, Loci says *Turn off Mobile Data for a moment* | That's expected. iOS won't open the connection on data only. Turn Mobile Data off in Control Center, wait for *Connected*, then turn it back on (section 6). |
| An app ignores the fake location | Some apps detect simulated locations. See section 12. |

## 11. Removing Xcode from a borrowed Mac

Once Loci is on your iPhone, you don't need the Mac day to day. To clean up:

1. In Xcode, open Settings ▸ Accounts, select your Apple ID and press −.
2. Quit Xcode, then drag Xcode and idevice_pair from Applications to the Trash.
3. In Finder press ⇧⌘G, go to `~/Library/Developer` and delete that folder. It holds simulators
   and build files, often 20 GB or more.
4. Delete the `~/loci` folder and any saved pairing file, then empty the Trash.

After that, renew from Windows (section 4) or reinstall Xcode.

## 12. Limits

Whole-iPhone mode isn't an official iOS feature. It depends on Developer Mode and Apple's
developer services, so an iOS update can break it until Loci is updated.

Apps can tell. iOS marks every simulated location as simulated by software, and apps that check
for it (many games, some banking and delivery apps) can refuse it. Loci doesn't hide this.

Loci has to keep running in the background, with Clash Mi connected, for the whole-iPhone
location to keep updating. Restarting the phone clears it.

A free Apple ID allows 7-day installs, at most 3 sideloaded apps at a time, and 10 new app IDs a
week. Loci uses 2 app IDs, one for the app and one for its Live Activity.

Apple wouldn't allow whole-iPhone mode in the App Store, so Loci can't go there.

Use Loci on your own device, and follow the rules of the apps and services you use it with.

More detail is in [docs/CAPABILITIES.md](docs/CAPABILITIES.md), signing is explained in
[docs/SIGNING.md](docs/SIGNING.md), and GPX testing is in [docs/GPX.md](docs/GPX.md).

## 13. For developers

Loci uses SwiftUI, MapKit, CoreLocation and ActivityKit/WidgetKit, targets iOS 17+ in Swift 5 mode,
and has no package dependencies. Whole-iPhone mode links the MIT-licensed
[idevice](https://github.com/jkcoxson/idevice) Rust library (v0.1.68) as a static library.

[.github/workflows/build.yml](.github/workflows/build.yml) runs on a macOS runner for every push
that changes code. It builds idevice for iPhone and the Simulator, runs the unit tests in the iOS
Simulator and builds an unsigned `loci-<version>.ipa`. On `main` it publishes the IPA and
`idevice-vendor.zip` as release `v<version>`. The version number is in `Config/Version.xcconfig`.
When GitHub's Apple-silicon Mac runners are busy, run the workflow by hand (Actions ▸ Build Loci ▸
Run workflow) with runner `macos-15-intel`; that skips the Simulator tests but still publishes.

Loci Desktop lives in `desktop/` (Tauri 2, Rust and plain HTML).
[.github/workflows/desktop.yml](.github/workflows/desktop.yml) builds the Windows installer and
publishes it as release `desktop-v<version>`.

To build idevice yourself you need Rust: `./scripts/build-idevice.sh`. To regenerate the Xcode
project, `gem install xcodeproj` and run `ruby scripts/generate-project.rb .`.
`./scripts/simulate.sh` wraps `xcrun simctl location` for the iOS Simulator.

### Project layout

| Folder | What's in it |
|---|---|
| `Loci/Core` | Pure Swift: coordinate parsing, GPX, route timing, update policy, profile expiry (unit tested) |
| `Loci/App`, `Loci/Views`, `Loci/Services`, `Loci/Models`, `Loci/Support` | The SwiftUI app |
| `Loci/Device` | Whole-iPhone engine: pairing store, tunnel check, idevice bridge, controller |
| `Loci/Shared` | Live Activity data, compiled into the app and the widget |
| `LociWidgets` | The Live Activity UI (Dynamic Island and Lock Screen) |
| `LociTests` | Unit tests |
| `Config` | `Signing.xcconfig` defaults, the version, and your own `Local.xcconfig` (git-ignored) |
| `Vendor/idevice` | Where the idevice library goes (downloaded, not committed) |
| `scripts` | Fetch or build idevice, signing setup, project generator, simctl helper |
| `desktop` | Loci Desktop for Windows |
| `docs` | Setup guides, signing, GPX, capabilities, and the linked notes in `docs/notes` |

## Related notes

If you open this folder in Obsidian, start at [[Loci]]. Also: [[CHANGELOG]] · [[ARCHITECTURE]] ·
[[Whole iPhone mode]] · [[Loci only mode]] · [[Live Activity]] · [[Mobile data]] · [[Clash Mi]] ·
[[Pairing file]] · [[Updating Loci]] · [[SETUP-MAC]] · [[SETUP-WINDOWS]] · [[SIGNING]] · [[GPX]] · [[CAPABILITIES]]
