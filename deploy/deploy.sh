#!/usr/bin/env bash
# Publishes the web build to Cloudflare (a Worker that serves files from KV).
# First export the "Web" preset from Godot into build/web, then run this.
set -euo pipefail
cd "$(dirname "$0")"
NS=2ba4a9253a13427da9e864981384d80a
rm -rf public && mkdir public && cp ../build/web/* public/ && cp static/* public/
# The engine file is over Cloudflare's 25 MB limit, so store it brotli-compressed.
node -e "const z=require('zlib'),fs=require('fs');fs.writeFileSync('public/index.wasm',z.brotliCompressSync(fs.readFileSync('public/index.wasm'),{params:{[z.constants.BROTLI_PARAM_QUALITY]:9}}))"
for f in public/*; do
  npx --yes wrangler@latest kv key put "$(basename "$f")" --path "$f" --namespace-id "$NS" --remote
done
npx --yes wrangler@latest deploy
