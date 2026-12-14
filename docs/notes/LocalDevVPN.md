# LocalDevVPN

LocalDevVPN is a free App Store app that routes a local address (10.7.0.1) back into the iPhone, so
Loki can reach the phone's own developer service. It doesn't send your traffic anywhere.

Loki drives it for you. If you start [[Whole iPhone mode]] while the VPN is off, Loki opens
LocalDevVPN, which connects and switches straight back (`localdevvpn://enable?scheme=loki`). When
you tap Stop, Loki restores your real location first and then has LocalDevVPN disconnect and switch
back (`localdevvpn://disable?scheme=loki`). You can turn the disconnect off in Whole-iPhone Setup.

## Related
- [[Mobile data]]: what changes without Wi-Fi
- [[Pairing file]]
- Up: [[Loki]]
