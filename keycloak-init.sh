#!/bin/sh
# Runs once after Keycloak starts (Compose service keycloak-init), and is safe to re-run.
#
# 1. Gives the master and apocm realms an Ed25519 signing key and makes EdDSA their default.
# 2. Logs in again, so the admin session itself is EdDSA-signed.
# 3. Deletes every key provider in both realms except eddsa-generated, hmac-generated
#    and aes-generated.
# 4. Exits non-zero if either realm still has a key other than Ed25519 (EdDSA),
#    HMAC (HS512) or AES (D21: RSA is forbidden).
#
# Keycloak creates fallback keys for an algorithm that a realm has no key for, so step 4
# runs on every start and catches one that appeared since.
#
# The image has no awk and no jq: this script uses only sh, grep and sed.
# The admin password never appears in a command line, where every user of the host
# could read it: it goes to kcadm in KC_CLI_PASSWORD, set for that one process only.
# (kcadm reads a password from standard input only when it runs on a console.)
set -eu

KCADM=/opt/keycloak/bin/kcadm.sh
CFG=/tmp/kcadm.config
KC_URL=${KC_URL:-http://keycloak:8080}
KC_ADMIN_USER=${KC_ADMIN_USER:-admin}
ADMIN_SECRET=/run/secrets/kc_admin
REALMS="master apocm"
PROVIDER_TYPE=org.keycloak.keys.KeyProvider

# The only key providers a realm may keep.
KEEP="eddsa-generated hmac-generated aes-generated"
# The only key algorithms a realm may publish.
ALLOWED_ALGORITHMS="EdDSA HS512 AES"

# Runs kcadm with the session config of this script.
kc() { "$KCADM" "$@" --config "$CFG"; }

# Logs in as the admin of the master realm, waiting up to 5 minutes for Keycloak.
# The password goes to kcadm in its environment, not in its arguments.
login() {
  tries=0
  until KC_CLI_PASSWORD=$(cat "$ADMIN_SECRET") "$KCADM" config credentials --config "$CFG" \
      --server "$KC_URL" --realm master --user "$KC_ADMIN_USER" >/dev/null 2>&1; do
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

# Reports whether word $1 is in the space-separated list $2.
in_list() {
  case " $2 " in
    *" $1 "*) return 0 ;;
    *) return 1 ;;
  esac
}

# Adds an Ed25519 key provider to realm $1 if it has none, and makes EdDSA its default.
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

# Deletes every key provider of realm $1 that is not in KEEP.
delete_other_providers() {
  realm=$1
  key_providers "$realm" | while IFS=, read -r id provider; do
    if ! in_list "$provider" "$KEEP"; then
      kc delete "components/$id" -r "$realm"
      echo "keycloak-init: deleted key provider $provider from $realm"
    fi
  done
}

# Fails if realm $1 publishes a key whose algorithm is not in ALLOWED_ALGORITHMS.
check_keys() {
  realm=$1
  algorithms=$(kc get keys -r "$realm" \
    | sed -n 's/^ *"algorithm" *: *"\([^"]*\)".*$/\1/p' | sort -u)
  if [ -z "$algorithms" ]; then
    echo "keycloak-init: could not read the keys of realm $realm" >&2
    return 1
  fi
  bad=0
  for alg in $algorithms; do
    if ! in_list "$alg" "$ALLOWED_ALGORITHMS"; then
      echo "keycloak-init: realm $realm still has a key of algorithm $alg" >&2
      bad=1
    fi
  done
  if [ "$bad" -eq 0 ]; then
    echo "keycloak-init: $realm has only $(echo "$algorithms" | tr '\n' ' ')keys"
  fi
  return "$bad"
}

login
for realm in $REALMS; do ensure_eddsa "$realm"; done

# The current admin token was signed by the old default key: log in again before deleting it.
login
for realm in $REALMS; do delete_other_providers "$realm"; done

status=0
for realm in $REALMS; do check_keys "$realm" || status=1; done
exit "$status"
