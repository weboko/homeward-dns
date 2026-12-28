# Set Pi-hole as the DNS server on your router

To block ads on every device at home, tell your router to hand out the Pi's IP address as the DNS server. Do this after one device has worked for a few minutes ([README, step 7](../README.md#7-try-one-device-first)).

1. Open your router's admin page. The address is often printed on the router, for example `http://192.168.1.1`.
2. Look for DNS under **LAN** or **DHCP**.
3. Note the current settings, so you can go back.
4. Use the first row that matches:

| What the router offers | What to do |
| --- | --- |
| DNS server under LAN or DHCP | Enter the Pi's IP as the only DNS server. This is the best option. |
| DNS server only under Internet or WAN | Enter the Pi's IP there. Blocking works, but Pi-hole shows all queries as coming from the router. |
| No DNS setting | Set the Pi's IP as DNS by hand on each device. Moving DHCP to Pi-hole is a separate, later change that this project does not cover. |

5. Reconnect your devices, or restart them, so that they pick up the new setting.

**Do not add a second DNS server** such as `8.8.8.8` as a backup. Devices use both, so ads come through at random.

**Turn off IPv6 DNS.** If the router also announces an IPv6 DNS server, turn that off, because devices can use it to skip Pi-hole.

**If you used the Internet or WAN row,** Pi-hole sees the whole home as one device and may slow it down, because by default it answers at most 1,000 queries a minute per device. If lookups fail when many devices are busy, raise the rate limit in the admin page under **Settings > DNS**, in expert mode.

## Check that it works

Open Pi-hole's query log at `http://<pi-ip>:8080/admin`. Lookups from your devices should appear while you browse.

## Go back

Set the router's DNS to automatic, or to the values you noted, and reconnect your devices.
