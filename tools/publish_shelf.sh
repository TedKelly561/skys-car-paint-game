#!/usr/bin/env bash
# Publishes the committed game to the family's Game Shelf library.
# Needs: `godot` 4.3 on PATH and Cloudflare API access. Get Ted's OK first:
# a publish reaches every family gaming computer.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
API="https://api.cloudflare.com/client/v4/accounts/0ccf7d10b03b9be6e0abb18cb986da5c/r2/buckets/crow-city-game/objects/c9a45cd36b8477b0/shelf"
AUTH="Authorization: Bearer ${CLOUDFLARE_API_TOKEN:-dummy}"
# a clean copy of the last commit, so builds and local files stay out of the shelf's source zip
mkdir -p "$WORK/skys-car-paint-game" "$WORK/tools"
git -C "$ROOT" archive HEAD | tar -x -C "$WORK/skys-car-paint-game"
for f in shelf_lib.sh publish_game.sh; do curl -sf "$API/tools/$f" -H "$AUTH" -o "$WORK/tools/$f"; done
(cd "$WORK/skys-car-paint-game" && godot --headless --import >/dev/null 2>&1 || true)
bash "$WORK/tools/publish_game.sh" "$WORK/skys-car-paint-game" skys-car-paint-game "Sky's Paint & Race" godot-4.3
