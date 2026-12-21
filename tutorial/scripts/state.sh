#!/bin/bash
set -euo pipefail
cd /work
source scripts/hosts.sh
role() {
  local url
  if [[ $1 = namenode ]]; then
    url="http://$2:9870/jmx?qry=Hadoop:service=NameNode,name=NameNodeStatus"
  else
    url="http://$2:8088/ws/v1/cluster/info"
  fi
  curl -fsS --max-time 12 "$url" | sed -nE 's/.*"(State|haState)" *: *"([a-zA-Z]+)".*/\2/p' | tr '[:upper:]' '[:lower:]'
}
snapshot() {
  local n svc
  date -u
  for n in "$master" "$second"; do
    for svc in namenode resourcemanager; do
      printf '%s %s %s\n' "$n" "$svc" "$(role "$svc" "$n" || echo unavailable)"
    done
  done
}
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then snapshot; fi
