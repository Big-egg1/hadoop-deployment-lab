mapfile -t nodes < <(awk 'NF==2 {print $2}' conf/hosts)
mapfile -t ips < <(awk 'NF==2 {print $1}' conf/hosts)
awk 'NF != 2 || ++a[$1]>1 || ++b[$2]>1 {exit 2}
     END {if(NR!=3) exit 2}' conf/hosts
gateway=${ips[0]%.*}.1
for i in 0 1 2; do
  [[ ${nodes[i]} =~ ^[a-z][a-z0-9-]{0,14}$ && ${ips[i]} =~ ^(10\.[0-9]{1,3}|192\.168)\.[0-9]{1,3}\.[0-9]{1,3}$ && ${ips[i]%.*}.1 == "$gateway" ]] || exit 2
  IFS=. read -r _ a b c <<< "${ips[i]}"
  (( 10#$a <= 255 && 10#$b <= 255 && 10#$c >= 2 && 10#$c <= 254 )) || exit 2
done
master=${nodes[0]}
second=${nodes[1]}
third=${nodes[2]}
