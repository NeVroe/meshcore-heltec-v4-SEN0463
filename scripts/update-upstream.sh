#!/usr/bin/env bash
set -euo pipefail

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
REF="${1:-origin/main}"

"$ROOT/scripts/bootstrap.sh" "$REF"
printf '%s\n' "Prepared $REF for compatibility testing. Update scripts/upstream.env only after build and hardware validation."
