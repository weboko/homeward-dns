#!/usr/bin/env bash
# Saves data/ to a dated archive in backups/ and keeps the newest five.
# Pi-hole stops for a few seconds, so that its databases are copied whole.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

readonly KEEP=5

fail() { echo "FAIL  $1" >&2; exit 1; }

[[ -d data/pihole ]] || fail "There is no data to back up yet. Run: docker compose up -d --build"
pihole=$(docker compose ps -aq pihole) || fail "Cannot read the stack. Check that Docker runs and that .env is filled in."
[[ -n $pihole ]] || fail "There is no Pi-hole container. Run: docker compose up -d --build"
image=$(docker inspect -f '{{.Image}}' "$pihole")

# Archives hold the query history and the password hash, so only the owner may read them.
umask 077
mkdir -p backups
archive=backups/homeward-dns-$(date +%Y%m%d-%H%M%S).tar.gz

finish() {
  local status=$?
  trap - EXIT
  rm -f "$archive.partial"
  if ! docker compose start pihole; then
    echo "FAIL  Pi-hole did not start again. Run: docker compose up -d" >&2
    exit 1
  fi
  ((status == 0)) || echo "FAIL  The backup was not saved. Check the free disk space (df -h) and run it again." >&2
  exit "$status"
}
trap finish EXIT
trap 'exit 130' INT TERM HUP

docker compose stop pihole
# The files belong to users inside the container, so read them from a container too.
docker run --rm --network none --entrypoint tar -v "$PWD/data:/source/data:ro" "$image" \
  -C /source -czf - data >"$archive.partial"
gzip -t "$archive.partial"
mv "$archive.partial" "$archive"
echo "Saved $archive"

archives=(backups/homeward-dns-*.tar.gz) # sorted by name, so oldest first
for ((i = 0; i < ${#archives[@]} - KEEP; i++)); do
  rm -f "${archives[i]}"
done
