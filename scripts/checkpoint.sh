#!/bin/bash
set -euo pipefail
cd /work
source scripts/hosts.sh
ctl() { bash scripts/ctl.sh run "$@"; }
snapshot() { ctl "$master" 'hostname; date -u; ls -lh /data/name/current'; }
restore() { ctl "$second" 'hdfs --daemon start secondarynamenode'; }
set -x
snapshot
trap restore EXIT
ctl "$second" 'hostname; hdfs --daemon stop secondarynamenode'
ctl "$second" 'hostname; hdfs secondarynamenode -checkpoint force'
restore
trap - EXIT
snapshot
ctl "$second" 'hostname; ls -lh /data/checkpoint/current; jps'
