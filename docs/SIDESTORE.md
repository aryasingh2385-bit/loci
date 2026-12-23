# Updates with SideStore

SideStore is a free app store for apps you install yourself. With it, Loci updates with one tap
on the phone, and SideStore renews the 7-day free signing on the phone too, so you don't need a
computer every week.

SideStore needs a pairing file and its own VPN app, LocalDevVPN. Loci itself uses [[Clash Mi]].
iOS runs one VPN at a time, so turn Clash Mi off while SideStore is working.

## Set it up (once, about 10 minutes)

1. **On your computer**, download iloader from [iloader.app](https://iloader.app) or its
   [GitHub releases](https://github.com/nab138/iloader/releases). Windows also needs iTunes from
   apple.com, not the Microsoft Store.
2. Plug in the iPhone, unlock it, open iloader, sign in with your Apple ID and choose
   **Install SideStore**. iloader also puts a pairing file into SideStore for you.
3. **On the iPhone**, go to Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust.
4. Turn on LocalDevVPN, then open SideStore. Sign in with your Apple ID if it asks.
5. In SideStore, go to **Sources ▸ +** and paste:

   `https://raw.githubusercontent.com/aryasingh2385-bit/loci/main/sidestore.json`

6. Open **Browse ▸ Loci ▸ Get**. If SideStore asks about app extensions, keep them. That's the
   Lock Screen card.
7. Open the new Loci, go to the gear ▸ Whole iPhone setup and import your pairing file again. If
   Clash Mi isn't set up yet, do that here too.
8. Delete the older copy of Loci (the one from Xcode or Sideloadly), so only one is left.

## After that

- **New version:** SideStore ▸ My Apps shows **Update** next to Loci. Tap it.
- **Every 7 days:** SideStore refreshes Loci and itself in the background while LocalDevVPN is on.
  Open SideStore now and then, and tap **Refresh All** if an app is close to expiring.
- A free Apple ID allows 3 self-installed apps at once. SideStore and Loci count as two.

The source file is `sidestore.json` in this repo. The cloud build adds every new release to it.

## Related
- [[README]] · [[Updating Loci]] · [[Pairing file]] · [[Clash Mi]]
- Up: [[Loci]]
