#!/bin/sh
# Keycloak reads configuration from variables, not files: load the secrets here.
set -eu
if [ -f /run/secrets/kc_db ]; then
  KC_DB_PASSWORD="$(cat /run/secrets/kc_db)"
  export KC_DB_PASSWORD
fi
if [ -f /run/secrets/kc_admin ]; then
  KC_BOOTSTRAP_ADMIN_PASSWORD="$(cat /run/secrets/kc_admin)"
  export KC_BOOTSTRAP_ADMIN_PASSWORD
fi
exec /opt/keycloak/bin/kc.sh "$@"
