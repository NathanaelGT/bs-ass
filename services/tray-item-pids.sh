#!/usr/bin/env bash
set -uo pipefail

target=${1:-}
[[ -n $target ]] || exit 0

watcher=org.kde.StatusNotifierWatcher
reply=$(busctl --user call "$watcher" /StatusNotifierWatcher \
  org.freedesktop.DBus.Properties Get ss "$watcher" \
  RegisteredStatusNotifierItems 2>/dev/null) || exit 0

services=()
paths=()
match_service=""
rest=$reply
while [[ $rest =~ \"([^\"]+)\" ]]; do
  entry=${BASH_REMATCH[1]}
  rest=${rest#*\"$entry\"}
  service=${entry%%/*}
  path=/${entry#*/}
  if [[ ${path##*/} == "$target" ]]; then
    match_service=$service
    break
  fi
  services+=("$service")
  paths+=("$path")
done

if [[ -z $match_service ]]; then
  for i in "${!services[@]}"; do
    service=${services[$i]}
    path=${paths[$i]}
    out=$(busctl --user call "$service" "$path" \
      org.freedesktop.DBus.Properties Get ss org.kde.StatusNotifierItem Id \
      2>/dev/null) || continue
    id=${out#*\"}
    id=${id%\"*}
    if [[ $id == "$target" ]]; then
      match_service=$service
      break
    fi
  done
fi
[[ -n $match_service ]] || exit 0

if [[ $match_service =~ ^org\.freedesktop\.StatusNotifierItem-([0-9]+)-[0-9]+$ ]]; then
  owner=${BASH_REMATCH[1]}
else
  out=$(busctl --user call org.freedesktop.DBus /org/freedesktop/DBus \
    org.freedesktop.DBus GetConnectionUnixProcessID s "$match_service" \
    2>/dev/null) || exit 0
  owner=${out##* }
fi
[[ $owner =~ ^[0-9]+$ ]] || exit 0

printf '%s\n' "$owner"
declare -A seen=([$owner]=1)
queue=("$owner")
while ((${#queue[@]})); do
  pid=${queue[0]}
  queue=("${queue[@]:1}")
  for task in /proc/"$pid"/task/*/children; do
    [[ -r $task ]] || continue
    read -r -a kids <"$task"
    for kid in "${kids[@]}"; do
      [[ -n ${seen[$kid]:-} ]] && continue
      seen[$kid]=1
      printf '%s\n' "$kid"
      queue+=("$kid")
    done
  done
done
