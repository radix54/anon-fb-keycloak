[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE.md)

# anon-fb-keycloak

Keycloak image with the apocm realm: roles, the two public clients and development users.

Part of the anonymous feedback system (anon-fb). See the architecture and
crypto protocol spec for the design; decision numbers (D1-D20) refer to it.


    ## Contents

    | Path | Contents |
    | --- | --- |
    | `Dockerfile` | Keycloak with the realm imported at start-up |
    | `realm/apocm-realm.json` | Realm `apocm`: roles, clients `apocm-participant` and `apocm-evaluator`, audience `apocm-api` |
    | `docker-entrypoint.sh` | Reads Docker secrets into the variables Keycloak expects |

    **The users in the realm file are for development only** (12 Participants, so
    R_MIN = 10 can be met, and 1 Evaluator). Remove them before any real deployment.

    Pin `KEYCLOAK_VERSION` to the release you test against.


## Development

```sh
make hooks      # once per clone: enable the commit-msg hook
make vet test   # vet and run the tests
make lint       # golangci-lint
make fuzz       # run every fuzz target for FUZZTIME (default 30s)
```

For local work across repositories, clone them side by side and use the
`go.work` file in the parent folder.

## Authors
### Group: Deep Thought
- 267234 Marco Egidio Pusceddu (@MARCO5P)
- 267646 Lorenzo Radice (@ozneroL541)

## License
Copyright (C) 2026 Marco Egidio Pusceddu, Lorenzo Radice

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.

You should have received a copy of the GNU General Public License along with this program. If not, see http://www.gnu.org/licenses/.
