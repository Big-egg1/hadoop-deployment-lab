#!/bin/bash
set -euo pipefail
cd /work
source scripts/hosts.sh
for n in "${nodes[@]}"; do
  echo "lab $ bash scripts/ctl.sh run $n 'hostname; cd runtime; sha256sum *-site.xml hadoop-env.sh workers'"
  bash scripts/ctl.sh run "$n" 'hostname; cd runtime; sha256sum *-site.xml hadoop-env.sh workers'
done
echo "lab $ bash scripts/ctl.sh run $master 'hostname; cd runtime; cat workers hadoop-env.sh core-site.xml hdfs-site.xml mapred-site.xml yarn-site.xml'"
bash scripts/ctl.sh run "$master" 'hostname; cd runtime; cat workers hadoop-env.sh core-site.xml hdfs-site.xml mapred-site.xml yarn-site.xml'
