mapfile -t nodes < <(awk 'NF==2 {print $2}' conf/hosts)
mapfile -t ips < <(awk 'NF==2 {print $1}' conf/hosts)
[[ ${#nodes[@]} == 3 && $(sort -u conf/hosts | wc -l) == 3 ]] || exit 2
gateway=${ips[0]%.*}.1
master=${nodes[0]}
second=${nodes[1]}
third=${nodes[2]}
