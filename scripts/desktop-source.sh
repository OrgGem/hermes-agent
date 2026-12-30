#!/usr/bin/env bash
# Run Hermes Desktop straight from this checkout, without packaging an app:
# no installer, no `apps/desktop/release/`. The JS/TS is still bundled into
# `apps/desktop/dist/`, and the stock Electron pinned by the lockfile runs it.
#
#   scripts/desktop-source.sh [app] [ARGS...]   Electron window (hermes desktop --source)
#   scripts/desktop-source.sh dev               Electron window + Vite hot reload
#   scripts/desktop-source.sh web [ARGS...]     same UI in a browser, no Electron (hermes webapp)
#
# ARGS go to the matching `hermes` command, e.g. `app --skip-build`, `web --no-open`.
# The first run downloads the pinned Python, Node and pnpm; later runs reuse them.
# Data lives in HERMES_HOME (default ~/.hermes), as for any other Hermes command.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mode=app
case "${1:-}" in
    app|dev|web) mode="$1"; shift ;;
    -h|--help) sed -n '2,/^set /{/^set /d;s/^# \{0,1\}//;p;}' "${BASH_SOURCE[0]}"; exit 0 ;;
    ''|-*) ;;
    *) printf 'unknown mode: %s (expected app, dev or web)\n' "$1" >&2; exit 2 ;;
esac
if [ "$mode" = dev ] && [ "$#" -gt 0 ]; then
    printf 'dev takes no arguments\n' >&2
    exit 2
fi

# shellcheck source=scripts/_activation.sh
. "$repo/scripts/_activation.sh"
# Not hermes_ensure_env: that also installs the test environment, which running the app never needs.
(unset PYTHONHOME PYTHONPATH VIRTUAL_ENV; bash "$repo/setup-hermes.sh" --runtime-only) >&2
env_script="$(hermes_compose_env "$repo" sh)"
hermes_apply_env "$env_script"

case "$mode" in
    app) exec python "$repo/hermes" desktop --source "$@" ;;
    web) exec python "$repo/hermes" webapp "$@" ;;
    dev)
        cd "$repo"
        pnpm install --frozen-lockfile
        node scripts/build/electron-runtime.mjs --source .
        exec pnpm --dir apps/desktop run dev
        ;;
esac
