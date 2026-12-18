#!/usr/bin/env bash
# Copyright 2026 Canonical Ltd.
# SPDX-License-Identifier: AGPL-3.0

# Run `buf breaking` against a base revision of this repository.
#
# `buf breaking <workspace> --against <workspace>` fails when the number of
# modules changes ("input contained N images, whereas against contained M
# images"). To support new modules, this script builds one image per side and
# compares the images file by file with the FILE rule set from buf.yaml.
#
# Usage: scripts/buf-breaking.sh [against-input]
#   against-input defaults to ".git#branch=main".
set -euo pipefail

BUF_BIN="${BUF_BIN:-buf}"
AGAINST="${1:-.git#branch=main}"

cd "$(git rev-parse --show-toplevel)"

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

"${BUF_BIN}" build "${AGAINST}" -o "${tmp}/against.binpb"
"${BUF_BIN}" build -o "${tmp}/input.binpb"
"${BUF_BIN}" breaking "${tmp}/input.binpb" \
  --against "${tmp}/against.binpb" \
  --exclude-imports \
  --config '{"version":"v2","breaking":{"use":["FILE"]}}'
