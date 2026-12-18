[//]: # (Copyright 2025 Canonical Ltd.)
[//]: # (SPDX-License-Identifier: AGPL-3.0)

# Identity Platform API
This repo hosts the [protocol buffers](https://protobuf.dev/) definitions for the Identity Platform APIs:

- [Admin UI](https://github.com/canonical/identity-platform-admin-ui) (`proto/v0`)
- [Secure Token Service](https://github.com/canonical/secure-token-service) (STS)
- [Authorization Service](https://github.com/canonical/authorization-service)

This repo relies on [Buf](https://buf.build) for code generation and protocol buffers for API definitions.
It also relies on the [grpc-gateway](https://github.com/grpc-ecosystem/grpc-gateway?tab=readme-ov-file) Buf plugin
to add a REST API reverse proxy for the generated gRPC server.

## Distribution model

- **Go**: generated Go code is committed. The Admin UI code lives in the root module (`v0/`).
  Each other service has its own Go module under `gen/go/<service>`, released with an
  independent SemVer tag of the form `gen/go/<service>/vX.Y.Z`.
- **Python and TypeScript**: generated code is not committed. CI builds Python wheels and
  npm packages from the protos when a release tag is pushed.
- **OpenAPI**: OpenAPI v2 and v3 specs are committed under `openapi/`.
- **Releases**: [release-please](https://github.com/googleapis/release-please) runs in manifest
  mode (`release-please-config.json`, `.release-please-manifest.json`) and versions every
  package independently from Conventional Commits.

Buf uses remote plugins available on its platform.
In order to install the Buf CLI just run
```shell
# it's going to prompt for your password since it needs `sudo` to install
# the buf command in /usr/local/bin
make install-buf
```


## Generate Go and Swagger files
To generate Golang files and the swagger file run
```shell
make generate
```

This will create all the Go files needed, and also an `api.swagger.json` file under the `openapi` folder.
To get the OpenAPI v3 version of the API, run
```shell
make openapi-v3
```

To clean up all generated files, run
```shell
make clean
```

## Layout

| Path | Content |
| --- | --- |
| `proto/v0` | Admin UI protos (buf module `proto`) |
| `proto/sts/sts/v1` | STS protos, package `sts.v1` (buf module `proto/sts`) |
| `proto/authz/authorization/service/api/v1` | Authorization Service protos, package `authorization.service.api.v1` (buf module `proto/authz`) |
| `v0/` | Generated Go code for the Admin UI (root Go module) |
| `gen/go/sts` | Go module `github.com/canonical/identity-platform-api/gen/go/sts` |
| `gen/go/authz` | Go module `github.com/canonical/identity-platform-api/gen/go/authz` |
| `openapi/` | Admin UI OpenAPI v2 and v3 specs |
| `openapi/authz` | Authorization Service OpenAPI v2 and v3 specs |

## Generate STS and Authorization Service code
```shell
make generate-sts    # buf.gen.sts.yaml   -> gen/go/sts/v1
make generate-authz  # buf.gen.authz.yaml -> gen/go/authz/v1, openapi/authz
make generate-all    # every target above, plus the Admin UI code and specs
```

## Checks
```shell
make lint       # buf lint
make breaking   # buf breaking against the main branch
make verify-go  # go vet and go build in every Go module
```

### Tools
- [Buf](https://buf.build)
- [Protocol buffers](https://protobuf.dev/)
- [grpc-gateway](https://github.com/grpc-ecosystem/grpc-gateway?tab=readme-ov-file)


## Security

Please see [SECURITY.md](https://github.com/canonical/identity-platform-api/blob/main/SECURITY.md)
for guidelines on reporting security issues.
