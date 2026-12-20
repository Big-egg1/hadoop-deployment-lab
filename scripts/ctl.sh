#!/bin/bash
set -euo pipefail
cd /work
source scripts/hosts.sh
node() {
  local host=$1
  shift
  ssh -o BatchMode=yes -o ConnectTimeout=15 -i /root/.ssh/lab -o UserKnownHostsFile=/root/.ssh/cluster_hosts "hadoop@$host" "cd /work; source runtime/hadoop-env.sh; $*"
}
case ${1:-} in
  deploy)
    mkdir -p runtime
    cp -r /opt/hadoop/etc/hadoop/. runtime/
    for f in conf/*-site.xml conf/hadoop-env.sh; do
      sed -e 's/hadoop01/@NN@/g;s/hadoop02/@SNN@/g;s/hadoop03/@RM@/g' \
          -e "s/@NN@/$master/g;s/@SNN@/$second/g;s/@RM@/$third/g" "$f" > "runtime/${f##*/}"
    done
    printf '%s\n' "${nodes[@]}" >runtime/workers
    for n in "${nodes[@]}"; do node "$n" 'mkdir -p /data/{tmp,logs,pid,blocks,yarn,checkpoint}'; done
    node "$master" 'if test -f /data/name/current/VERSION; then cat /data/name/current/VERSION; elif ! test -e /data/name; then hdfs namenode -format -nonInteractive; else echo "Check /data/name manually"; exit 1; fi'
    ;;
  run) shift; node "$@" ;;
  start)
    launch() {
      node "$1" "if $2 --daemon status $3 >/dev/null 2>&1; then echo $1:$3-running; else $2 --daemon start $3; fi"
    }
    node "$master" 'test -f /data/name/current/VERSION'
    launch "$master" hdfs namenode
    launch "$third" yarn resourcemanager
    for n in "${nodes[@]}"; do launch "$n" hdfs datanode; done
    for n in "${nodes[@]}"; do launch "$n" yarn nodemanager; done
    launch "$second" hdfs secondarynamenode
    ;;
  *) echo "usage: bash scripts/ctl.sh deploy|start|run HOST COMMAND"; exit 2;;
esac
