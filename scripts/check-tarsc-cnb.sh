#!/usr/bin/env bash
# Opt-in network smoke test. Each SDK must install into its own empty cache.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/tarsc-projects.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
unset TARSC_ASSETS_DIR TARSC_AUTO_INSTALL TARSC_MIRROR TARSC_OFFLINE TARSC_BIN TARSC_EXECUTABLE
for project in "${tarsc_projects[@]}"; do
    case "$project" in
        cpp|*/tarscpp) lang=cpp ;;
        go/*) lang=go ;;
        php/*) lang=php ;;
        nodejs/*|web/*) lang=node ;;
        java|rust) lang=$project ;;
        *) echo "Unknown SDK: $project" >&2; exit 1 ;;
    esac
    export TARSC_CACHE_DIR="$tmp/$project/cache"
    installer="$project/scripts/install-tarsc.sh"
    tool=$(sh "$installer" --ensure)
    [[ "$tool" == "$TARSC_CACHE_DIR/"* ]] || { echo "Remove tarsc from PATH to test downloads" >&2; exit 1; }
    export TARSC_OFFLINE=1
    test "$(sh "$installer" --resolve)" = "$tool"
    out="$tmp/$project/gen"
    mkdir -p "$out"
    "$tool" "--${lang}_out=$out" protoc/hello.tars
    test -n "$(find "$out" -type f -print -quit)"
    if [[ "$lang" == cpp ]]; then cmake -P "$project/cmake/CheckTarsc.cmake"; fi
    unset TARSC_OFFLINE
    echo "PASS $project ($lang)"
done
