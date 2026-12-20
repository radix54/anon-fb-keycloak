[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE.md)

# anon-fb-keycloak

Keycloak image with the apocm realm: roles, the two public clients and development users.

Part of the anonymous feedback system (anon-fb). See the architecture and
crypto protocol spec for the design; decision numbers (D1-D27) refer to it.

## Contents

| Path | Contents |
| --- | --- |
| `Dockerfile` | Keycloak with the realm imported at start-up |
| `realm/apocm-realm.json` | Realm `apocm`: roles, clients `apocm-participant` and `apocm-evaluator`, audience `apocm-api`, Ed25519 signing |
| `docker-entrypoint.sh` | Reads Docker secrets into the variables Keycloak expects |
| `keycloak-init.sh` | One-shot check run by the `keycloak-init` Compose service (below) |

**The users in the realm file are for development only** (12 Participants, so
R_MIN = 10 can be met, and 1 Evaluator). Remove them before any real deployment.

The image is pinned to Keycloak 26.8.3 (`KEYCLOAK_VERSION` in the `Dockerfile`), the
release the checks below ran against. Change it only after running them again.

## Token signatures (D21)

Tokens are signed with EdDSA over Ed25519 only:

- The realm declares its key providers itself: `eddsa-generated` (Ed25519),
  `hmac-generated` (HS512, Keycloak-internal) and `aes-generated` (Keycloak-internal).
  Declaring them stops Keycloak from generating its default signing keys.
- `defaultSignatureAlgorithm` and both clients' `access.token.signed.response.alg` and
  `id.token.signed.response.alg` are `EdDSA`.
- `keycloak-init.sh` does the same for the `master` realm, which a realm file cannot
  configure. It then deletes every key provider in both realms except `eddsa-generated`,
  `hmac-generated` and `aes-generated`, and exits non-zero if either realm still has a key
  whose algorithm is not EdDSA, HS512 or AES. Keycloak can add fallback keys later, so the
  check runs at every start. Running it again changes nothing.
- The script gives the admin password to `kcadm.sh` in `KC_CLI_PASSWORD`, set for that one
  process, never on its command line, where any user of the host could read it.
- The image has no `awk` or `jq`, so the script uses only `sh`, `grep` and `sed`.

Checked with Keycloak 26.8.3 behind the Compose Caddy: the JWKS of both realms holds one
Ed25519 key; a browser-flow login gives access tokens with `alg` EdDSA, `aud` `apocm-api`
and the user's realm role in `realm_access.roles`, and ID tokens with `alg` EdDSA.

## Browser clients

`apocm-participant` and `apocm-evaluator` are public clients that use the authorization
code flow with PKCE (S256); password grants and the implicit flow are off. Each lists its
own origin in `webOrigins`, so the token endpoint answers its page's cross-origin request.

## Development

This repository has no Go code, so the Go targets of the shared `Makefile` do not apply.

```sh
make hooks      # once per clone: enable the commit-msg hook
make shellcheck # ShellCheck (native if installed, else Docker)
```

To try the image, run `postgres`, `migrate-init`, `keycloak`, `keycloak-init` and `caddy`
from the main anon-fb Compose file.

## Authors
### Group: Deep Thought
- 267234 Marco Egidio Pusceddu (@MARCO5P)
- 267646 Lorenzo Radice (@ozneroL541)

## License
Copyright (C) 2026 Marco Egidio Pusceddu, Lorenzo Radice

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.

You should have received a copy of the GNU General Public License along with this program. If not, see http://www.gnu.org/licenses/.
