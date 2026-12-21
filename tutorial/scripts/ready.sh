#!/bin/bash
set -euo pipefail
source /work/scripts/state.sh
for i in {1..90}; do
  a=$(role namenode "$master" 2>/dev/null || true)
  b=$(role namenode "$second" 2>/dev/null || true)
  c=$(role resourcemanager "$master" 2>/dev/null || true)
  d=$(role resourcemanager "$second" 2>/dev/null || true)
  if [[ $a-$b =~ ^(active-standby|standby-active)$ && $c-$d =~ ^(active-standby|standby-active)$ ]]; then
    nn=$master; rm=$master
    if [[ $b == active ]]; then nn=$second; fi
    if [[ $d == active ]]; then rm=$second; fi
    if curl -fsS --max-time 15 "http://$nn:9870/jmx?qry=Hadoop:service=NameNode,name=FSNamesystemState" | grep -Eq '"NumLiveDataNodes" *: *3,' &&
       curl -fsS --max-time 15 "http://$rm:8088/ws/v1/cluster/metrics" | grep -Eq '"activeNodes" *: *3[,}]'; then
       snapshot
       echo 'PASS 3 DataNodes, 3 NodeManagers'
       exit 0
    fi
  fi
  sleep 5
done
snapshot
exit 1
