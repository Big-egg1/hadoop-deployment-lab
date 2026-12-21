#!/bin/bash
set -euo pipefail
cd /work
source scripts/hosts.sh
run() { bash scripts/ctl.sh run "$@"; }
launch() { run "$1" "$2 --daemon status $3 >/dev/null 2>&1 || $2 --daemon start $3"; }
ready() {
  local url=$1
  for i in {1..100}; do
    if curl -fsS --max-time 8 "$url" >/dev/null 2>&1; then return; fi
    sleep 3
  done
  echo "Not ready: $url"; exit 1
}
set -x
for n in "${nodes[@]}"; do
  launch "$n" hdfs journalnode
done
for n in "${nodes[@]}"; do ready "http://$n:8480/jmx"; done
if ! test -e "/nodes/$master/data/hadoop3.1.4/dfs/name/current/VERSION"; then
  run "$master" 'test ! -d "$HADOOP_HOME/data/dfs/name" && hdfs namenode -format -nonInteractive'
fi
launch "$master" hdfs namenode
ready "http://$master:9870/jmx"
for n in "${nodes[@]}"; do launch "$n" hdfs datanode; done
launch "$master" hdfs zkfc
if ! test -e "/nodes/$second/data/hadoop3.1.4/dfs/name/current/VERSION"; then
  run "$second" 'hdfs namenode -bootstrapStandby -nonInteractive'
fi
launch "$second" hdfs namenode
ready "http://$second:9870/jmx"
launch "$second" hdfs zkfc
echo HDFS_STARTED
