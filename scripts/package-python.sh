#!/usr/bin/env bash
# Copyright 2026 Canonical Ltd.
# SPDX-License-Identifier: AGPL-3.0

# Generates Python protobuf/gRPC stubs for a single service and builds a wheel
# and sdist into dist/python/<svc>/ using uv.
#
# Usage:
#   scripts/package-python.sh <svc> <version>
#
# Example:
#   scripts/package-python.sh sts 0.1.0
#   scripts/package-python.sh authz 0.1.0
set -euo pipefail

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 <svc> <version>" >&2
    exit 1
fi

SVC="$1"
VERSION="${2#v}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUF_BIN="${BUF_BIN:-buf}"
UV_BIN="${UV_BIN:-uv}"

case "$SVC" in
    sts|authz) ;;
    *)
        echo "Error: unsupported service '$SVC' (expected 'sts' or 'authz')" >&2
        exit 1
        ;;
esac

PROTO_DIR="$ROOT_DIR/proto/$SVC"
GEN_DIR="$ROOT_DIR/gen/python/$SVC"
PKG_TEMPLATE="$ROOT_DIR/packaging/python/$SVC"
DIST_DIR="$ROOT_DIR/dist/python/$SVC"

if [[ ! -d "$PROTO_DIR" ]]; then
    echo "Error: proto directory not found: $PROTO_DIR" >&2
    exit 1
fi

if [[ ! -f "$PKG_TEMPLATE/pyproject.toml" ]]; then
    echo "Error: pyproject.toml not found: $PKG_TEMPLATE/pyproject.toml" >&2
    exit 1
fi

echo "==> Generating Python stubs for '$SVC' into gen/python/$SVC"
rm -rf "$GEN_DIR"
mkdir -p "$GEN_DIR"

GEN_ARGS=(generate "$PROTO_DIR" --template "$ROOT_DIR/buf.gen.python.yaml" -o "$GEN_DIR")
if [[ "$SVC" == "authz" ]]; then
    # Bundle protoc_gen_openapiv2 options imported by management.proto.
    GEN_ARGS+=(--include-imports)
fi
"$BUF_BIN" "${GEN_ARGS[@]}"

BUILD_DIR="$(mktemp -d)"
trap 'rm -rf "$BUILD_DIR"' EXIT

cp -R "$GEN_DIR"/. "$BUILD_DIR/"
cp "$PKG_TEMPLATE/pyproject.toml" "$BUILD_DIR/pyproject.toml"

if [[ "$SVC" == "authz" ]]; then
    # google.* is supplied by protobuf and googleapis-common-protos; drop the
    # vendored copies so this wheel never shadows those packages.
    rm -rf "$BUILD_DIR/google"
fi

# Add __init__.py files to every package directory so regular imports work.
find "$BUILD_DIR" -mindepth 1 -type d ! -name "__pycache__" -exec sh -c '
    for dir do
        if [ ! -f "$dir/__init__.py" ]; then
            touch "$dir/__init__.py"
        fi
    done
' sh {} +

# Inject the requested version into pyproject.toml.
python3 - "$BUILD_DIR/pyproject.toml" "$VERSION" <<'PY'
import re
import sys

path, version = sys.argv[1], sys.argv[2]
with open(path, "r", encoding="utf-8") as f:
    text = f.read()
updated, count = re.subn(r'(?m)^version = ".*"$', f'version = "{version}"', text, count=1)
if count != 1:
    raise SystemExit(f"failed to update version in {path}")
with open(path, "w", encoding="utf-8") as f:
    f.write(updated)
PY

echo "==> Building Python wheel and sdist for '$SVC' v$VERSION"
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"
"$UV_BIN" build "$BUILD_DIR" --out-dir "$DIST_DIR"

echo "==> Built artifacts in $DIST_DIR:"
ls -la "$DIST_DIR"
