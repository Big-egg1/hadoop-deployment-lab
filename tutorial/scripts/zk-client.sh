#!/bin/bash
set -euo pipefail
source /work/runtime/hadoop-env.sh
cd /data/logs
hostname
date -u
path=/course-$(date +%s)
{
  echo 'ls /'
  echo "create $path before"
  echo "get $path watch"
  echo "set $path after"
  sleep 3
  echo "get $path"
  echo 'ls /hadoop-ha/hdfs-cluster'
  echo 'ls /yarn-leader-election'
  echo quit
} | zkCli.sh -server localhost:2181
