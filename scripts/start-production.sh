#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

node ./scripts/ensure-database-url.mjs

if [ ! -f ./node_modules/prisma/build/index.js ]; then
  echo "Prisma CLI not found in node_modules/prisma" >&2
  exit 1
fi

node ./node_modules/prisma/build/index.js migrate deploy

export HOSTNAME="${HOSTNAME:-0.0.0.0}"
export PORT="${PORT:-3000}"

if [ -f ./server.js ]; then
  SERVER=./server.js
elif [ -f ./.next/standalone/server.js ]; then
  SERVER=./.next/standalone/server.js
else
  echo "Standalone server not found (server.js or .next/standalone/server.js)." >&2
  echo "Build with output: 'standalone' before starting production." >&2
  exit 1
fi

# Replace this shell with the Next server so we don't keep an extra process in RAM.
exec node "$SERVER"
