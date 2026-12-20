#!/bin/bash
# Run after the job and replication test finish. Safe mode pauses writes.
set -euo pipefail
cd /work
source scripts/hosts.sh
ctl() { bash scripts/ctl.sh run "$master" "$1"; }
leave() { ctl 'hdfs dfsadmin -safemode leave'; }
set -x
ctl 'hostname; date -u; grep "Rejecting a fsimage" /data/logs/*-namenode-*.log || true; ls -lh /data/name/current'
ctl 'hdfs dfsadmin -safemode get' | grep 'Safe mode is OFF'
trap leave EXIT
ctl 'hdfs dfsadmin -safemode enter'
ctl 'hdfs dfsadmin -saveNamespace'
leave
trap - EXIT
ctl 'hostname; date -u; ls -lh /data/name/current; hdfs dfsadmin -safemode get'
