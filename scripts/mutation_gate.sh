#!/usr/bin/env bash
# Thin adapter over the shared gate (`zuraffa_mutation_gate`, the same model
# zorphy / zuraffa_core / zuraffa_codegen run). This repo's configuration is
# `mutation-scope.xml`; everything else lives in the published package.
#
#   scripts/mutation_gate.sh --list-scope
#   scripts/mutation_gate.sh --run                     # full 100% sweep
#   scripts/mutation_gate.sh --base origin/master --run # gate the diff
set -euo pipefail
exec dart run zuraffa_mutation_gate:zmutation_gate "$@"
