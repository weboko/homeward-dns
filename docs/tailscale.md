# Use Pi-hole away from home with Tailscale

Tailscale connects your phone or laptop to the Pi through a private network, so Pi-hole blocks ads wherever you are, with no port opened to the internet. Finish the [README setup](../README.md#full-setup) first.

> **Untested:** this guide follows Tailscale's documentation. Nobody has confirmed it on a real phone yet.

Install Tailscale on the Pi itself, not in a container. Do not combine it with [NordVPN Meshnet](nordvpn-meshnet.md) on the same Pi: they use the same private address range and can conflict.

1. Install Tailscale on the Pi and log in with the link it prints. The flag stops the Pi from using itself as DNS. The last command prints the Pi's Tailscale IP, which starts with `100.`.

   ```bash
   curl -fsSL https://tailscale.com/install.sh | sh
   sudo tailscale up --accept-dns=false
   tailscale ip -4
   ```

2. Install Tailscale on one phone or laptop with the same account. Check that it can open `http://<pi-tailscale-ip>:8080/admin`.
3. In the [Tailscale admin console](https://login.tailscale.com/admin/dns), open **DNS**, add the Pi's Tailscale IP as a custom nameserver, and turn on **Override DNS servers**.
4. If you use an exit node, including a Mullvad one, also turn on **Use with exit node** for that nameserver. Without it, lookups go to the exit node and skip Pi-hole.
5. Optional: [disable key expiry](https://tailscale.com/kb/1028/key-expiry) for the Pi, so that it does not drop off the network later. This is less safe if the Pi is ever stolen.

**Step 3 affects every device on your Tailscale account.** If the Pi is off, those devices lose DNS until you turn Tailscale off or remove the override.

## Check that it works

Turn off Wi-Fi on the phone, keep Tailscale on, and open a few websites. The phone's `100.` address should appear in Pi-hole's query log.

## Good to know

- A phone runs only one VPN app at a time, so Tailscale replaces your other VPN app while it is on. See [the main limit](vpn.md#the-main-limit).
- Your lookups leave from your home connection. See [the privacy trade-off](vpn.md#the-privacy-trade-off).

## Undo

In the admin console, turn off **Override DNS servers** and remove the nameserver. Then, on the Pi, run `sudo tailscale down`.

## Sources

- [Tailscale: block ads with a Raspberry Pi](https://tailscale.com/kb/1114/pi-hole)
- [Tailscale: DNS and exit nodes](https://tailscale.com/docs/reference/dns-in-tailscale)
- [Tailscale: Mullvad exit nodes](https://tailscale.com/docs/features/exit-nodes/mullvad-exit-nodes)
