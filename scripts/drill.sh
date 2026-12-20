#!/bin/bash
# Only for this disposable three-node guest, after verify.sh succeeds.
set -euo pipefail
cd /work
source scripts/hosts.sh
ctl() { bash scripts/ctl.sh run "$@"; }
base=$(ctl "$master" 'cat /data/last-test')
[[ $base =~ ^/lab-[0-9]+-[0-9]+$ ]]
probe=$base/rebuild-$(date +%s)
state() {
  curl -fsS --max-time 20 "http://$master:9870/jmx?qry=Hadoop:service=NameNode,name=FSNamesystemState" |
    grep -E '"(NumLiveDataNodes|NumDeadDataNodes|UnderReplicatedBlocks|LowRedundancyBlocks)"'
}
await_count() {
  for i in {1..50}; do
    if state | grep -Eq "\"NumLiveDataNodes\" *: *$1,"; then state; return 0; fi
    sleep 5
  done
  return 1
}
check() {
  ctl "$master" "hostname; date -u; hdfs fsck $1 -files -blocks -locations" |
    grep -E '(^[[:alnum:]-]+$|UTC|Live_repl|Under replicated|HEALTHY|CORRUPT|Target Replicas)' |
    tee /work/fsck-last.txt
  grep -q "Live_repl=$2" /work/fsck-last.txt
}
restore() {
  ctl "$third" 'hostname; hdfs --daemon status datanode || hdfs --daemon start datanode'
}
set -x
await_count 3
check "$base/words.txt" 3
trap restore EXIT
ctl "$third" 'hostname; date -u; hdfs --daemon stop datanode'
await_count 2
check "$base/words.txt" 2
ctl "$master" "hostname; hdfs dfs -put /tmp$base/words.txt $probe"
check "$probe" 2
restore
trap - EXIT
await_count 3
for i in {1..12}; do
  if check "$probe" 3; then break; fi
  sleep 5
done
grep -q 'Live_repl=3' /work/fsck-last.txt
check "$base/words.txt" 3
state
echo PASS
