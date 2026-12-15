# Trust LocalSend devices by their certificate's fingerprint

LocalSend devices serve HTTPS with a certificate they make for themselves, so no authority vouches for it. FNotch accepts such a certificate only when its SHA-256 hash equals the fingerprint the device announced on the network; any other certificate cancels the send ("could not be verified"). This is what the LocalSend protocol intends, and it stops another machine on the network from answering for a device the user picked.

FNotch only sends. It never listens for files, so it needs no certificate of its own and opens no port. Devices are found by joining LocalSend's multicast group with a plain UDP socket (`SO_REUSEADDR` and `SO_REUSEPORT`), because Network.framework fails when the LocalSend app is already running on the same Mac. The announcement names a port nobody listens on, so devices answer on the multicast group instead of calling back.

The Local Network permission is asked for the first time the LocalSend section opens (`NSLocalNetworkUsageDescription`). `NSAllowsLocalNetworking` lets the app talk to devices by IP address.

## Considered Options

- Accept any certificate: simpler, but any machine on the network could receive the user's files.
- Receive files too: needs a server, a certificate and an open port; a much larger grant than sending needs.
- Scan the local network's addresses instead of multicast: works where multicast is blocked, but sends hundreds of requests on every search. Not done yet.
