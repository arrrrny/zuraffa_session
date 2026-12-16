#!/usr/bin/env bash
# Thin adapter over the shared gate (`zuraffa_mutation_gate`, the same model
# zorphy / zuraffa_core / zuraffa_codegen run). This repo's configuration is
# `mutation-scope.xml`; everything else lives in the published package.
#
#   scripts/mutation_gate.sh --list-scope
#   scripts/mutation_gate.sh --run mutation-scope.xml     # full 100% sweep
#   scripts/mutation_gate.sh --emit-changed-config out.xml --base origin/master
#   scripts/mutation_gate.sh --run out.xml                # 100% gate on the diff
set -euo pipefail
exec dart run zuraffa_mutation_gate:zmutation_gate "$@"
