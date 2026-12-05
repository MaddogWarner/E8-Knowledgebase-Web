#!/bin/sh
set -eu

# A server.crt/server.key pair here (usually the ./certs bind mount) always wins.
CERT_DIR="/etc/nginx/certs"
# nginx.conf reads the certificate through links in this container-local directory.
TLS_DIR="/etc/nginx/tls"
# Fallback when CERT_DIR is not writable, e.g. a bind mount Docker created as root.
FALLBACK_DIR="$TLS_DIR/self-signed"

generate_cert() {
  openssl req -x509 -nodes -newkey rsa:4096 -days 3650 \
    -keyout "$1/server.key" \
    -out "$1/server.crt" \
    -subj "/C=AU/O=Essential 8 Knowledge Base/CN=e8-kb"
  chmod 600 "$1/server.key"
}

if [ -f "$CERT_DIR/server.crt" ] && [ -f "$CERT_DIR/server.key" ]; then
  SOURCE_DIR="$CERT_DIR"
elif [ -w "$CERT_DIR" ]; then
  echo "No TLS certificate found. Generating a self-signed certificate for e8-kb in $CERT_DIR."
  generate_cert "$CERT_DIR"
  SOURCE_DIR="$CERT_DIR"
  echo "Self-signed certificate created. To use a trusted certificate, mount server.crt and server.key into $CERT_DIR."
else
  echo "No TLS certificate found and $CERT_DIR is not writable by UID $(id -u)." >&2
  echo "Using a self-signed certificate kept inside this container; it is replaced if the container is recreated." >&2
  echo "To keep it, make the mounted folder writable by UID 101, or mount your own server.crt and server.key." >&2
  mkdir -p "$FALLBACK_DIR"
  if [ ! -f "$FALLBACK_DIR/server.crt" ] || [ ! -f "$FALLBACK_DIR/server.key" ]; then
    generate_cert "$FALLBACK_DIR"
  fi
  SOURCE_DIR="$FALLBACK_DIR"
fi

# nginx runs as UID 101, so it must be able to read the pair it is given. Fail
# loudly rather than silently swapping a real certificate for a self-signed one.
for file in server.crt server.key; do
  if [ ! -r "$SOURCE_DIR/$file" ]; then
    echo "error: $SOURCE_DIR/$file is not readable by UID $(id -u)." >&2
    echo "On the host, run: sudo chown 101:101 certs/$file" >&2
    exit 1
  fi
done

ln -sf "$SOURCE_DIR/server.crt" "$TLS_DIR/server.crt"
ln -sf "$SOURCE_DIR/server.key" "$TLS_DIR/server.key"

exec nginx -g "daemon off;"
