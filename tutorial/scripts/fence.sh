#!/bin/bash
# SSH to the previous NameNode. Refuse success unless its service port is closed.
set -eu
cd /work
source scripts/hosts.sh
[[ $target_host = "$master" || $target_host = "$second" ]] || exit 2
[[ $target_port = 8020 && $target_host != "$(hostname)" ]] || exit 2
exec ssh -o BatchMode=yes -o ConnectTimeout=10 "$target_host" 'bash -s' <<'REMOTE'
set -eu
pidfile=/data/pid/hadoop-hadoop-namenode.pid
if fuser -n tcp 8020 2>/dev/null | grep -q '[0-9]'; then
  pid=$(cat "$pidfile")
  [[ $pid =~ ^[1-9][0-9]*$ ]]
  grep -aq 'org.apache.hadoop.hdfs.server.namenode.NameNode' "/proc/$pid/cmdline"
  fuser -n tcp 8020 2>/dev/null | grep -qw "$pid"
  kill -TERM "$pid"
fi
for i in {1..20}; do
  if ! timeout 3 bash -c 'exec 3<>/dev/tcp/$(hostname)/8020' 2>/dev/null; then
    ! fuser -n tcp 8020 >/dev/null 2>&1 && exit 0
  fi
  sleep 1
done
exit 1
REMOTE
