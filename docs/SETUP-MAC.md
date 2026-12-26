# Install Loci from a Mac (recommended)

This is the simplest way in. Xcode signs and installs the app, and it gets the phone's developer
services ready every time the iPhone is plugged in.

You need a Mac on macOS 26.6 or later with about 40 GB free, a USB cable, and a free Apple ID.

## 1. Install Xcode

Your Xcode has to support your iPhone's iOS version: iOS 27.3 needs Xcode 27.3. Get it from
[developer.apple.com/download/applications](https://developer.apple.com/download/applications/)
(sign in with any Apple ID), or from the Mac App Store once it has 27.3. Open it once and let it
install its components, including the iOS platform.

## 2. Get the project

In Terminal:

```bash
git clone https://github.com/aryasingh2385-bit/loci.git
cd loci
./scripts/fetch-idevice.sh      # downloads the prebuilt whole-iPhone library from the latest release
open Loci.xcodeproj
```

No git? On the GitHub page, click Code ▸ Download ZIP, unzip it into your home folder and rename the
folder to `loci`.

Without `fetch-idevice.sh`, Loci still builds, but whole-iPhone mode will say it isn't included in
the build.

## 3. Sign with your Apple ID

1. Add your Apple ID under *Xcode ▸ Settings ▸ Accounts ▸ +*.
2. In Terminal, in the `loci` folder, run `./scripts/setup-signing.sh`. It finds your Personal Team
   ID, asks for a bundle ID (something unique such as `com.yourname.loci`), and saves both in
   `Config/Local.xcconfig`. Git ignores that file, so updates never clash with it.

Don't change Team or Bundle Identifier in Xcode's *Signing & Capabilities* screen. That edits the
shared project file and blocks `git pull`. If Xcode shows a signing error, run the script again.

## 4. Prepare the iPhone

1. Plug it into the Mac, unlock it and tap Trust.
2. Turn on Settings ▸ Privacy & Security ▸ Developer Mode. The switch appears once the phone has
   been connected to Xcode. The phone restarts; confirm *Turn On* afterwards.

## 5. Run

Choose your iPhone in Xcode's toolbar and press Run (⌘R). The first launch is blocked until you
trust the developer in Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust. Then
press Run again.

## 6. Turn on whole-iPhone mode

1. Make the pairing file. With the phone plugged in, open idevice_pair for macOS
   ([download](https://github.com/jkcoxson/idevice_pair/releases)), choose RPPairing and save the
   file. AirDrop it to the iPhone and choose Loci, or save it to Files and use *Import File* in
   Loci.
2. Set up [[Clash Mi]] on the iPhone. Loci's setup screen has buttons to get it, add its profile and
   connect. Choose No Overwrite if it asks, and keep the mode on Rule.
3. In Loci, go to the gear ▸ Whole iPhone setup ▸ Test Connection.
4. Pick a place and tap Start. Clash Mi opens and connects; tap the banner to go back. Open Apple Maps to check that your location moved.

After the iPhone restarts, plug it into the Mac with Xcode open once. Xcode mounts the Developer
Disk Image again, which Apple's location service needs.

## Getting a new version

Close Xcode, then in Terminal:

```bash
cd ~/loci
git pull
./scripts/fetch-idevice.sh
open Loci.xcodeproj
```

Plug in the iPhone and press Run. Saved places and the pairing file are kept.

## Every 7 days

Apps signed with a free Apple ID expire after 7 days. Plug in and press Run again; your saved
places and pairing file stay. Loci shows the expiry date under *the gear ▸ App signature* and
sends a notification a day before and 2 hours before.

## Removing Xcode from a borrowed Mac

Once Loci is on your iPhone, you only need a computer to renew it. To clean up:

1. In Xcode ▸ Settings ▸ Accounts, select your Apple ID and press −.
2. Quit Xcode, then drag Xcode and idevice_pair to the Trash.
3. In Finder press ⇧⌘G, go to `~/Library/Developer` and delete that folder. It holds simulators and
   build files, often 20 GB or more.
4. Delete the `~/loci` folder and any saved pairing file, then empty the Trash.

After that, renew from Windows ([[SETUP-WINDOWS]]) with the same bundle ID, or reinstall Xcode.

## Related
- [[SIGNING]] · [[Pairing file]] · [[Clash Mi]] · [[Updating Loci]]
- Other way: [[SETUP-WINDOWS]]
- Up: [[Loci]]
