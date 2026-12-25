# Shared by the local release scripts. The archive is only for C++ SDKs.
compat_projects=(cpp framework/tarscpp python/tarscpp)
compat_files=(tarsc-compat.tar.gz tarsc-compat.sha256)
verify_compat() (
    cd "$1"
    if command -v sha256sum >/dev/null; then
        digest=$(sha256sum tarsc-compat.tar.gz)
    else
        digest=$(shasum -a 256 tarsc-compat.tar.gz)
    fi
    [[ $digest == "$(cat tarsc-compat.sha256)" ]] || {
        echo "Invalid compatibility archive in $PWD" >&2
        exit 1
    }
)

# Prefer the matching local candidate when dist also contains an older build.
tarsc_local_assets() {
    local lock
    for lock in protoc/dist/tarsc.lock protoc/dist/v*/tarsc.lock; do
        if [[ -f "$lock" ]] && cmp -s cpp/tarsc.lock "$lock"; then
            printf '%s\n' "${lock%/*}"
            return
        fi
    done
    printf '%s\n' protoc/dist
}
