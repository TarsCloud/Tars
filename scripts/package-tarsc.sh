#!/usr/bin/env bash
# Stage developer source trees from the checked-out revisions and a trusted local release.
set -euo pipefail
[[ $# == 2 ]] || { echo "usage: $0 DIST NEW_OUTPUT_DIRECTORY" >&2; exit 2; }
root=$(cd "$(dirname "$0")/.." && pwd)
dist=$(cd "$1" && pwd)
source "$root/scripts/tarsc-compat.sh"
source "$root/scripts/tarsc-projects.sh"
verify_compat "$dist"
out=$2
[[ ! -e "$out" && ! -L "$out" ]] || { echo "Expected a fresh destination" >&2; exit 1; }
work=$(mktemp -d "$(dirname "$out")/.tarsc-stage.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
export TARSC_OFFLINE=1
# Ship one copy of each offline ZIP separately from the language packages.
(cd "$dist" && if command -v sha256sum >/dev/null; then sha256sum -c checksums.txt; else shasum -a 256 -c checksums.txt; fi)
stage_tarsc "$dist" "$work/assets"
while read -r digest name; do
    [[ "$name" =~ ^tarsc-v[A-Za-z0-9.-]+[.]zip$ ]] || exit 1
    cp "$dist/$name" "$work/assets/"
done < "$dist/checksums.txt"
cp "$dist/checksums.txt" "$work/assets/"
if [[ -f "$dist/tarsc.lock.sig" ]]; then cp "$dist/tarsc.lock.sig" "$work/assets/"; fi

# Never copy arbitrary untracked files or local credentials into release trees.
copy_tree() {
    local src="$root/$1" dest="$work/$2"
    shift 2
    local exclusions=(':(exclude)protoc' ':(exclude)tarscpp' ':(exclude)tarsc-sdk' ':(exclude)rpc/proxy/tarsc-sdk')
    if [[ "$src" == "$root/cpp" ]]; then
        exclusions+=(':(exclude)unit-test/rpc/test_wup*.cpp' ':(exclude)tools/tars2*' ':(exclude)tools/tarsmerge' ':(exclude)tools/tarsparse' ':(exclude)tools/tarsgrammar'
                    ':(exclude)tools/pb2tarscpp' ':(exclude)tools/tarsc-compat.*')
    elif [[ "$src" == "$root/python" ]]; then
        exclusions+=(':(exclude)lib/python/tars/codec/wup.py')
    fi
    mkdir -p "$dest"
    { git -C "$src" ls-files -z -- "${exclusions[@]}" ':(exclude)tools/protoc' ':(exclude)tools/tarsc-bin' \
        ':(exclude)src/tars2python/*.cpp' ':(exclude)src/tars2python/*.h'; for file in "$@"; do printf '%s\0' "$file"; done; } |
        rsync -a --from0 --files-from=- "$src/" "$dest/"
}
copy_tree cpp cpp cmake/CheckTarsc.cmake unit-test/rpc/test_tup{,_trans}.cpp servant/makefile/tars-compiler.cmake tools/tarsc.md tools/tarsc.zh.md
for file in "${compat_files[@]}"; do
    cp "$dist/$file" "$work/cpp/tools/$file"
done
copy_tree cpp/servant/protocol cpp/servant/protocol
copy_tree framework framework
copy_tree python python unit-test/test_{hello,tup}_codec.py lib/python/tars/compiler.py lib/python/tars/codec/tup.py
copy_tree java java docs/tarsc.md docs-en/tarsc.md interop/kotlin/{HelloSmoke.kt,hello.tars,run.sh}
copy_tree rust rust examples/interop/compiler.rs
copy_tree nodejs/nodetools-cli nodetools-cli templates/{javascript,typescript}/tars/generate.cjs
copy_tree php/tars2php tars2php src/tarsc.php
copy_tree web web
for project in framework python; do
    cp -R "$work/cpp" "$work/$project/tarscpp"
done
for project in cpp framework/tarscpp python/tarscpp java rust nodetools-cli tars2php web/rpc/proxy; do
    stage_tarsc "$dist" "$work/$project"
done
go run "$root/go/tars/tools/tars2go/release/stage.go" "$dist" "$work/tars2go"
stage_tarsc "$dist" "$work/tars2go"
cp "$root/go/TARSC.md" "$root/go/TARSC.zh.md" "$root/go/LICENSE" "$work/tars2go/"
for project in cpp framework python java rust nodetools-cli tars2php web tars2go; do
    if find "$work/$project" \( -name tarsc-sdk -o -name tarsc -o -name tarsc.exe -o -name 'linux-*.bin' -o -name 'darwin-*.bin' -o -name 'windows-*.bin' \) -print | grep .; then
        echo "Unexpected compiler in $project" >&2
        exit 1
    fi
    COPYFILE_DISABLE=1 tar -C "$work" -czf "$work/$project-dev.tar.gz" "$project"
    rm -rf "$work/$project"
done
(
    cd "$work"
    if command -v sha256sum >/dev/null; then
        sha256sum *.tar.gz assets/*.* assets/scripts/*
    else
        shasum -a 256 *.tar.gz assets/*.* assets/scripts/*
    fi > SHA256SUMS
)
mv "$work" "$out"
trap - EXIT
