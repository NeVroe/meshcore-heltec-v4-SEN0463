#!/usr/bin/env bash
set -euo pipefail

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
"$ROOT/scripts/bootstrap.sh"

exec pio run --project-dir "$ROOT/vendor/MeshCore" -e heltec_v4_sensor "$@"
