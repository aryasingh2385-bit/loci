# LocalDevVPN

LocalDevVPN is a free App Store app that routes a local address (10.7.0.1) back into the iPhone, so
Loci can reach the phone's own developer service. It doesn't send your traffic anywhere.

Loci drives it for you. If you start [[Whole iPhone mode]] while the VPN is off, Loci opens
LocalDevVPN, which connects and switches straight back (`localdevvpn://enable?scheme=loci`). When
you tap Stop, Loci restores your real location first and then has LocalDevVPN disconnect and switch
back (`localdevvpn://disable?scheme=loci`). You can turn the disconnect off in Whole-iPhone Setup.

## Related
- [[Mobile data]]: what changes without Wi-Fi
- [[Pairing file]]
- Up: [[Loci]]
