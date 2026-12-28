#!/usr/bin/env bash
# Run before installing: checks that this machine can run the stack.
set -euo pipefail
trap 'echo "FAIL  check.sh stopped unexpectedly at line $LINENO. Fix the error above and run it again." >&2' ERR
cd "$(dirname "${BASH_SOURCE[0]}")/.."

readonly SUBNET=172.30.53.0/24

ok() { echo "ok    $1"; }
fail() { echo "FAIL  $1" >&2; exit 1; }

env_value() { # NAME: raw value from .env, quotes included
  sed -n "s/^[[:space:]]*$1=//p" .env | tail -n 1 | tr -d '\r'
}

ip_to_int() {
  local a b c d
  IFS=. read -r a b c d <<<"$1"
  echo $(((a << 24) + (b << 16) + (c << 8) + d))
}

overlaps() { # CIDR CIDR: true when the two IPv4 ranges share addresses
  local bits=$((${1#*/} < ${2#*/} ? ${1#*/} : ${2#*/}))
  local shift=$((32 - bits))
  (($(ip_to_int "${1%/*}") >> shift == $(ip_to_int "${2%/*}") >> shift))
}

port_holders() { # tcp|udp PORT: addresses in use, unless this project's Pi-hole holds the port
  local flag=-t
  [[ $1 == udp ]] && flag=-u
  if [[ -n $own_pihole ]] && docker port "$own_pihole" | grep -q "/$1 -> .*:$2\$"; then return; fi
  ss -H -l -n "$flag" "sport = :$2" | awk '{print $4}' | sort -u | paste -sd ' '
}

# --- System ---
case "$(uname -m)" in
  aarch64 | arm64 | x86_64) ;;
  *) fail "This machine is $(uname -m). Use a 64-bit ARM or x86 system." ;;
esac
[[ $(getconf LONG_BIT) == 64 ]] || fail "The operating system is 32-bit. Install the 64-bit version, for example 64-bit Raspberry Pi OS."
ok "64-bit system"

command -v dig >/dev/null || fail "dig is missing. Run: sudo apt install -y dnsutils"
command -v ss >/dev/null || fail "ss is missing. Run: sudo apt install -y iproute2"
command -v docker >/dev/null || fail "Docker is missing. Follow https://docs.docker.com/engine/install/"
docker compose version >/dev/null 2>&1 || fail "Docker Compose is missing. Run: sudo apt install -y docker-compose-plugin"
docker info >/dev/null 2>&1 || fail "Cannot talk to Docker. Start it, or let your user run it: sudo usermod -aG docker \$USER, then log in again."
ok "Docker with Compose"

# --- Settings ---
[[ -f .env ]] || fail "There is no .env file. Run: cp .env.example .env"
password=$(env_value PIHOLE_PASSWORD)
case "$password" in
  "" | "''" | '""') fail "PIHOLE_PASSWORD is empty. Set a strong password in .env" ;;
  \'*) ;;
  *[\$\#\\]*) fail "PIHOLE_PASSWORD contains \$, # or \\. Put it in 'single quotes' in .env" ;;
esac
[[ -n $(env_value PIHOLE_TAG) ]] || fail "PIHOLE_TAG is empty. Copy its value from .env.example"
web_port=$(env_value PIHOLE_WEB_PORT)
web_port=${web_port:-8080}
[[ $web_port =~ ^[1-9][0-9]{0,4}$ ]] || fail "PIHOLE_WEB_PORT is not a port number. Set it to 8080 in .env"
docker compose config --quiet || fail "Docker Compose cannot read the settings. Compare .env with .env.example"
ok ".env is filled in"

# --- Containers and ports ---
own_pihole=$(docker compose ps -q pihole)
for name in pihole unbound; do
  if [[ -n $(docker ps -aq --filter "name=^/$name\$") && -z $(docker compose ps -aq "$name") ]]; then
    fail "Another project has a container named $name. Remove or rename that container first."
  fi
done
for protocol in udp tcp; do
  holders=$(port_holders "$protocol" 53)
  [[ -z $holders ]] || fail "Port 53/$protocol is in use on $holders. See \"Port 53 is already in use\" in docs/troubleshooting.md"
done
holders=$(port_holders tcp "$web_port")
[[ -z $holders ]] || fail "Port $web_port is in use on $holders. Set another PIHOLE_WEB_PORT in .env"
ok "ports 53 and $web_port are available"

# --- Network range ---
own_network=$(docker network ls -q --filter label=com.docker.compose.project=homeward-dns)
for id in $(docker network ls -q); do
  [[ $id == "$own_network" ]] && continue
  for range in $(docker network inspect -f '{{range .IPAM.Config}}{{.Subnet}} {{end}}' "$id"); do
    [[ $range == *:* ]] && continue
    if overlaps "$range" "$SUBNET"; then
      fail "Docker network $(docker network inspect -f '{{.Name}}' "$id") uses $range, which overlaps $SUBNET. Remove it if unused: docker network rm <name>"
    fi
  done
done
while read -r range rest; do
  [[ $range =~ ^[0-9.]+(/[0-9]+)?$ ]] || continue
  [[ -n $own_network && $rest == *"dev br-$own_network"* ]] && continue
  [[ $range == */* ]] || range=$range/32
  # Very wide routes come from VPNs that carry all traffic, not from a network here.
  ((${range#*/} < 8)) && continue
  if overlaps "$range" "$SUBNET"; then
    fail "This machine already has a route to $range, which overlaps $SUBNET. Disconnect that network first."
  fi
done < <(ip -4 route show)
ok "network $SUBNET is free"

# --- DNS interception ---
for protocol in udp tcp; do
  option=+notcp
  [[ $protocol == tcp ]] && option=+tcp
  reply=$(dig @198.41.0.4 . NS +norec "$option" +time=3) ||
    fail "No answer from a DNS root server over $protocol. Allow outgoing port 53, or use the fallback under \"Unbound returns SERVFAIL\" in docs/troubleshooting.md"
  flags=$(sed -n 's/^;; flags: \([^;]*\);.*/\1/p' <<<"$reply")
  if [[ " $flags " != *" aa "* || " $flags " == *" ra "* ]]; then
    fail "Your internet provider intercepts DNS over $protocol. Use the fallback under \"Unbound returns SERVFAIL\" in docs/troubleshooting.md"
  fi
done
ok "DNS is not intercepted"

echo "Ready. Next: docker compose up -d --build"
