#!/bin/bash
set -euo pipefail
cd /work
source scripts/hosts.sh
set -x
for n in "$master" "$second"; do
  bash scripts/ctl.sh run "$n" 'yarn --daemon status resourcemanager >/dev/null 2>&1 || yarn --daemon start resourcemanager'
done
for n in "${nodes[@]}"; do
  bash scripts/ctl.sh run "$n" 'yarn --daemon status nodemanager >/dev/null 2>&1 || yarn --daemon start nodemanager'
done
