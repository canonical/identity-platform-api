#!/usr/bin/env bash
# Copyright 2026 Canonical Ltd.
# SPDX-License-Identifier: AGPL-3.0

# Run `go vet` and `go build` in every Go module of this repository.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

# The generated v0 api.pb.go declares `package main` without a main function
# (from `go_package = ".../main"` in proto/v0/api.proto). `go vet` accepts it,
# but `go build` cannot link it. The v0 protos are frozen for existing
# consumers, so this package is skipped for `go build` only.
BUILD_SKIP='^github.com/canonical/identity-platform-api/v0$'

status=0
while IFS= read -r modfile; do
  dir="$(dirname "${modfile}")"
  echo "==> ${dir}"
  (
    cd "${dir}"
    go vet ./...
    pkgs="$(go list ./... | grep -Ev "${BUILD_SKIP}" || true)"
    if [ -n "${pkgs}" ]; then
      # shellcheck disable=SC2086
      go build -o /dev/null ${pkgs}
    fi
  ) || status=1
done < <(git ls-files --cached --others --exclude-standard -- '*go.mod' 'go.mod' | sort -u)

exit "${status}"
