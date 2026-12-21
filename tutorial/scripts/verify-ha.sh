#!/bin/bash
# Run on node 1 as hadoop. Use a fresh path per verification.
set -euo pipefail
source /work/runtime/hadoop-env.sh
export PS4='+ $(hostname) $ '
base=/tutorial-$(date +%s)-$$
mkdir -p "/tmp$base"
printf 'hadoop hdfs yarn\nhadoop hdfs\nhadoop\n' >"/tmp$base/words.txt"
set -x
hostname
date -u
cat "/tmp$base/words.txt"
hdfs dfs -put "/tmp$base" "$base"
hdfs dfs -cat "$base/words.txt" | tee "/tmp$base/read.txt"
cmp "/tmp$base/words.txt" "/tmp$base/read.txt"
hdfs fsck "$base/words.txt" -files -blocks -locations | tee "/tmp$base/health"
grep -q 'Live_repl=3' "/tmp$base/health"
hadoop jar "$HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-3.1.4.jar" wordcount "$base/words.txt" "$base/out"
hdfs dfs -cat "$base/out/part-r-00000" | tee "/tmp$base/result"
printf 'hadoop\t3\nhdfs\t2\nyarn\t1\n' | diff - "/tmp$base/result"
printf '%s\n' "$base" >/data/last-test
echo PASS
