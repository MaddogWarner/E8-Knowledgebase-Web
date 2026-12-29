#!/usr/bin/env bash
# Runtime smoke test for the e8-kb container image (Linux + Docker).
# Usage: scripts/container-smoke-test.sh <image>
# Uses host ports 8080/8443 and sudo (when not root) to make a root-owned mount.
set -euo pipefail

IMAGE="${1:?usage: $0 <image>}"
NAME="e8kb-smoke"
HTTP="http://127.0.0.1:8080"
HTTPS="https://127.0.0.1:8443"
WORK="$(mktemp -d)"
SUDO=""
[ "$(id -u)" -eq 0 ] || SUDO="sudo"

cleanup() { docker rm -f "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT

fail() {
  echo "FAIL: $*" >&2
  docker logs "$NAME" >&2 2>&1 || true
  exit 1
}
pass() { echo "ok: $*"; }

start() {
  cleanup
  docker run -d --name "$NAME" -p 8080:80 -p 8443:443 "$@" "$IMAGE" >/dev/null
  for _ in $(seq 1 60); do
    if curl -sk -o /dev/null "$HTTPS/"; then return 0; fi
    [ "$(docker inspect -f '{{.State.Running}}' "$NAME")" = "true" ] || fail "container exited before serving HTTPS"
    sleep 1
  done
  fail "container did not serve HTTPS within 60s"
}

served_subject() {
  local handshake
  handshake="$(openssl s_client -connect 127.0.0.1:8443 -servername e8kb.test </dev/null 2>/dev/null)" || return
  openssl x509 -noout -subject <<<"$handshake"
}

assert_status() { # url expected-code
  local code
  code="$(curl -sk -o /dev/null -w '%{http_code}' "$1")"
  [ "$code" = "$2" ] || fail "$1 returned $code, expected $2"
  pass "$1 -> $2"
}

assert_security_headers() { # url
  local headers
  headers="$(curl -sk -D - -o /dev/null "$1" | tr -d '\r')"
  grep -qi '^strict-transport-security: max-age=31536000' <<<"$headers" || fail "$1 missing HSTS"
  grep -qi "^content-security-policy: default-src 'self'" <<<"$headers" || fail "$1 missing CSP"
  grep -qi '^x-content-type-options: nosniff' <<<"$headers" || fail "$1 missing X-Content-Type-Options"
  grep -qi '^referrer-policy: strict-origin-when-cross-origin' <<<"$headers" || fail "$1 missing Referrer-Policy"
  pass "$1 security headers"
}

assert_non_root() {
  local uids
  [ "$(docker exec "$NAME" id -u)" = "101" ] || fail "container user is not UID 101"
  # docker top reports host-side UIDs for every process in the container.
  uids="$(docker top "$NAME" -o pid,uid,comm | awk 'NR > 1 { print $2 }')"
  [ -n "$uids" ] || fail "no processes listed"
  ! grep -qx '0' <<<"$uids" || fail "a process runs as root: $(docker top "$NAME" -o pid,uid,comm)"
  grep -q nginx <<<"$(docker top "$NAME" -o pid,uid,comm)" || fail "nginx is not running"
  pass "all processes run as non-root ($(sort -u <<<"$uids" | tr '\n' ' '))"
}

echo "== 1. Default run, no certificate mount"
start
code="$(curl -s -o /dev/null -w '%{http_code}' "$HTTP/control/1/ml1")"
location="$(curl -s -o /dev/null -w '%{redirect_url}' "$HTTP/control/1/ml1")"
[ "$code" = "301" ] || fail "HTTP returned $code, expected 301"
[[ "$location" == https://*/control/1/ml1 ]] || fail "HTTP redirected to '$location'"
pass "HTTP -> 301 $location"
assert_status "$HTTPS/" 200
assert_status "$HTTPS/control/1/ml1" 200
body="$(curl -sk "$HTTPS/control/1/ml1")" || fail "deep link request failed"
grep -q '<div id="root">' <<<"$body" || fail "deep link did not serve index.html"
pass "deep link serves the SPA shell"
asset="$(curl -sk "$HTTPS/" | grep -o '/assets/[^"]*\.js' | head -n 1)"
[ -n "$asset" ] || fail "no /assets/*.js reference in index.html"
assert_status "$HTTPS$asset" 200
assert_security_headers "$HTTPS/"
assert_security_headers "$HTTPS/control/1/ml1"
assert_security_headers "$HTTPS$asset"
assert_non_root
docker exec "$NAME" test -f /etc/nginx/certs/server.crt || fail "self-signed cert not generated in /etc/nginx/certs"
pass "self-signed certificate generated in /etc/nginx/certs"

echo "== 2. Hardened run: --cap-drop ALL, no-new-privileges, read-only root filesystem"
start --cap-drop ALL --security-opt no-new-privileges \
  --read-only --tmpfs /tmp --tmpfs /var/cache/nginx:uid=101,gid=101 \
  --tmpfs /etc/nginx/certs:uid=101,gid=101 --tmpfs /etc/nginx/tls:uid=101,gid=101,mode=0700
assert_status "$HTTPS/" 200
assert_non_root

echo "== 3. Root-owned bind mount (what Docker creates for a missing ./certs)"
mkdir "$WORK/root-certs"
$SUDO chown 0:0 "$WORK/root-certs"
$SUDO chmod 755 "$WORK/root-certs"
start -v "$WORK/root-certs:/etc/nginx/certs"
assert_status "$HTTPS/" 200
subject="$(served_subject)" || fail "fallback self-signed cert not served"
grep -q 'CN *= *e8-kb' <<<"$subject" || fail "fallback self-signed cert not served"
logs="$(docker logs "$NAME" 2>&1)" || fail "failed to read container logs"
grep -q 'not writable' <<<"$logs" || fail "fallback warning not logged"
[ -z "$(ls -A "$WORK/root-certs")" ] || fail "wrote into the read-only mount"
pass "falls back to a container-local self-signed certificate"
assert_non_root

echo "== 4. Custom certificate mounted read-only takes precedence"
mkdir "$WORK/custom"
openssl req -x509 -nodes -newkey rsa:2048 -days 1 \
  -keyout "$WORK/custom/server.key" -out "$WORK/custom/server.crt" \
  -subj "/CN=custom.e8kb.test" 2>/dev/null
chmod 755 "$WORK/custom"
chmod 644 "$WORK/custom/server.crt" "$WORK/custom/server.key"
start -v "$WORK/custom:/etc/nginx/certs:ro"
subject="$(served_subject)" || fail "custom certificate not served"
grep -q 'CN *= *custom.e8kb.test' <<<"$subject" || fail "custom certificate not served: $subject"
pass "custom certificate served"

echo "== 5. Custom key unreadable by UID 101 fails loudly"
chmod 600 "$WORK/custom/server.key"
cleanup
docker run -d --name "$NAME" -v "$WORK/custom:/etc/nginx/certs:ro" "$IMAGE" >/dev/null
status="$(timeout 30 docker wait "$NAME")" || fail "container did not exit"
[ "$status" != "0" ] || fail "container exited 0 with an unreadable key"
logs="$(docker logs "$NAME" 2>&1)" || fail "failed to read container logs"
grep -q 'not readable by UID 101' <<<"$logs" || fail "unreadable-key error not logged"
pass "exits $status with a clear error"

echo "All container smoke tests passed."
