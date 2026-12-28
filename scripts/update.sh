#!/usr/bin/env bash
# Backs up, updates both containers, then tests them.
# For a newer Pi-hole, change PIHOLE_TAG in .env first.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() { echo "FAIL  $1" >&2; exit 1; }

./scripts/backup.sh || fail "Nothing was updated, because the backup failed. Fix the backup first."

old_unbound=$(docker compose images -q unbound)

docker compose pull pihole || fail "Cannot download Pi-hole. Check PIHOLE_TAG in .env and the internet connection. The old version is still running."
docker compose build --pull --no-cache unbound || fail "Cannot build Unbound. Check the internet connection. The old version is still running."
docker compose up -d || fail "The stack did not start. Read: docker compose logs"

# Remove only the Unbound image that this update replaced.
new_unbound=$(docker compose images -q unbound)
if [[ -n $old_unbound && $old_unbound != "$new_unbound" ]]; then
  docker image rm "$old_unbound" >/dev/null 2>&1 || true
fi

./scripts/test.sh || fail "The update is running but a check failed. To go back, set the old PIHOLE_TAG and restore the backup (see README)."
