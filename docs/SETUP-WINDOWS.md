# Install Loci from Windows (no Mac)

Windows can't compile iPhone apps, so GitHub builds Loci on a macOS server whenever the code
changes. You install that build from Windows.

You need Windows 10 or 11, a USB cable, a free Apple ID, and these programs:

- iTunes and iCloud from Apple's website, not the Microsoft Store versions. They supply the iPhone
  USB drivers.
- [Sideloadly](https://sideloadly.io) to sign and install the app.
- [idevice_pair for Windows](https://github.com/jkcoxson/idevice_pair/releases) to make the pairing
  file.

## 1. Download the app

Open the repository's Releases page and download the newest `loci-x.x.x.ipa` from the release
marked *Latest*. The file is unsigned; Sideloadly signs it with your Apple ID.

## 2. Install with Sideloadly

1. Plug in the iPhone, unlock it and tap Trust.
2. Open Sideloadly, drag the `.ipa` in, enter your Apple ID and click Start. Your password only
   goes to Apple.
3. On the phone, go to Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust.
4. Turn on Settings ▸ Privacy & Security ▸ Developer Mode and let the phone restart.

## 3. Whole-iPhone mode

1. Run idevice_pair, choose RPPairing, save the file and send it to the iPhone by email, iCloud
   Drive or OneDrive. Open it in Loci, or use *Import File* in Loci's setup screen.
2. Set up [[Clash Mi]] on the phone and connect it.
3. In Loci, go to the gear ▸ Whole iPhone setup ▸ Test Connection.

If the test says the location service isn't available, the Developer Disk Image isn't mounted. A
restart unmounts it. You can mount it from Windows with
[pymobiledevice3](https://github.com/doronz88/pymobiledevice3):

```powershell
python -m pip install pymobiledevice3
pymobiledevice3 mounter auto-mount
```

## Every 7 days

Installs with a free Apple ID expire after 7 days. Run Sideloadly again with the same IPA or a
newer one from Releases, using the same bundle ID as before. Installing over the old copy keeps
Loci's data.

## Changing the code from Windows

Edit with Claude Code, commit and push. The Build Loci workflow (under the repository's *Actions*
tab) compiles it, runs the tests and publishes a new `loci-<version>.ipa` release when the push is
on `main`.

## Related
- [[SIGNING]] · [[Pairing file]] · [[Clash Mi]] · [[Updating Loci]]
- Other way: [[SETUP-MAC]]
- Up: [[Loci]]
