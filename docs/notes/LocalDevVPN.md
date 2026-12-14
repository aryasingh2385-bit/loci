# LocalDevVPN

A free App Store app that routes a local address (10.7.0.1) back into the iPhone, so Loki can
reach the phone's own developer service. It doesn't send your traffic anywhere.

Loki drives it for you:
- **Start** in [[Whole iPhone mode]] with the VPN off: Loki opens LocalDevVPN, which connects and
  switches straight back (`localdevvpn://enable?scheme=loki`).
- **Stop**: after restoring your real location, Loki has it disconnect and switch back
  (`localdevvpn://disable?scheme=loki`). You can turn this off in Whole-iPhone Setup.

## Related
- [[Mobile data]]: what changes without Wi-Fi
- [[Pairing file]]
- Up: [[Loki]]
