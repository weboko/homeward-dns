# Use Pi-hole with a VPN

A VPN app usually brings its own DNS, so it skips Pi-hole unless you tell it otherwise. Away from home, your device also needs a private path back to the Pi. The right setup depends on what you already have.

| You have | Use | At home | Away from home |
| --- | --- | --- | --- |
| No VPN app | [Tailscale](tailscale.md) | Ads blocked | Ads blocked |
| A VPN with its own device network, such as NordVPN Meshnet | [That feature](nordvpn-meshnet.md), plus custom DNS in the app | Ads blocked, VPN on | Ads blocked, VPN on |
| A VPN app that accepts a local DNS server, such as Mullvad | [The Pi's home IP](#use-the-pis-home-ip-in-your-vpn-app) as custom DNS in the app | Ads blocked, VPN on | Needs [Tailscale](tailscale.md) instead |
| Any other VPN app | [Tailscale](tailscale.md) | Ads blocked with the VPN off | Ads blocked with the VPN off |
| Tailscale with its paid Mullvad add-on (beta) | [Tailscale](tailscale.md), with the Pi as DNS, including step 4 | Ads blocked, VPN on | Ads blocked, VPN on |

## The main limit

iPhone and Android allow only one active VPN app at a time. Tailscale counts as one, so a phone cannot run it beside another VPN app. On computers both can sometimes run together, but [conflicts are common](https://tailscale.com/docs/reference/faq/other-vpns).

## The privacy trade-off

With a VPN on and the Pi as DNS, your web traffic leaves through the VPN but your DNS lookups leave from your home connection. Your home internet provider can see those lookups, and DNS leak tests will show your home IP address. If you use a VPN mainly to hide your activity, consider this before you switch.

## Use the Pi's home IP in your VPN app

This works only while you are at home.

1. In the VPN app, allow access to the local network. Apps call this "local network sharing" or "allow LAN connections".
2. Turn off the app's own ad or threat blocking. It often replaces custom DNS.
3. Enter `<pi-ip>` as the custom DNS server and reconnect.
4. Open a website, then check that the lookup appears in Pi-hole's query log at `http://<pi-ip>:8080/admin`.

Before you leave home, turn custom DNS off again. Otherwise the device cannot look up any website.

## VPN apps

"Accepts a local DNS server" means that you can enter the Pi's address in the app and lookups reach Pi-hole. The vendor's documentation is not proof, so a row stays **untested** until someone has tried it on a real device.

| App | Accepts a local DNS server | Systems | Tested |
| --- | --- | --- | --- |
| Tailscale | Yes, through its admin console ([guide](tailscale.md)) | All | Untested |
| NordVPN with Meshnet | Yes, the Pi's Meshnet IP ([guide](nordvpn-meshnet.md)) | Windows, macOS (direct download only), Linux, Android, iOS, Android TV | Untested |
| Mullvad | [Has custom DNS and local network access](https://github.com/mullvad/mullvadvpn-app#features) | Windows, macOS, Linux, Android, iOS | Untested |
| IVPN | [Has custom DNS](https://www.ivpn.net/knowledgebase/general/custom-dns/); local addresses not mentioned | Windows, macOS, Linux, Android, iOS | Untested |
| Proton VPN | [Has custom DNS](https://protonvpn.com/support/custom-dns) on paid plans, but Proton says Pi-hole [is not compatible](https://protonvpn.com/blog/pi-hole) | Windows, macOS, Linux, Android, iOS, Android TV | Untested |
| Surfshark | Unknown | Unknown | Untested |

## Add your VPN app

Tested an app? Change its row, or add one, with the systems you used and the date. For an app that needs its own steps, copy an existing guide, such as [nordvpn-meshnet.md](nordvpn-meshnet.md), and link it from the row. The Docker stack never changes for a provider. See [CONTRIBUTING.md](../CONTRIBUTING.md).
