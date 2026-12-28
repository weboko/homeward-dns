# homeward-dns

Block ads on every device, at home and away, with or without a VPN. Pi-hole and Unbound in Docker, with guides for Tailscale, NordVPN Meshnet and other VPN apps.

[![CI](https://github.com/weboko/homeward-dns/actions/workflows/ci.yml/badge.svg)](https://github.com/weboko/homeward-dns/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/weboko/homeward-dns)](https://github.com/weboko/homeward-dns/releases)
[![License: MIT](https://img.shields.io/github/license/weboko/homeward-dns)](LICENSE)

![Devices at home and away send every DNS question to Pi-hole, which blocks ad domains and passes the rest to Unbound](docs/images/dns-path.svg)

- **Ads blocked on every device**, including phones and TVs that cannot run an ad blocker.
- **No VPN server to run.** Keep the VPN you already pay for, or use Tailscale.
- **No port opened to the internet.** Devices away from home come in through a private network.

## Which setup fits me?

| You have | Use | At home | Away from home |
| --- | --- | --- | --- |
| No VPN app | [Tailscale](docs/tailscale.md) | Ads blocked | Ads blocked |
| A VPN with its own device network, such as NordVPN Meshnet | [That feature](docs/nordvpn-meshnet.md), plus custom DNS in the app | Ads blocked, VPN on | Ads blocked, VPN on |
| A VPN app that accepts a local DNS server, such as Mullvad | [The Pi's home IP](docs/vpn.md#use-the-pis-home-ip-in-your-vpn-app) as custom DNS in the app | Ads blocked, VPN on | Needs Tailscale instead |
| Any other VPN app | [Tailscale](docs/tailscale.md) | Ads blocked with the VPN off | Ads blocked with the VPN off |
| Tailscale with its paid Mullvad add-on (beta) | [Tailscale](docs/tailscale.md), with the Pi as DNS | Ads blocked, VPN on | Ads blocked, VPN on |

**The main limit:** iPhone and Android allow only one active VPN app at a time. Tailscale counts as one, so a phone cannot run it beside another VPN app. On computers both can sometimes run together, but conflicts are common.

**The privacy trade-off:** with a VPN on and the Pi as DNS, your web traffic leaves through the VPN but your DNS lookups leave from your home connection. Your home internet provider can see those lookups, and DNS leak tests will show your home IP address. If you use a VPN mainly to hide your activity, consider this before you switch.

The VPN guides follow each vendor's documentation, but nobody has tested them on real devices yet. [docs/vpn.md](docs/vpn.md) shows what has been tested.

## Quick start

For a 64-bit Raspberry Pi or any other 64-bit Debian-based machine that already has Docker, Git and `dig`:

```bash
git clone https://github.com/weboko/homeward-dns.git && cd homeward-dns
cp .env.example .env && nano .env      # set PIHOLE_PASSWORD
./scripts/check.sh
docker compose up -d --build
./scripts/test.sh
```

Then point your devices at the machine. The full steps follow.

## Full setup

These steps say "the Pi" for the machine that runs the stack, whatever it is.

### 1. Check the basics

You need a 64-bit system such as 64-bit Raspberry Pi OS, Docker with Compose, Git and `dig`. If Docker is missing, follow [Docker's install guide](https://docs.docker.com/engine/install/debian/), then [let your user run it](https://docs.docker.com/engine/install/linux-postinstall/).

```bash
docker compose version
sudo apt install -y git dnsutils
```

Expected: a Compose version number, and no errors from `apt`.

### 2. Give the Pi a fixed address

In your router, add a DHCP reservation for the Pi. Note its IP address; the steps below call it `<pi-ip>`.

```bash
hostname -I
```

Expected: the reserved address comes first, also after a reboot.

### 3. Give the Pi its own DNS

The Pi must not depend on the Pi-hole it hosts, or a stopped container would block its own repair. Find the name of the active connection, then use it in the next two commands. The last command briefly drops the Pi's network connection.

```bash
nmcli connection show
sudo nmcli connection modify "<name>" ipv4.dns "9.9.9.9 1.1.1.1" ipv4.ignore-auto-dns yes ipv6.ignore-auto-dns yes
sudo nmcli connection up "<name>"
```

Expected: `cat /etc/resolv.conf` lists `9.9.9.9` and `1.1.1.1`. If your system has no `nmcli`, set the same two servers in the network tool it uses.

### 4. Get the repo and set a password

```bash
cd ~
git clone https://github.com/weboko/homeward-dns.git && cd homeward-dns
cp .env.example .env
chmod 600 .env
nano .env
```

Set `PIHOLE_PASSWORD` to a strong password in single quotes, and `TZ` to your time zone. Git ignores `.env`, so the password stays on the Pi.

### 5. Check, start, test

```bash
./scripts/check.sh
docker compose up -d --build
./scripts/test.sh
```

Expected: `check.sh` ends with `Ready` and `test.sh` ends with `All checks passed.` The first start takes a few minutes. If a check fails, it prints how to fix it.

### 6. Open the admin page

Go to `http://<pi-ip>:8080/admin` and log in with your password. Settings that come from `compose.yaml` are read-only there. You manage blocklists and allowed domains on this page.

### 7. Try one device first

On one phone or computer, set the DNS server to `<pi-ip>` by hand and browse for a few minutes. This works with any router.

Expected: the device's lookups appear in Pi-hole's query log.

### 8. Switch the whole home

Follow [docs/router.md](docs/router.md), then reconnect your devices.

Expected: the query log shows lookups from your other devices.

### 9. Optional: use it with a VPN or away from home

Open [docs/vpn.md](docs/vpn.md) and pick the row that matches.

## Everyday commands

Run these in the `homeward-dns` folder.

| To | Run |
| --- | --- |
| See the status | `docker compose ps` |
| Read the logs | `docker compose logs --tail 50` |
| Test everything | `./scripts/test.sh` |
| Update | `git pull`, then `./scripts/update.sh` |
| Back up | `./scripts/backup.sh` |
| Stop | `docker compose down` |

**Update Pi-hole:** pick a version from the [Pi-hole releases](https://github.com/pi-hole/docker-pi-hole/releases), set it as `PIHOLE_TAG` in `.env`, then run `./scripts/update.sh`. Without that change, the script rebuilds only Unbound. Update every month or so, because releases often fix security problems.

**Restore a backup:** this moves the current data aside and unpacks the archive you name.

```bash
docker compose down
sudo mv data "backups/data-before-restore-$(date +%Y%m%d-%H%M%S)"
sudo tar --numeric-owner -xzf backups/<archive>.tar.gz
docker compose up -d
./scripts/test.sh
```

Backups hold your query history. `backup.sh` keeps the newest five in `backups/`, on the same disk, so copy one elsewhere now and then.

## Internet stopped working?

Set the router's DNS back to automatic and reconnect your devices. That takes Pi-hole out of the path, and you can repair it calmly with [docs/troubleshooting.md](docs/troubleshooting.md).

## Safety

- Never forward port 53 or the admin port from the internet to the Pi.
- Do not run this on a server with a public IP address, such as a rented VPS. Docker opens its ports past firewalls such as `ufw`, and strangers would find and abuse your DNS server.
- Use a strong admin password. Anyone on your home network can open the login page.

This is an independent project. It is not affiliated with or endorsed by Pi-hole, Raspberry Pi, Tailscale, NordVPN or any other VPN provider.

If homeward-dns helped you, please star the repo so that others can find it.
