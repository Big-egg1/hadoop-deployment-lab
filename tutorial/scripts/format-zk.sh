#!/bin/bash
set -euo pipefail
cd /work
source scripts/hosts.sh
for n in "${nodes[@]}"; do
  for attempt in {1..60}; do
    if echo srvr | nc -w 2 "$n" 2181 | grep -E '^Mode: (leader|follower)'; then break; fi
    sleep 2
  done
  echo srvr | nc -w 2 "$n" 2181 | grep -E '^Mode: (leader|follower)' >/dev/null
done
if ! test -f /work/ha-formatted; then
  bash scripts/ctl.sh run "$master" 'hostname; hdfs zkfc -formatZK -nonInteractive'
  touch /work/ha-formatted
fi
