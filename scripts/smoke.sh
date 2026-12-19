#!/usr/bin/env bash
# Exercise the Tiny API binary.
# Usage: ./scripts/smoke.sh bazel-bin/tiny_api
set -euo pipefail

api_bin="${1:-tiny_api}"
port="${PORT:-18080}"
log="$(mktemp)"
trap 'kill "$pid" 2>/dev/null || true; rm -f "$log"' EXIT

PORT="$port" "$api_bin" >"$log" 2>&1 &
pid=$!

for _ in 1 2 3 4 5 6 7 8 9 10; do
    if curl -fsS "http://127.0.0.1:${port}/health" >/dev/null 2>&1; then
        break
    fi
    sleep 0.1
done

body="$(curl -fsS "http://127.0.0.1:${port}/health")"
if [[ "$body" != "ok" ]]; then
    echo "health body was '$body'" >&2
    exit 1
fi

echo "smoke ok"
