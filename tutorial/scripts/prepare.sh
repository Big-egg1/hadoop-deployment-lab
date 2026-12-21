#!/bin/bash
set -euo pipefail
cd /work
test -d /opt/installs/zookeeper3.4.6 || exit 2
source scripts/hosts.sh
bash scripts/nodes.sh
mkdir -p runtime
cp -r /opt/hadoop/etc/hadoop/. runtime/
for f in conf/*-site.xml conf/hadoop-env.sh conf/zoo.cfg; do
  sed -e 's/hadoop11/@A@/g;s/hadoop12/@B@/g;s/hadoop13/@C@/g' \
      -e "s/@A@/$master/g;s/@B@/$second/g;s/@C@/$third/g" "$f" >"runtime/${f##*/}"
done
cp runtime/zoo.cfg /opt/installs/zookeeper3.4.6/conf/zoo.cfg
printf '%s\n' "${nodes[@]}" >runtime/workers
for i in 0 1 2; do
  n=${nodes[i]}
  bash scripts/ctl.sh run "$n" "set -e; hostname; mkdir -p /data/{logs,pid,yarn}; java -version; echo $((11+i)) >\$ZOOKEEPER_HOME/data/myid; cat \$ZOOKEEPER_HOME/data/myid; cd /data/logs; zkServer.sh start"
done
