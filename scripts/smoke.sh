#!/usr/bin/env bash
# Exercise the Tiny API binary.
# Usage: ./scripts/smoke.sh bazel-bin/tiny_api
set -euo pipefail

api_bin="${1:-tiny_api}"
port="${PORT:-18080}"
log="$(mktemp)"
missing_file="$(mktemp)"
bad_json_file="$(mktemp)"
headers_file="$(mktemp)"
data_dir="$(mktemp -d)"
upstream_port=18090
python3 - <<PY &
from http.server import BaseHTTPRequestHandler, HTTPServer
class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = b"from-upstream"
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        self.rfile.read(length)
        body = b"from-upstream"
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, format, *args):
        return
HTTPServer(("127.0.0.1", ${upstream_port}), Handler).serve_forever()
PY
upstream_pid=$!
pid=""
trap 'kill "$pid" "$upstream_pid" 2>/dev/null || true; rm -f "$log" "$missing_file" "$bad_json_file" "$headers_file"; rm -rf "$data_dir"' EXIT

for _ in 1 2 3 4 5 6 7 8 9 10; do
    if curl -fsS "http://127.0.0.1:${upstream_port}/health" >/dev/null 2>&1; then
        break
    fi
    sleep 0.1
done

PORT="$port" DATA_DIR="$data_dir" API_KEYS="smoke-key" \
    PGHOST="${PGHOST:-}" PGPORT="${PGPORT:-}" PGUSER="${PGUSER:-}" \
    PGPASSWORD="${PGPASSWORD:-}" PGDATABASE="${PGDATABASE:-}" \
    UPSTREAM_URL="http://127.0.0.1:${upstream_port}/health" \
    "$api_bin" >"$log" 2>&1 &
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

ready="$(curl -fsS "http://127.0.0.1:${port}/ready")"
if [[ "$ready" != "ok" ]]; then
    echo "ready body was '$ready'" >&2
    exit 1
fi

hello="$(curl -fsS "http://127.0.0.1:${port}/hello/ada")"
if [[ "$hello" != "hello ada" ]]; then
    echo "hello body was '$hello'" >&2
    exit 1
fi

search="$(curl -fsS "http://127.0.0.1:${port}/search?q=rattle")"
if [[ "$search" != "rattle" ]]; then
    echo "search body was '$search'" >&2
    exit 1
fi

greet="$(curl -fsS "http://127.0.0.1:${port}/greet")"
if [[ "$greet" != "hello" ]]; then
    echo "greet body was '$greet'" >&2
    exit 1
fi

echo_body="$(curl -fsS -H "Content-Type: application/json" -d '{"msg":"hi"}' "http://127.0.0.1:${port}/echo")"
if [[ "$echo_body" != *'"msg"'* ]]; then
    echo "echo body was '$echo_body'" >&2
    exit 1
fi

missing_status="$(curl -sS -o "$missing_file" -w "%{http_code}" "http://127.0.0.1:${port}/missing")"
missing_body="$(cat "$missing_file")"
if [[ "$missing_status" != "404" || "$missing_body" != *'"error"'* ]]; then
    echo "missing route was $missing_status '$missing_body'" >&2
    exit 1
fi

bad_json_status="$(curl -sS -o "$bad_json_file" -w "%{http_code}" -H "Content-Type: application/json" -d '{' "http://127.0.0.1:${port}/echo")"
bad_json_body="$(cat "$bad_json_file")"
if [[ "$bad_json_status" != "400" || "$bad_json_body" != *'"error"'* ]]; then
    echo "invalid JSON was $bad_json_status '$bad_json_body'" >&2
    exit 1
fi

curl -sS -D "$headers_file" -o /dev/null -H "X-Request-Id: smoke-1" "http://127.0.0.1:${port}/health"
if ! grep -qi '^x-request-id: smoke-1' "$headers_file"; then
    echo "request id header was missing" >&2
    cat "$headers_file" >&2
    exit 1
fi

if ! grep -q 'request_id=' "$log"; then
    echo "request log was missing" >&2
    cat "$log" >&2
    exit 1
fi

denied_status="$(curl -sS -o /dev/null -w "%{http_code}" "http://127.0.0.1:${port}/notes/n1")"
if [[ "$denied_status" != "401" ]]; then
    echo "unauthenticated note read was $denied_status" >&2
    exit 1
fi

put_body="$(curl -fsS -X PUT -H "Authorization: Bearer smoke-key" -H "Content-Type: application/json" -d '{"text":"hi"}' "http://127.0.0.1:${port}/notes/n1")"
if [[ "$put_body" != *'"text"'* ]]; then
    echo "put note body was '$put_body'" >&2
    exit 1
fi

get_body="$(curl -fsS -H "Authorization: Bearer smoke-key" "http://127.0.0.1:${port}/notes/n1")"
if [[ "$get_body" != *'"text"'* ]]; then
    echo "get note body was '$get_body'" >&2
    exit 1
fi

upstream="$(curl -fsS "http://127.0.0.1:${port}/upstream")"
if [[ "$upstream" != "from-upstream" ]]; then
    echo "upstream body was '$upstream'" >&2
    exit 1
fi

openapi="$(curl -fsS "http://127.0.0.1:${port}/openapi.json")"
if [[ "$openapi" != *'"openapi"'* || "$openapi" != *'/health'* || "$openapi" != *'/ready'* || "$openapi" != *'/upstream'* ]]; then
    echo "openapi body was '$openapi'" >&2
    exit 1
fi

kill -TERM "$pid"
stopped=0
for _ in 1 2 3 4 5 6 7 8 9 10; do
    if ! kill -0 "$pid" 2>/dev/null; then
        stopped=1
        break
    fi
    sleep 0.1
done
if [[ "$stopped" != "1" ]]; then
    echo "server did not stop after SIGTERM" >&2
    exit 1
fi
pid=""

echo "smoke ok"
