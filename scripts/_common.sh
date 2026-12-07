# Sourced by every script. Locates the repo, loads .env, sets defaults.
# shellcheck shell=bash

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ROOT

# Load .env line by line (not sourced): tolerant to spaces around '=' and to
# quotes; a value is never executed. Same rules as vibedemo/config.py.
load_env() {
  local line key val
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in ''|'#'*|[[:space:]]'#'*) continue ;; esac
    line="${line#export }"
    case "$line" in *=*) ;; *) continue ;; esac
    key="${line%%=*}"; val="${line#*=}"
    key="$(printf '%s' "$key" | tr -d '[:space:]')"
    val="$(printf '%s' "$val" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    case "$val" in \"*\") val="${val#\"}"; val="${val%\"}" ;; \'*\') val="${val#\'}"; val="${val%\'}" ;; esac
    case "$val" in "~"|"~/"*) val="$HOME${val#\~}" ;; esac
    case "$key" in ''|*[!A-Za-z0-9_]*|[0-9]*) echo "warning: .env: ignored line: $line" >&2; continue ;; esac
    export "$key=$val"
  done < "$1"
}
[ -f "$ROOT/.env" ] && load_env "$ROOT/.env"

export PYTHONPATH="$ROOT${PYTHONPATH:+:$PYTHONPATH}"
# Never let git stop and ask for a username/password: fail with an error instead.
export GIT_TERMINAL_PROMPT=0
PY="${PYTHON:-python3}"

MODE="${MODE:-simulated}"
APP_REPO="${APP_REPO:-vibe-demo-app}"
APP_REPO_DIR="${APP_REPO_DIR:-$ROOT/../$APP_REPO}"
case "$APP_REPO_DIR" in /*) ;; ~*) APP_REPO_DIR="${APP_REPO_DIR/#\~/$HOME}" ;; *) APP_REPO_DIR="$ROOT/$APP_REPO_DIR" ;; esac
NAMESPACE="${NAMESPACE:-vibe-demo}"
GITOPS_SOURCE="${GITOPS_SOURCE:-vibe-demo-app}"

kc() {
  # kubectl against the workload cluster that hosts the project namespace
  local args=()
  [ -n "${KUBECONFIG:-}" ] && args+=(--kubeconfig "$KUBECONFIG")
  [ -n "${KUBE_CONTEXT:-}" ] && args+=(--context "$KUBE_CONTEXT")
  kubectl ${args[@]+"${args[@]}"} "$@"   # bash 3.2-safe (macOS) empty-array expansion
}

kube_target() {
  # One line saying which cluster kc() talks to, e.g. for setup/03 and raz.
  local src="${KUBECONFIG:-~/.kube/config (default)}"
  local ctx
  ctx="$(kc config current-context 2>/dev/null || echo '?')"
  local server
  server="$(kc config view --minify -o jsonpath='{.clusters[0].cluster.server}' 2>/dev/null || echo '?')"
  printf 'kubeconfig: %s | context: %s | API: %s\n' "$src" "${KUBE_CONTEXT:-$ctx}" "$server"
}

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m OK\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m !!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mERR\033[0m %s\n' "$*" >&2; exit 1; }
