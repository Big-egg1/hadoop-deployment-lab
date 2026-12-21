#!/bin/bash
# Run only in the dedicated lab guest, as root.
set -euo pipefail
cd /work
source scripts/hosts.sh
mkdir -p /nodes /run/netns
if ! ip link show labbr >/dev/null 2>&1; then
  ip link add labbr type bridge
  ip addr add "$gateway/24" dev labbr
  ip link set labbr up
fi
mkdir -p /root/.ssh
test -f /root/.ssh/lab || ssh-keygen -t ed25519 -q -N '' -f /root/.ssh/lab
echo '127.0.0.1 localhost lab' >/etc/hosts
cat conf/hosts >>/etc/hosts
: > /root/.ssh/cluster_hosts
for i in 0 1 2; do
  n=${nodes[i]}
  dir=/nodes/$n
  mkdir -p "$dir"/{data,tmp,home,ssh}
  chmod 1777 "$dir/tmp"
  chown hadoop:hadoop "$dir/data" "$dir/home"
  if ! test -e "$dir/ssh/host"; then
    ssh-keygen -t ed25519 -q -N '' -f "$dir/ssh/host"
  fi
  echo "$n $(cat "$dir/ssh/host.pub")" >> /root/.ssh/cluster_hosts
  if ! ip netns list | grep -qw "$n"; then
    ip netns add "$n"
    ip link add "v$i" type veth peer name "p$i"
    ip link set "v$i" master labbr
    ip link set "v$i" up
    ip link set "p$i" netns "$n"
    ip -n "$n" link set lo up
    ip -n "$n" addr add "${ips[i]}/24" dev "p$i"
    ip -n "$n" link set "p$i" up
  fi
  mkdir -p "$dir/home/.ssh"
  cp /root/.ssh/lab.pub "$dir/home/.ssh/authorized_keys"
  chmod 700 "$dir/home/.ssh"
  chown -R hadoop:hadoop "$dir/home/.ssh"
  if ! ip netns pids "$n" | grep -q .; then
    nohup ip netns exec "$n" unshare --mount --uts --pid --fork --mount-proc /bin/bash -ec '
      hostname "$1"
      mount --bind "$2/tmp" /tmp
      mount --bind "$2/data" /data
      mount --bind "$2/home" /home/hadoop
      if test -e /opt/installs/hadoop3.1.4; then
        for d in hadoop3.1.4 zookeeper3.4.6 journalnode; do
          mkdir -p "/opt/installs/$d/data" "/data/$d"
          chown hadoop:hadoop "/data/$d"
          mount --bind "/data/$d" "/opt/installs/$d/data"
        done
      fi
      /usr/sbin/sshd -e -h "$2/ssh/host" -o PidFile="$2/ssh/pid" -o PasswordAuthentication=no -o AllowUsers=hadoop
      # As PID 1, bash also reaps orphaned daemon processes.
      while :; do sleep 300 & wait "$!" || true; done
    ' _ "$n" "$dir" >"$dir/boot.log" 2>&1 </dev/null &
  fi
done
cp /root/.ssh/lab "/nodes/${nodes[0]}/home/.ssh/id_ed25519"
cp /root/.ssh/cluster_hosts "/nodes/${nodes[0]}/home/.ssh/known_hosts"
chown -R hadoop:hadoop "/nodes/${nodes[0]}/home/.ssh"
if test -e /opt/installs/hadoop3.1.4; then
  cp /root/.ssh/lab "/nodes/$second/home/.ssh/id_ed25519"
  cp /root/.ssh/cluster_hosts "/nodes/$second/home/.ssh/known_hosts"
  chown -R hadoop:hadoop "/nodes/$second/home/.ssh"
fi
sleep 2
for n in "${nodes[@]}"; do
  ssh -i /root/.ssh/lab -o UserKnownHostsFile=/root/.ssh/cluster_hosts -o BatchMode=yes hadoop@"$n" 'hostname; ip -br addr; date -u'
done
