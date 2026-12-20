[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE.md)

# anon-fb-keycloak

Keycloak image with the apocm realm: roles, the two public clients and development users.

Part of the anonymous feedback system (anon-fb). See the architecture and
crypto protocol spec for the design; decision numbers (D1-D21) refer to it.

## Contents

| Path | Contents |
| --- | --- |
| `Dockerfile` | Keycloak with the realm imported at start-up |
| `realm/apocm-realm.json` | Realm `apocm`: roles, clients `apocm-participant` and `apocm-evaluator`, audience `apocm-api`, Ed25519 signing |
| `docker-entrypoint.sh` | Reads Docker secrets into the variables Keycloak expects |
| `keycloak-init.sh` | One-shot check run by the `keycloak-init` Compose service (below) |

**The users in the realm file are for development only** (12 Participants, so
R_MIN = 10 can be met, and 1 Evaluator). Remove them before any real deployment.

Pin `KEYCLOAK_VERSION` to the release you test against.

## Token signatures (D21)

Tokens are signed with EdDSA over Ed25519 only:

- The realm declares its key providers itself: `eddsa-generated` (Ed25519),
  `hmac-generated` (HS512, Keycloak-internal) and `aes-generated` (Keycloak-internal).
  Declaring them stops Keycloak from generating its default signing keys.
- `defaultSignatureAlgorithm` and both clients' `access.token.signed.response.alg` and
  `id.token.signed.response.alg` are `EdDSA`.
- `keycloak-init.sh` does the same for the `master` realm, which a realm file cannot
  configure, deletes any other signing key provider in both realms, and exits non-zero if
  either realm still publishes a key of another type. Keycloak can add fallback keys later,
  so the check runs at every start.

## Development

```sh
make init       # once per clone: install Go tools, enable the commit-msg hook
make vet test   # vet and run the tests
make lint       # golangci-lint
make shellcheck # ShellCheck (native if installed, else Docker)
make fuzz       # run every fuzz target for FUZZTIME (default 30s)
```

## Authors
### Group: Deep Thought
- 267234 Marco Egidio Pusceddu (@MARCO5P)
- 267646 Lorenzo Radice (@ozneroL541)

## License
Copyright (C) 2026 Marco Egidio Pusceddu, Lorenzo Radice

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.

You should have received a copy of the GNU General Public License along with this program. If not, see http://www.gnu.org/licenses/.
