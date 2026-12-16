#!/usr/bin/env bash
# Refresh offline snapshots only when they still match the trusted previous build.
set -euo pipefail
[[ $# == 2 ]] || { echo "usage: $0 PREVIOUS_DIST NEW_DIST" >&2; exit 2; }
old=$(cd "$1" && pwd)
new=$(cd "$2" && pwd)
cd "$(dirname "$0")/.."
source scripts/tarsc-compat.sh
verify_compat "$old"
verify_compat "$new"
for project in "${compat_projects[@]}"; do
    for file in "${compat_files[@]}"; do
        cmp "$old/$file" "$project/tools/$file"
    done
done
root=$PWD
source scripts/tarsc-projects.sh
# Check all old pins before changing any project.
for project in "${tarsc_projects[@]}"; do
    cmp "$old/tarsc.lock" "$project/tarsc.lock"
done
for project in "${tarsc_projects[@]}"; do
    stage_tarsc "$new" "$project"
done
for project in "${compat_projects[@]}"; do
    for file in "${compat_files[@]}"; do
        cp "$new/$file" "$project/tools/$file"
    done
done
