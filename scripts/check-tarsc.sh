#!/usr/bin/env bash
# Verify that removing local build outputs and ignored files cannot break SDK lookup.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/tarsc-compat.sh
dist=${1:-$(tarsc_local_assets)}
verify_compat "$dist"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export TARSC_OFFLINE=1 TARSC_CACHE_DIR="$tmp/cache" GOPROXY=off GOWORK=off
unset TARSC_EXECUTABLE TARSC_BIN TARSC_ASSETS_DIR TARSC_AUTO_INSTALL
source scripts/tarsc-projects.sh
for path in protoc/compat/cpp/{tarsparse,tarsgrammar,tars2case,tars2python,tars2php,tars2android,tars2c,tars2cs,tars2oc} java/tools/{protoc,tarsc-bin} rust/protoc go/tars/tools/tars2go/{ast,gencode,lexer,options,parse,token,utils,version} \
    {cpp,framework/tarscpp,python/tarscpp}/tools/{tars2cpp,tars2node,tarsmerge,tars2c,tars2cs,tars2oc,tars2android,tars2python,tars2php,tars2case,pb2tarscpp,tarsparse,tarsgrammar} python/src/tars2python/{main.cpp,tars2python.cpp,tars2python.h}; do
    [[ ! -e "$path" ]] || { echo "Retired implementation found at $path" >&2; exit 1; }
done
if grep -q 'class FileConverter' php/tars2php/src/tars2php.php; then exit 1; fi
# Synthetic clean exports use a temporary index and isolated object directory.
export_clean() (
    local repo=$1
    shift
    mkdir -p "$tmp/objects" "$tmp/export/$repo"
    export GIT_INDEX_FILE="$tmp/index" GIT_OBJECT_DIRECTORY="$tmp/objects"
    git -C "$repo" read-tree --empty
    git -C "$repo" add -- "$@"
    git -C "$repo" checkout-index --all --prefix="$tmp/export/$repo/"
)
(cd protoc && go run ./cmd/package --compat-only "$tmp")
for project in "${compat_projects[@]}"; do
    export_clean "$project" tools/tarsc-compat.{tar.gz,sha256}
    for file in "${compat_files[@]}"; do
        cmp "$tmp/$file" "$dist/$file"
        cmp "$dist/$file" "$tmp/export/$project/tools/$file"
    done
done
for project in "${tarsc_projects[@]}"; do
    [[ ! -e "$project/tarsc-sdk" ]] || { echo "Unexpected embedded SDK in $project"; exit 1; }
    cmp "$dist/tarsc.lock" "$project/tarsc.lock"
    for file in install-tarsc.sh install-tarsc.ps1; do
        cmp "protoc/scripts/$file" "$project/scripts/$file"
    done
done
module=go/tars/tools/tars2go
if compgen -G "$module/*.bin" >/dev/null; then echo 'Embedded compiler in tars2go'; exit 1; fi
go run "$module/release/stage.go" "$dist" "$tmp/launcher"
(cd "$tmp/launcher" && go build -o "$tmp/tars2go" .)
export TARSC_MIRROR=file:///nonexistent
if sh cpp/scripts/install-tarsc.sh --resolve 2>"$tmp/error"; then exit 1; fi
grep 'install-tarsc.sh' "$tmp/error"
if "$tmp/tars2go" --version 2>"$tmp/go-error"; then exit 1; fi
grep -F 'tars2go --install-tarsc --assets' "$tmp/go-error"
export TARSC_ASSETS_DIR="$dist"
"$tmp/tars2go" --version
tool=$(sh cpp/scripts/install-tarsc.sh --resolve)
for project in "${tarsc_projects[@]}"; do
    test "$(TARSC_AUTO_INSTALL=0 sh "$project/scripts/install-tarsc.sh" --ensure)" = "$tool"
done
test "$(sh java/scripts/install-tarsc.sh)" = "$tool"
cmake -P cpp/cmake/CheckTarsc.cmake
python3 python/lib/python/tars/compiler.py --version
python3 protoc/test/compat/test_bootstrap.py "$dist"
