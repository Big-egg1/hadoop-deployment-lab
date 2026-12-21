#!/bin/bash
set -euo pipefail
source /work/runtime/hadoop-env.sh
base=$(cat /data/last-test)
[[ $base =~ ^/tutorial-[0-9]+-[0-9]+$ ]]
export PS4='+ $(hostname) $ '
set -x
hostname
date -u
hdfs dfs -cat "hdfs://hdfs-cluster$base/out/part-r-00000" | tee "/tmp$base/post"
diff "/tmp$base/result" "/tmp$base/post"
hdfs dfs -touchz "$base/after-$(date +%s)"
hdfs dfs -ls "$base"
echo PASS
