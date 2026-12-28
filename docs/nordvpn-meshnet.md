# Use Pi-hole away from home with NordVPN Meshnet

Meshnet, a feature of the NordVPN app, connects your devices to the Pi through a private network. Your phone keeps NordVPN on and still uses Pi-hole to block ads, at home and away. Finish the [README setup](../README.md#full-setup) first.

> **Untested:** this guide follows NordVPN's documentation. Nobody has confirmed it on a real phone yet.

Install NordVPN on the Pi itself, not in a container. Do not combine it with [Tailscale](tailscale.md) on the same Pi: they use the same private address range and can conflict.

1. Install the app, allow your user to control it, then reboot. The reboot also restarts any other containers.

   ```bash
   sh <(curl -sSf https://downloads.nordcdn.com/apps/linux/install.sh)
   sudo usermod -aG nordvpn $USER
   sudo reboot
   ```

2. Create an access token in [Nord Account](https://my.nordaccount.com/), under NordVPN's advanced settings. Log in with it. This form keeps the token out of the shell history.

   ```bash
   read -rsp "Token: " T; echo; nordvpn login --token "$T"; unset T
   ```

3. Turn on Meshnet, then allow each of your own devices. The device must be logged in to the same Nord Account with Meshnet turned on. The list also shows the Pi's own Meshnet IP, under **This device**.

   ```bash
   nordvpn set meshnet on
   nordvpn meshnet peer list
   nordvpn meshnet peer local allow <device>.nord
   ```

4. On each device, turn off **Threat Protection** in the NordVPN app, because it replaces custom DNS. Then enter the Pi's Meshnet IP as custom DNS. On a Mac, custom DNS exists only in the version downloaded from NordVPN's website.
5. Connect the device to a VPN server. The app uses custom DNS only while it is connected, so on mobile data this step is required.

**Only allow devices you own.** The `local allow` step is needed because Meshnet blocks access to Docker containers by default. It also opens your home network to that device.

**Do not run `nordvpn connect` on the Pi.** Meshnet does not need it, and it would send the Pi's internet traffic, including Unbound and any other containers, through the VPN.

## Check that it works

Turn off Wi-Fi on the phone, connect NordVPN to a server, and open a few websites. New lookups should appear in Pi-hole's query log.

## Good to know

- If the Pi is off, devices with this custom DNS cannot look up websites. Turn custom DNS off in the app until the Pi is back.
- Your lookups leave from your home connection. See [the privacy trade-off](vpn.md#the-privacy-trade-off).

## Undo

Turn off custom DNS in the app on each device. Then, on the Pi, run `nordvpn set meshnet off`.

## Sources

- [Meshnet: Pi-hole setup](https://meshnet.nordvpn.com/how-to/security/pi-hole)
- [Meshnet: Docker containers on Linux](https://meshnet.nordvpn.com/troubleshooting/linux)
- [NordVPN: install on Linux](https://support.nordvpn.com/hc/en-us/articles/20196094470929)
- [NordVPN: log in with a token](https://support.nordvpn.com/hc/en-us/articles/20226600447633-How-to-log-in-to-NordVPN-on-Linux-devices-without-a-GUI)
