# Copyright 2025 Canonical Ltd.
# SPDX-License-Identifier: AGPL-3.0

.ONESHELL:

GO_GEN_FOLDER=v0
OPENAPI_GEN_FOLDER=openapi
GO=go
GO_BIN=admin-ui-api
BUF_BIN=buf
BREAKING_AGAINST?=.git\#branch=main
# Authorization Service operations that return 202 Accepted with a Location
# header. Keep in sync with the asynchronous RPCs in management.proto.
AUTHZ_ACCEPTED_OPERATIONS=DeleteRole,GrantRolePermissions,RevokeRolePermissions,GrantUserPermissions,RevokeUserPermissions,AssignUserRole,RemoveUserRole,AssignGroupRole,RemoveGroupRole

clean:
	find $(GO_GEN_FOLDER) -not \
		\( -name 'entrypoint.go' -or \
		   -name 'go.mod' -or \
		   -name 'go.sum' -or \
		   -name "$(GO_GEN_FOLDER)" \
	    \) -delete
.PHONY: clean

generate:
	$(BUF_BIN) generate
.PHONY: generate

generate-sts:
	$(BUF_BIN) generate --template buf.gen.sts.yaml
.PHONY: generate-sts

generate-authz:
	set -e
	$(BUF_BIN) generate --template buf.gen.authz.yaml
	cd convert
	$(GO) run convert.go \
		-swagger-file ../openapi/authz/api.swagger.json \
		-openapiv3-file ../openapi/authz/openapi.yaml \
		-accepted-operations $(AUTHZ_ACCEPTED_OPERATIONS)
.PHONY: generate-authz

generate-all: generate openapi-v3 generate-sts generate-authz
.PHONY: generate-all


vendor:
	cd $(GO_GEN_FOLDER)
	$(GO) mod vendor
	cd -
.PHONY: vendor

tidy:
	cd $(GO_GEN_FOLDER)
	$(GO) mod tidy
	cd -
.PHONY: tidy

install-buf:
	# need sudo to put executable inside /usr/local/bin
	sudo ./install-buf.sh
.PHONY: install-buf

build:
	$(GO) build . -o $(GO_BIN)
.PHONY: build

openapi-v3:
	cd convert
	$(GO) run convert.go
.PHONY: openapi-v3

lint:
	$(BUF_BIN) lint
.PHONY: lint

breaking:
	BUF_BIN=$(BUF_BIN) ./scripts/buf-breaking.sh '$(BREAKING_AGAINST)'
.PHONY: breaking

verify-go:
	./scripts/verify-go.sh
.PHONY: verify-go
