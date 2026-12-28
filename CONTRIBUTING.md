# Contributing

Thank you for helping. Small, tested changes are the most useful.

**Starter tasks**

- Test a VPN app with Pi-hole and update its row in [docs/vpn.md](docs/vpn.md) with the systems and date.
- Follow the [Tailscale](docs/tailscale.md) or [NordVPN Meshnet](docs/nordvpn-meshnet.md) guide on a phone on mobile data, and report what was unclear.
- Add the menu path for your router model to [docs/router.md](docs/router.md).

**Rules**

- To add a VPN provider, copy one existing guide and add one row to `docs/vpn.md`. The Docker stack never changes for a provider.
- Write "tested" only for what you tried on a real device. Otherwise write "untested".
- Scripts are Bash, act only on this project's containers, and say in one line how to fix a failure.
- Never include passwords, tokens, public IP addresses or device names, also not in screenshots.

**Before you open a pull request**

```bash
shellcheck scripts/*.sh
./scripts/test.sh
```

Add a line to `CHANGELOG.md` if users will notice the change. For larger ideas, open an issue first.
