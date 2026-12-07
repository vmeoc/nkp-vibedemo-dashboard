#!/usr/bin/env bash
# Platform profiles: optional starting points for the app (UI kit, skeletons).
#   profile.sh            list the profiles
#   profile.sh static-web copy the static-web kit into <APP_REPO_DIR>/app/
set -euo pipefail
. "$(dirname "$0")/_common.sh"
exec "$PY" -m vibedemo.cli profile "$@"
