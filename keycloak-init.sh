#!/bin/sh
# Runs once after Keycloak starts (Compose service keycloak-init), and is safe to re-run.
#
# 1. Gives the master and apocm realms an Ed25519 signing key and makes EdDSA their default.
# 2. Logs in again, so the admin session itself is EdDSA-signed.
# 3. Deletes every RSA key provider in both realms.
# 4. Exits non-zero if either realm still publishes an RSA key (D21: RSA is forbidden).
#
# Keycloak creates fallback keys for an algorithm that a realm has no key for, so step 4
# runs on every start and catches one that appeared since.
set -eu

KCADM=/opt/keycloak/bin/kcadm.sh
CFG=/tmp/kcadm.config
KC_URL=${KC_URL:-http://keycloak:8080}
KC_ADMIN_USER=${KC_ADMIN_USER:-admin}
REALMS="master apocm"
PROVIDER_TYPE=org.keycloak.keys.KeyProvider

kc() { "$KCADM" "$@" --config "$CFG"; }

login() {
  tries=0
  until "$KCADM" config credentials --config "$CFG" --server "$KC_URL" --realm master \
      --user "$KC_ADMIN_USER" --password "$(cat /run/secrets/kc_admin)" >/dev/null 2>&1; do
    tries=$((tries + 1))
    if [ "$tries" -ge 60 ]; then
      echo "keycloak-init: Keycloak did not accept the admin login after 5 minutes" >&2
      exit 1
    fi
    sleep 5
  done
}

# Prints "id,providerId" for every key provider of realm $1.
key_providers() {
  kc get components -r "$1" -q type="$PROVIDER_TYPE" --fields id,providerId --format csv --noquotes
}

ensure_eddsa() {
  realm=$1
  if key_providers "$realm" | grep -q ',eddsa-generated$'; then
    echo "keycloak-init: $realm already has an Ed25519 key"
  else
    realm_id=$(kc get "realms/$realm" --fields id --format csv --noquotes)
    kc create components -r "$realm" \
      -s name=eddsa-generated -s providerId=eddsa-generated \
      -s providerType="$PROVIDER_TYPE" -s parentId="$realm_id" \
      -s 'config.priority=["200"]' -s 'config.eddsaEllipticCurveKey=["Ed25519"]' >/dev/null
    echo "keycloak-init: $realm now has an Ed25519 key"
  fi
  kc update "realms/$realm" -s defaultSignatureAlgorithm=EdDSA
}

delete_rsa_providers() {
  realm=$1
  for id in $(key_providers "$realm" | awk -F, '$2 ~ /^rsa/ {print $1}'); do
    kc delete "components/$id" -r "$realm"
    echo "keycloak-init: deleted RSA key provider $id from $realm"
  done
}

check_no_rsa() {
  realm=$1
  if kc get keys -r "$realm" | grep -Eq '"type" *: *"RSA"'; then
    echo "keycloak-init: realm $realm still has an RSA key" >&2
    return 1
  fi
  echo "keycloak-init: $realm has no RSA key"
}

login
for realm in $REALMS; do ensure_eddsa "$realm"; done

# The current admin token was signed by the old default key: log in again before deleting it.
login
for realm in $REALMS; do delete_rsa_providers "$realm"; done

status=0
for realm in $REALMS; do check_no_rsa "$realm" || status=1; done
exit "$status"
