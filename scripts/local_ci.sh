#!/bin/sh
# local_ci.sh — this repo's CI gate adapter. The engine is zuraffa_ci; every
# argument and the exit code are handed to it (0 pass, 1 failed, 2 config,
# 3 inconclusive, 4 hung).
#
#   scripts/local_ci.sh                 every job of the pull_request workflow
#   scripts/local_ci.sh --plan          the plan with cost hints, run nothing
#   scripts/local_ci.sh --list          workflows, triggers and jobs
#   scripts/local_ci.sh --job proof     one job (repeatable/comma-separated)
#   scripts/local_ci.sh --event push    simulate the push-triggered workflow
#   scripts/local_ci.sh --json          machine-readable report
set -eu
PATH="${PUB_CACHE:-$HOME/.pub-cache}/bin:$PATH"
export PATH
: "${ZURAFFA_CI_VERSION:=^1.4.0}"
export ZURAFFA_CI_VERSION
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
if ! zci version --satisfies "$ZURAFFA_CI_VERSION" >/dev/null 2>&1; then
  echo "local_ci: activating zuraffa_ci $ZURAFFA_CI_VERSION" >&2
  dart pub global activate zuraffa_ci "$ZURAFFA_CI_VERSION" >&2
fi
exec zci --repo "$ROOT" "$@"
