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
#
# Standardized engine contract (issue #20): source the canonical guard and
# let it activate a zuraffa_ci satisfying ZURAFFA_CI_VERSION (^1.5.7 here)
# instead of hand-rolling the version check.
set -eu
PATH="${PUB_CACHE:-$HOME/.pub-cache}/bin:$PATH"
export PATH
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"

: "${ZURAFFA_CI_VERSION:=^1.5.7}"
export ZURAFFA_CI_VERSION

. "$ROOT/scripts/zci_engine.sh"
zci_engine_guard || exit 2

cd "$ROOT"
exec dart pub global run zuraffa_ci:local_ci --repo "$ROOT" "$@"
