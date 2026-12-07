#!/usr/bin/env bash
# DemoLaunch.sh - one command before a demo.
#
#   1. checks everything the demo needs (tools, .env, GitHub token, cluster,
#      GitOps source, app repo, vibe CLI)
#   2. resets the demo to "Demo on hold" if it is not clean (asks first)
#   3. starts the Pipeline Monitor in the background and opens it
#   4. starts Opencode in the app repo
#   5. when you quit Opencode, stops the dashboard (unless --keep-dashboard)
#
# Options:
#   -y                 do not ask before resetting the demo
#   --check            only run the checks, start nothing
#   --keep-dashboard   leave the dashboard running after Opencode exits
#   --no-browser       do not open the dashboard in the browser
set -uo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/_common.sh
. "$ROOT_DIR/scripts/_common.sh"

YES=0; CHECK_ONLY=0; KEEP_DASH=0; BROWSER=1
for arg in "$@"; do
  case "$arg" in
    -y) YES=1 ;;
    --check) CHECK_ONLY=1 ;;
    --keep-dashboard) KEEP_DASH=1 ;;
    --no-browser) BROWSER=0 ;;
    -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $arg (see --help)" ;;
  esac
done

DASH_HOST="${DASHBOARD_HOST:-127.0.0.1}"
DASH_PORT="${DASHBOARD_PORT:-8090}"
DASH_URL="http://$DASH_HOST:$DASH_PORT"
STATE_DIR="$ROOT/state"
mkdir -p "$STATE_DIR"

FAILS=0
check() {  # check "label" command... : prints OK/KO, counts failures
  local label="$1"; shift
  local out
  if out="$("$@" 2>&1)"; then
    ok "$label${out:+ - $(printf '%s' "$out" | tail -n1)}"
  else
    warn "$label - $(printf '%s' "$out" | tail -n1)"
    FAILS=$((FAILS + 1))
  fi
}

# ------------------------------------------------------------------ checks
echo
log "Checking the demo environment"

check "tools: python3, git, kubectl, curl, opencode" bash -c '
  for t in python3 git kubectl curl opencode; do command -v "$t" >/dev/null || { echo "$t missing"; exit 1; }; done'
check ".env present" test -f "$ROOT/.env"
if [ "$MODE" != "live" ]; then
  warn "MODE=$MODE in .env - the demo will be SIMULATED (set MODE=live for the real thing)"
fi

if [ "$MODE" = "live" ]; then
  check "GitHub token" "$PY" -m vibedemo.cli check-token

  echo "     $(kube_target)"
  check "cluster reachable, namespace $NAMESPACE" kc get namespace "$NAMESPACE" -o name
  check "GitOps source $GITOPS_SOURCE ready" bash -c '
    . "$0/scripts/_common.sh"
    r="$(kc -n "$NAMESPACE" get kustomizations.kustomize.toolkit.fluxcd.io "$GITOPS_SOURCE" \
          -o jsonpath="{.status.conditions[?(@.type==\"Ready\")].status}" 2>&1)" || { echo "$r"; exit 1; }
    [ "$r" = "True" ] || { echo "Kustomization not Ready ($r)"; exit 1; }
    echo "Ready"' "$ROOT"
fi

check "app repo $APP_REPO_DIR" bash -c '
  [ -d "$0/.git" ] || { echo "not a git repo - run setup/02-bootstrap-app-repo.sh"; exit 1; }
  git -C "$0" rev-parse -q --verify refs/tags/baseline >/dev/null || { echo "tag baseline missing"; exit 1; }
  echo "git repo with baseline tag"' "$APP_REPO_DIR"

check "vibe CLI points to this platform" bash -c '
  v="$(command -v vibe)" || { echo "vibe not in PATH - run setup/04-install-cli.sh"; exit 1; }
  target="$v"; while [ -L "$target" ]; do
    d="$(cd -P "$(dirname "$target")" && pwd)"; target="$(readlink "$target")"
    case "$target" in /*) ;; *) target="$d/$target" ;; esac
  done
  real="$(cd -P "$(dirname "$target")/.." && pwd)"
  [ "$real" = "$(cd -P "$0" && pwd)" ] || { echo "vibe runs $real - re-run setup/04-install-cli.sh"; exit 1; }
  echo "$v"' "$ROOT"

if [ "$FAILS" -gt 0 ]; then
  echo
  die "$FAILS check(s) failed - fix them before the demo (details above)."
fi

# ---------------------------------------------------------- clean start
needs_reset=""
if [ -n "$(git -C "$APP_REPO_DIR" status --porcelain 2>/dev/null)" ]; then
  needs_reset="the app repo has uncommitted changes from a previous demo"
elif [ "$(git -C "$APP_REPO_DIR" rev-parse HEAD 2>/dev/null)" != "$(git -C "$APP_REPO_DIR" rev-parse baseline 2>/dev/null)" ]; then
  needs_reset="the app repo is not on the baseline (a previous demo is still deployed)"
elif [ "$MODE" = "live" ]; then
  ip="$(kc -n "$NAMESPACE" get svc -l vibedemo.nutanix.com/managed=true \
        -o jsonpath='{.items[0].status.loadBalancer.ingress[0].ip}{.items[0].status.loadBalancer.ingress[0].hostname}' 2>/dev/null)"
  served="$( [ -n "$ip" ] && curl -fsS --max-time 3 "http://$ip/version.txt" 2>/dev/null | tr -d '[:space:]')"
  [ "$served" = "onhold" ] || needs_reset="the cluster does not serve the on-hold page (served: '${served:-nothing}')"
fi

if [ -n "$needs_reset" ]; then
  warn "Not a clean start: $needs_reset."
  if [ "$CHECK_ONLY" -eq 1 ]; then
    echo "     Run: vibe raz -y"
  else
    answer="y"
    if [ "$YES" -ne 1 ]; then
      printf '     Reset the demo to "Demo on hold" now? [Y/n] '
      read -r answer
    fi
    case "${answer:-y}" in
      n|N|no|NO) warn "Starting without reset." ;;
      *) "$ROOT/scripts/raz.sh" -y || die "RAZ failed - see above." ;;
    esac
  fi
else
  ok "Clean start: Demo on hold"
fi

if [ "$CHECK_ONLY" -eq 1 ]; then
  echo
  ok "All checks passed - ready for the demo."
  exit 0
fi

# -------------------------------------------------------------- dashboard
DASH_PID=""
if curl -fsS --max-time 2 "$DASH_URL/healthz" >/dev/null 2>&1; then
  ok "Dashboard already running on $DASH_URL"
else
  log "Starting the dashboard in the background (log: state/dashboard.log)"
  nohup "$PY" "$ROOT/dashboard/server.py" >"$STATE_DIR/dashboard.log" 2>&1 &
  DASH_PID=$!
  echo "$DASH_PID" >"$STATE_DIR/dashboard.pid"
  for _ in $(seq 1 20); do
    curl -fsS --max-time 1 "$DASH_URL/healthz" >/dev/null 2>&1 && break
    sleep 0.3
  done
  curl -fsS --max-time 2 "$DASH_URL/healthz" >/dev/null 2>&1 \
    || die "the dashboard did not start - see $STATE_DIR/dashboard.log"
  ok "Dashboard on $DASH_URL (pid $DASH_PID)"
fi
if [ "$BROWSER" -eq 1 ]; then
  if command -v open >/dev/null 2>&1; then open "$DASH_URL"
  elif command -v xdg-open >/dev/null 2>&1; then xdg-open "$DASH_URL" >/dev/null 2>&1
  fi
fi

stop_dashboard() {
  if [ -n "$DASH_PID" ] && [ "$KEEP_DASH" -eq 0 ] && kill -0 "$DASH_PID" 2>/dev/null; then
    kill "$DASH_PID" 2>/dev/null && ok "Dashboard stopped"
    rm -f "$STATE_DIR/dashboard.pid"
  fi
}
trap stop_dashboard EXIT

# --------------------------------------------------------------- opencode
echo
log "Starting Opencode in $APP_REPO_DIR"
echo "     Example request: \"Build a landing page for our Nutanix event in Paris on March 15 with a countdown, and deploy it.\""
echo "     Between two demos, tell the agent: \"reset the demo\"."
echo
cd "$APP_REPO_DIR" || die "cannot enter $APP_REPO_DIR"
opencode
