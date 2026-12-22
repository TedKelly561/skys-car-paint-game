#!/usr/bin/env bash
# Publishes a web build to a separate test address, next to the live game and never over it.
# Usage: deploy_test.sh <folder with the exported Web preset>
# The test copy has its own Worker and its own storage, both called paint-and-race-test.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
BUILD="$(cd "${1:?give the folder with the web build}" && pwd)"
LIVE_NS="$(node -p "JSON.parse(require('fs').readFileSync(process.argv[1],'utf8')).kv_namespaces[0].id" "$HERE/wrangler.jsonc")"
NAME=paint-and-race-test
WR="npx --yes wrangler@latest"
export WRANGLER_HIDE_BANNER=true
for f in index.html index.js index.wasm index.pck; do [ -s "$BUILD/$f" ] || { echo "Missing $f in $BUILD"; exit 1; }; done

# prints "<live storage found: yes/no> <id of the test storage, or ->"
look() { $WR kv namespace list | node -e "const t=require('fs').readFileSync(0,'utf8');const l=JSON.parse(t.slice(t.indexOf('[')));const n=l.find(x=>x.title===process.argv[2]);console.log(l.some(x=>x.id===process.argv[1])?'yes':'no',n?n.id:'-')" "$LIVE_NS" "$NAME"; }
read -r same ns <<<"$(look)"
[ "$same" = yes ] || { echo "Stopped: this Cloudflare account does not hold the live game. Nothing was published."; exit 1; }
if [ "$ns" = - ]; then
  $WR kv namespace create "$NAME"
  read -r same ns <<<"$(look)"
fi
[ "$ns" != - ] && [ "$ns" != "$LIVE_NS" ] || { echo "Stopped: no separate test storage."; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/public" "$WORK/src"
cp "$BUILD"/* "$WORK/public/"
cp "$HERE"/static/* "$WORK/public/"
cp "$HERE/src/index.js" "$WORK/src/"
# The engine file is over Cloudflare's 25 MB limit, so store it brotli-compressed.
node -e "const z=require('zlib'),fs=require('fs'),f=process.argv[1];fs.writeFileSync(f,z.brotliCompressSync(fs.readFileSync(f),{params:{[z.constants.BROTLI_PARAM_QUALITY]:9}}))" "$WORK/public/index.wasm"
printf '{"name":"%s","main":"src/index.js","compatibility_date":"2026-11-01","workers_dev":true,"kv_namespaces":[{"binding":"FILES","id":"%s"}]}\n' "$NAME" "$ns" > "$WORK/wrangler.json"
cd "$WORK"
for f in public/*; do
  $WR kv key put "$(basename "$f")" --path "$f" --namespace-id "$ns" --remote
done
$WR deploy --config wrangler.json
