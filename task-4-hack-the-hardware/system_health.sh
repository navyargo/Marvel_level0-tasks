#!/bin/bash
# system_health.sh - prints a short system health report and saves a copy
# Usage: ./system_health.sh [report_file]

report="${1:-health_report.txt}"
me="$(id -un)"

# Unique (core, socket) pairs = physical cores. nproc = logical CPUs (threads).
physical_cores=$(lscpu -p=Core,Socket | grep -v '^#' | sort -u | wc -l)
logical_cpus=$(nproc)

# /proc/meminfo reports values in kB; divide by 1024 for MB.
mem_total=$(awk '/^MemTotal:/ {print int($2/1024)}' /proc/meminfo)
mem_avail=$(awk '/^MemAvailable:/ {print int($2/1024)}' /proc/meminfo)
mem_used=$((mem_total - mem_avail))
mem_percent=$((mem_used * 100 / mem_total))

# First field of /proc/uptime is seconds since boot.
up=$(awk '{s=int($1); printf "%dd %dh %dm", s/86400, (s%86400)/3600, (s%3600)/60}' /proc/uptime)

{
    echo "========== SYSTEM HEALTH REPORT =========="
    echo "Date           : $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Kernel         : $(uname -r)"
    echo "Uptime         : $up"
    echo "Physical cores : $physical_cores"
    echo "Logical CPUs   : $logical_cpus"
    echo "Memory used    : ${mem_used} MB of ${mem_total} MB (${mem_percent}%)"
    echo
    echo "Top processes for $me (by memory)"
    ps -u "$me" -o pid,%cpu,%mem,rss,comm --sort=-rss | head -n 11
} | tee "$report"
