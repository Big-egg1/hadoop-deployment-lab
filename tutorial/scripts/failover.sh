#!/bin/bash
# Only on the disposable three-node guest, after both daemons are healthy.
set -euo pipefail
source /work/scripts/state.sh
svc=${1:?namenode or resourcemanager}
case "$svc" in
 namenode) tool=hdfs; class=org.apache.hadoop.hdfs.server.namenode.NameNode ;;
 resourcemanager) tool=yarn; class=org.apache.hadoop.yarn.server.resourcemanager.ResourceManager ;;
 *) exit 2;;
esac
ctl() { bash scripts/ctl.sh run "$@"; }
recover() { ctl "$old" "hostname; $tool --daemon status $svc || $tool --daemon start $svc"; }
await_role() {
  for i in {1..70}; do
    if [[ $(role "$svc" "$1" 2>/dev/null) == "$2" ]]; then return; fi
    sleep 3
  done
  return 1
}
snapshot
old=$master; new=$second
if [[ $(role "$svc" "$second") == active ]]; then old=$second; new=$master; fi
[[ $(role "$svc" "$old") == active && $(role "$svc" "$new") == standby ]]
[[ $(hostname) == lab && -d /nodes/$old/data ]]
echo "BEFORE $old active -> $new standby"
set -x
trap recover EXIT
ctl "$old" "set -e; hostname; date -u; pid=\$(cat /data/pid/hadoop-hadoop-$svc.pid); test \"\$pid\" -gt 1; grep -aq '$class' /proc/\$pid/cmdline; echo $svc PID=\$pid; kill -KILL \"\$pid\""
set +x
await_role "$new" active
echo "AUTOMATIC $new active"
snapshot
set -x
recover
trap - EXIT
set +x
await_role "$old" standby
[[ $(role "$svc" "$new") == active ]]
snapshot
echo "PASS $svc $old standby $new active"
