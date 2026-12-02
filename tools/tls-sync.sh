#!/bin/bash
# Copy a certificate and key from wherever an ACME client keeps them into a root-owned directory that Ergo mounts
# read-only, and make Ergo reread them (SIGHUP) when they changed. Run as root (ACME clients keep keys root-only),
# e.g. from systemd/house-room-tls.timer. Settings, from the environment or /etc/house-room/tls.env:
#   TLS_CERT_SRC, TLS_KEY_SRC   source files (PEM; the certificate file must hold the full chain)
#   TLS_DIR                     target directory, default /var/lib/house-room/tls; mount it into Ergo with
#                               HOUSE_IRC_TLS_DIR in ergo/.env. It must not sit inside a directory a non-root user
#                               owns (such as a repository checkout): root writes here.
#   HOUSE_GID                   group of the Ergo container user, default 1000 (gets read access to the key);
#                               must equal HOUSE_GID in ergo/.env
#   ERGO_CONTAINER              container to signal, default house-room-ergo-1
# Exits non-zero, and changes nothing, when a source is missing or the key does not belong to the certificate.
set -euo pipefail
[ -f /etc/house-room/tls.env ] && . /etc/house-room/tls.env
: "${TLS_CERT_SRC:?}" "${TLS_KEY_SRC:?}"
T=${TLS_DIR:-/var/lib/house-room/tls}; G=${HOUSE_GID:-1000}
for f in "$TLS_CERT_SRC" "$TLS_KEY_SRC"; do [ -s "$f" ] || { echo "missing or empty: $f" >&2; exit 1; }; done
# The key must belong to the certificate, or Ergo would fail on reload and on its next start.
c=$(openssl x509 -in "$TLS_CERT_SRC" -noout -pubkey)   # a plain assignment, so set -e stops on a failed openssl
k=$(openssl pkey -in "$TLS_KEY_SRC" -pubout)
[ -n "$c" ] && [ "$c" = "$k" ] || { echo "key does not match certificate" >&2; exit 1; }
# Root-owned target: refuse a symlink in its place, create it with fixed owner and mode.
[ -L "$T" ] && { echo "$T is a symlink; refusing" >&2; exit 1; }
install -d -m 750 -o root -g "$G" "$T"
if cmp -s "$TLS_CERT_SRC" "$T/fullchain.pem" && cmp -s "$TLS_KEY_SRC" "$T/privkey.pem"; then
  echo "certificate unchanged"; exit 0
fi
install -m 644 -o root -g "$G" "$TLS_CERT_SRC" "$T/fullchain.pem.new"
install -m 640 -o root -g "$G" "$TLS_KEY_SRC" "$T/privkey.pem.new"
mv -T "$T/fullchain.pem.new" "$T/fullchain.pem"
mv -T "$T/privkey.pem.new" "$T/privkey.pem"
if docker kill -s HUP "${ERGO_CONTAINER:-house-room-ergo-1}" >/dev/null 2>&1; then
  echo "certificate updated, Ergo reloaded"
else
  echo "certificate updated; Ergo not running"
fi
