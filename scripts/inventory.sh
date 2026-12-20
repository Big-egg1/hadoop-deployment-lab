#!/bin/bash
set -euo pipefail
cd /work
source scripts/hosts.sh
for n in "${nodes[@]}"; do
  echo "lab $ bash scripts/ctl.sh run $n 'hostname; date -u; ip -br addr; java -version; jps'"
  bash scripts/ctl.sh run "$n" 'hostname; date -u; ip -br addr; java -version; jps'
done
echo "lab $ bash scripts/ctl.sh run $master 'cat /etc/hosts; for n in \$(cat runtime/workers); do ssh -o BatchMode=yes \$n hostname; done'"
bash scripts/ctl.sh run "$master" 'cat /etc/hosts; for n in $(cat runtime/workers); do ssh -o BatchMode=yes $n hostname; done'
