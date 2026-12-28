# Troubleshooting Pi-hole with Unbound, Docker and a VPN

**Internet stopped working at home?** Set the router's DNS back to automatic and reconnect your devices. If only devices with a VPN app are affected, turn off its custom DNS, or turn off Tailscale. Then find the cause without time pressure.

Start on the Pi, in the `homeward-dns` folder. The test names the part that fails.

```bash
docker compose ps
./scripts/test.sh
docker compose logs --tail 50
```

## Pi-hole stops working when my VPN is on

Your VPN app sends lookups to its own DNS servers and skips Pi-hole. Set the Pi as custom DNS in the app if it allows that, or use a setup that fits your app: see [Use Pi-hole with a VPN](vpn.md). Also turn off the app's own ad or threat blocking, which often replaces custom DNS.

## Use Tailscale and another VPN on the same phone

You cannot run both at once. iPhone and Android allow only one active VPN app. These setups give you ad blocking and a VPN together on a phone:

- [NordVPN with Meshnet](nordvpn-meshnet.md)
- Tailscale with its paid Mullvad add-on (beta), set up as in the [Tailscale guide](tailscale.md)
- At home only: [the Pi's home IP in your VPN app](vpn.md#use-the-pis-home-ip-in-your-vpn-app)

## Tailscale exit node skips Pi-hole

By default, a device that uses an exit node also uses that node for DNS. In the Tailscale admin console, open **DNS**, select the menu next to the Pi's nameserver, and turn on **Use with exit node**.

## DNS leak test shows my home IP address

This is expected. Unbound looks up names from your home connection, even when your web traffic goes through a VPN. The websites you visit still see the VPN's address, but your home internet provider can see the lookups. If that matters more to you than ad blocking, use the VPN's own DNS. See [the privacy trade-off](vpn.md#the-privacy-trade-off).

## Cannot reach Docker containers over NordVPN Meshnet

Meshnet treats Docker's network as part of your home network and blocks it by default. On the Pi, allow each device you own:

```bash
nordvpn meshnet peer list
nordvpn meshnet peer local allow <device>.nord
```

This also opens your home network to that device.

## Port 53 is already in use on Raspberry Pi

Another DNS server is running. Find it:

```bash
sudo ss -lntup 'sport = :53'
```

- **`pihole-FTL`:** Pi-hole is also installed outside Docker. Uninstall that copy with `pihole uninstall`, or stop it.
- **`dnsmasq`, `named` or `unbound`:** if you do not need it, stop it with `sudo systemctl disable --now <name>`.
- **`systemd-resolve`:** common on Ubuntu. Turn off only the part that uses port 53:

  ```bash
  sudo mkdir -p /etc/systemd/resolved.conf.d
  printf '[Resolve]\nDNSStubListener=no\n' | sudo tee /etc/systemd/resolved.conf.d/no-stub.conf
  sudo ln -sf /run/systemd/resolve/resolv.conf /etc/resolv.conf
  sudo systemctl restart systemd-resolved
  ```

Then run `./scripts/check.sh` again.

## Ads still show after setting up Pi-hole

First look for the device in Pi-hole's query log.

**The device is not in the log**, so it skips Pi-hole:

- Reconnect it to the Wi-Fi, so that it picks up the new DNS server.
- Remove any second DNS server from the router, and turn off its IPv6 DNS. See [router.md](router.md).
- Turn off "secure DNS" in the browser and "Private DNS" on Android.
- Turn off iCloud Private Relay on Apple devices.
- Check whether [a VPN app is on](#pi-hole-stops-working-when-my-vpn-is-on).

**The device is in the log**, but some ads remain: DNS blocking cannot remove ads that come from the same domain as the content, such as those on YouTube. Use a browser ad blocker as well. For other ads, add blocklists in the admin page.

## Unbound returns SERVFAIL

`SERVFAIL` for one website usually means that its DNSSEC signature is broken, and Unbound is right to refuse it. If every website fails, run:

```bash
./scripts/check.sh
timedatectl
```

- **The clock is wrong:** DNSSEC needs the right time. Run `sudo timedatectl set-ntp true`.
- **`check.sh` says that DNS is intercepted or gets no answer:** Unbound cannot do its own lookups on this connection. Send them to a public DNS service over encrypted DNS instead:

  1. Open `unbound/unbound.conf` and remove the `#` from the five lines that start with `#forward-zone:`.
  2. Run `docker compose up -d --build`, then `./scripts/test.sh`.

  Your provider then no longer sees the lookups, but the DNS service, here Quad9, does. `check.sh` keeps reporting the interception, which you can now ignore.
