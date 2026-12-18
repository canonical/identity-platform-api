#!/usr/bin/env bash
# Copyright 2026 Canonical Ltd.
# SPDX-License-Identifier: AGPL-3.0

# Generates TypeScript protobuf modules (protoc-gen-es v2) for a single
# service, compiles them with tsc, and packs a tarball into dist/ts/<svc>/.
#
# Usage:
#   scripts/package-ts.sh <svc> <version>
#
# Example:
#   scripts/package-ts.sh sts 0.1.0
#   scripts/package-ts.sh authz 0.1.0
set -euo pipefail

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 <svc> <version>" >&2
    exit 1
fi

SVC="$1"
VERSION="${2#v}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUF_BIN="${BUF_BIN:-buf}"

case "$SVC" in
    sts|authz) ;;
    *)
        echo "Error: unsupported service '$SVC' (expected 'sts' or 'authz')" >&2
        exit 1
        ;;
esac

PROTO_DIR="$ROOT_DIR/proto/$SVC"
GEN_DIR="$ROOT_DIR/gen/ts/$SVC"
PKG_TEMPLATE="$ROOT_DIR/packaging/ts/$SVC"
DIST_DIR="$ROOT_DIR/dist/ts/$SVC"

if [[ ! -d "$PROTO_DIR" ]]; then
    echo "Error: proto directory not found: $PROTO_DIR" >&2
    exit 1
fi

if [[ ! -f "$PKG_TEMPLATE/package.json" ]]; then
    echo "Error: package.json not found: $PKG_TEMPLATE/package.json" >&2
    exit 1
fi

echo "==> Generating TypeScript stubs for '$SVC' into gen/ts/$SVC"
rm -rf "$GEN_DIR"
mkdir -p "$GEN_DIR"

GEN_ARGS=(generate "$PROTO_DIR" --template "$ROOT_DIR/buf.gen.ts.yaml" -o "$GEN_DIR")
if [[ "$SVC" == "authz" ]]; then
    # Include imported annotation protos (google/api, protoc-gen-openapiv2).
    GEN_ARGS+=(--include-imports)
fi
"$BUF_BIN" "${GEN_ARGS[@]}"

BUILD_DIR="$(mktemp -d)"
trap 'rm -rf "$BUILD_DIR"' EXIT

mkdir -p "$BUILD_DIR/src"
cp -R "$GEN_DIR"/. "$BUILD_DIR/src/"
cp "$PKG_TEMPLATE/package.json" "$BUILD_DIR/package.json"
cp "$PKG_TEMPLATE/tsconfig.json" "$BUILD_DIR/tsconfig.json"

# Inject the requested version into package.json.
node -e '
const fs = require("fs");
const [pkgPath, version] = process.argv.slice(1);
const pkg = JSON.parse(fs.readFileSync(pkgPath, "utf8"));
pkg.version = version;
fs.writeFileSync(pkgPath, JSON.stringify(pkg, null, 2) + "\n");
' "$BUILD_DIR/package.json" "$VERSION"

echo "==> Installing dependencies and compiling TypeScript for '$SVC' v$VERSION"
(
    cd "$BUILD_DIR"
    npm install --no-audit --no-fund
    npm run build
    rm -rf "$DIST_DIR"
    mkdir -p "$DIST_DIR"
    npm pack --pack-destination "$DIST_DIR"
)

echo "==> Built artifacts in $DIST_DIR:"
ls -la "$DIST_DIR"
