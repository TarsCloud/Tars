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
