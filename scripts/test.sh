#!/usr/bin/env bash
# Run after installing: checks that DNS, blocking and DNSSEC work.
# Usage: ./scripts/test.sh [ip-of-this-machine]
set -euo pipefail
trap 'echo "FAIL  test.sh stopped unexpectedly at line $LINENO. Fix the error above and run it again." >&2' ERR
cd "$(dirname "${BASH_SOURCE[0]}")/.."

stop() { echo "FAIL  $1" >&2; exit 1; }

failures=0
pass() { echo "pass  $1"; }
fail() {
  echo "FAIL  $1"
  echo "      Fix: $2"
  failures=$((failures + 1))
}

unbound_dig() { docker compose exec -T unbound dig @127.0.0.1 -p 5335 +time=5 +tries=3 "$@" || true; }

command -v dig >/dev/null || stop "dig is missing. Run: sudo apt install -y dnsutils"
pi_ip=${1:-$(ip -4 route get 198.41.0.4 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p')}
[[ -n $pi_ip ]] || stop "Cannot find this machine's IP address. Run: ./scripts/test.sh <pi-ip>"

# The first start downloads the blocklist, so allow it a few minutes.
for service in unbound pihole; do
  id=$(docker compose ps -q "$service")
  [[ -n $id ]] || stop "The $service container is not running. Run: docker compose up -d --build"
  for ((waited = 0; ; waited += 3)); do
    [[ $(docker inspect -f '{{.State.Health.Status}}' "$id") == healthy ]] && break
    ((waited < 240)) || stop "The $service container did not become healthy. Read: docker compose logs $service"
    sleep 3
  done
done

echo "Testing DNS on $pi_ip"

for protocol in UDP TCP; do
  option=+notcp
  [[ $protocol == TCP ]] && option=+tcp
  reply=$(dig "@$pi_ip" example.com A "$option" +time=5 +tries=3 || true)
  if [[ $reply == *"status: NOERROR"* ]] && grep -Eq '^example\.com\..*[[:space:]]A[[:space:]]+[0-9.]+$' <<<"$reply"; then
    pass "example.com resolves over $protocol"
  else
    fail "example.com does not resolve over $protocol" "read docker compose logs, then docs/troubleshooting.md"
  fi
done

# Adblock-style lists store "||domain^", so strip that down to the domain first.
# Then skip pattern entries, local names and anything the user has allowed.
blocked=$(docker compose exec -T pihole pihole-FTL sqlite3 -readonly /etc/pihole/gravity.db \
  "SELECT domain FROM (SELECT rtrim(ltrim(domain, '|'), '^') AS domain FROM vw_gravity)
   WHERE domain LIKE '%.%' AND domain NOT GLOB '*[^a-z0-9.-]*'
   AND domain GLOB '*[a-z]' AND domain NOT LIKE '%.localdomain'
   AND domain NOT IN (SELECT domain FROM vw_allowlist) LIMIT 1;" | tr -d '\r' || true)
if [[ -z $blocked ]]; then
  fail "the blocklist is empty" "run: docker compose exec pihole pihole -g"
elif [[ $(dig "@$pi_ip" "$blocked" A +short +time=5 +tries=3 || true) == 0.0.0.0 ]]; then
  pass "$blocked is blocked"
else
  fail "$blocked is on the blocklist but is not blocked" "turn blocking on in the Pi-hole admin page"
fi

if [[ $(unbound_dig fail01.dnssec.works) == *"status: SERVFAIL"* ]]; then
  pass "Unbound rejects a domain with a broken DNSSEC signature"
else
  fail "Unbound accepts a domain with a broken DNSSEC signature" "run ./scripts/update.sh to rebuild Unbound"
fi

reply=$(unbound_dig +ad dnssec.works)
if [[ $reply == *"status: NOERROR"* ]] && grep -Eq '^;; flags:[^;]* ad[ ;]' <<<"$reply"; then
  pass "Unbound confirms a domain with a valid DNSSEC signature"
else
  fail "Unbound cannot confirm a valid DNSSEC signature" "see \"Unbound returns SERVFAIL\" in docs/troubleshooting.md"
fi

if ((failures > 0)); then
  echo "$failures check(s) failed."
  exit 1
fi
echo "All checks passed."
