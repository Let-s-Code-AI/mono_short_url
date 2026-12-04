#!/usr/bin/env bash

set -euo pipefail

readonly REQUIRED_COMMANDS=(date uptime free df ps awk wc)
readonly LOG_FILE="./monitor_opencode.log"

for command_name in "${REQUIRED_COMMANDS[@]}"; do
    if ! command -v "$command_name" >/dev/null 2>&1; then
        printf 'Brak wymaganej komendy: %s\n' "$command_name" >&2
        exit 2
    fi
done

timestamp=$(date -Iseconds)
uptime_value=$(uptime -p)
load_average=$(awk '{ print $1 "/" $2 "/" $3 }' /proc/loadavg)
ram_mb=$(free -m | awk 'NR == 2 { print $3 "/" $2 }')
root_usage=$(df -P -h -- / | awk 'NR == 2 { print $5 }')
var_usage=$(df -P -h -- /var | awk 'NR == 2 { print $5 }')
top_rss=$(ps -eo pid=,comm=,rss= --sort=-rss | awk '
    NR <= 5 {
        separator = NR == 1 ? "" : ";"
        result = result separator $1 ":" $2 ":" $3 "KB"
    }
    END { print result }
')

docker_containers="N/A"
if command -v docker >/dev/null 2>&1; then
    docker_containers=$(docker ps -q | wc -l)
fi

printf 'DATE=%q UPTIME=%q LOAD_AVG=%q RAM_MB=%q DISK_ROOT=%q DISK_VAR=%q TOP_RSS=%q DOCKER_RUNNING=%q\n' \
    "$timestamp" "$uptime_value" "$load_average" "$ram_mb" "$root_usage" "$var_usage" \
    "$top_rss" "$docker_containers" >>"$LOG_FILE"

root_percent=${root_usage%%%}
var_percent=${var_usage%%%}
if ((root_percent > 85 || var_percent > 85)); then
    printf '[ALERT] Zajętość dysku przekracza 85%%: /=%s, /var=%s\n' \
        "$root_usage" "$var_usage" >&2
    exit 1
fi
