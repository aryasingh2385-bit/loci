# Updating Loci

Releases are named `loci-<version>.ipa` (1.0.1, 1.0.2 and so on) on
[GitHub Releases](https://github.com/aryasingh2385-bit/loci/releases/latest). Installing a new one
also renews the 7-day signature ([[Expiry reminders]]).

With SideStore: SideStore ▸ My Apps ▸ Update. It also renews Loci on the phone. Setup
is in [[SIDESTORE]].

On Windows with Sideloadly:
1. Download the newest `loci-x.x.x.ipa`.
2. In Advanced Options, untick *Use automatic bundle ID* and enter the bundle ID you used before.
3. Click Start. Saved places and the [[Pairing file]] stay.

On a Mac with Xcode, run `git pull` and `./scripts/fetch-idevice.sh`, open `Loci.xcodeproj` and press Run. [[SETUP-MAC]] has the details.

Coming from 1.0.5 or older? Set up [[Clash Mi]] once after updating. Loci no longer uses LocalDevVPN,
so you can delete it unless you use SideStore.

Coming from 1.0.6? If Test Connection times out, delete the profile in Clash Mi and tap Add Profile
again. Loci 1.0.7 adds it with No Overwrite.

## Related
- [[CHANGELOG]] · [[SIGNING]] · [[SETUP-WINDOWS]]
- Up: [[Loci]]
