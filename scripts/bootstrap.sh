#!/usr/bin/env bash
set -euo pipefail

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
source "$ROOT/scripts/upstream.env"

REF="${1:-$UPSTREAM_REF}"
SOURCE_DIR="$ROOT/vendor/MeshCore"
PATCH="$ROOT/patches/0001-heltec-v4-sen0463.patch"

if [[ ! -d "$SOURCE_DIR/.git" ]]; then
  mkdir -p "$ROOT/vendor"
  git clone "$UPSTREAM_URL" "$SOURCE_DIR"
fi

git -C "$SOURCE_DIR" remote set-url origin "$UPSTREAM_URL"
git -C "$SOURCE_DIR" fetch --tags --prune origin
git -C "$SOURCE_DIR" checkout --detach "$REF"
git -C "$SOURCE_DIR" reset --hard "$REF"

if ! git -C "$SOURCE_DIR" apply --check "$PATCH"; then
  printf '%s\n' "Patch does not apply to $REF. Use the pinned ref or rebase the patch."
  exit 1
fi

git -C "$SOURCE_DIR" apply --3way "$PATCH"
printf '%s\n' "MeshCore $REF prepared in $SOURCE_DIR"
