#!/bin/bash
set -euo pipefail
cd /work
source scripts/hosts.sh
for i in {1..90}; do
  if curl --max-time 15 -fsS "http://$master:9870/jmx?qry=Hadoop:service=NameNode,name=FSNamesystemState" | grep -Eq '"NumLiveDataNodes" *: *3[, ]?' &&
     curl --max-time 15 -fsS "http://$third:8088/ws/v1/cluster/metrics" | grep -Eq '"activeNodes" *: *3[,}]'; then
    echo 'HDFS and YARN both report three live nodes'
    exit 0
  fi
  sleep 8
done
exit 1
