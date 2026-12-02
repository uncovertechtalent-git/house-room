#!/bin/bash
# Copy a certificate and key from wherever an ACME client keeps them into ergo/tls/, readable by the Ergo user only,
# and make Ergo reread them (SIGHUP) when they changed. Run as root (ACME clients keep keys root-only), e.g. from the
# systemd timer in systemd/house-room-tls.timer. Settings, from the environment or /etc/house-room/tls.env:
#   TLS_CERT_SRC, TLS_KEY_SRC   source files (PEM; the certificate file must hold the full chain)
#   ERGO_DIR                    the directory with docker-compose.yml (target is $ERGO_DIR/tls)
#   HOUSE_UID, HOUSE_GID        owner of the copies (the Ergo container user), default 1000:1000
#   ERGO_CONTAINER              container to signal, default house-room-ergo-1
set -euo pipefail
[ -f /etc/house-room/tls.env ] && . /etc/house-room/tls.env
: "${TLS_CERT_SRC:?}" "${TLS_KEY_SRC:?}" "${ERGO_DIR:?}"
T=$ERGO_DIR/tls; mkdir -p "$T"; chmod 750 "$T"; chown "${HOUSE_UID:-1000}:${HOUSE_GID:-1000}" "$T"
changed=0
for pair in "$TLS_CERT_SRC:fullchain.pem:644" "$TLS_KEY_SRC:privkey.pem:600"; do
  src=${pair%%:*}; rest=${pair#*:}; dst=$T/${rest%%:*}; mode=${rest#*:}
  if ! cmp -s "$src" "$dst"; then
    install -m "$mode" -o "${HOUSE_UID:-1000}" -g "${HOUSE_GID:-1000}" "$src" "$dst.new" && mv "$dst.new" "$dst"; changed=1
  fi
done
if [ $changed = 1 ]; then
  docker kill -s HUP "${ERGO_CONTAINER:-house-room-ergo-1}" >/dev/null 2>&1 && echo "certificate updated, Ergo reloaded" || echo "certificate updated; Ergo not running"
else
  echo "certificate unchanged"
fi
