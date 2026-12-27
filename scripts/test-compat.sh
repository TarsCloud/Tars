#!/usr/bin/env bash
# Run on macOS/Linux with a local checkout of the SDKs and their test dependencies.
set -euo pipefail
cd "$(dirname "$0")/.."
usage() {
    echo 'Usage: scripts/test-compat.sh install|cpp|java|go|rust|python|nodejs|php|framework|tup|legacy|interop|protocols|android|csharp|linux-x86_64|all [release-assets]'
}
case ${1:-} in
    all) groups="install cpp java go rust python nodejs php framework tup legacy interop" ;;
    install|cpp|java|go|rust|python|nodejs|php|framework|tup|legacy|interop|protocols|android|csharp|linux-x86_64) groups=$1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac
[ "$#" -le 2 ] || { usage >&2; exit 2; }
source scripts/tarsc-compat.sh
assets=${2:-${TARSC_ASSETS:-$(tarsc_local_assets)}}
if [ -d "$assets" ]; then assets=$(cd "$assets" && pwd); fi
work=$(mktemp -d "${TMPDIR:-/tmp}/tars-compat.XXXXXXXX")
echo "Results: $work"
export GOWORK=off TARSC_REFERENCE_ROOT="$PWD" PYTHONDONTWRITEBYTECODE=1
unset PYTHONOPTIMIZE
jobs=${JOBS:-4}
tests=protoc/test/compat
current_flags=(-DCMAKE_DISABLE_FIND_PACKAGE_FLEX=ON -DCMAKE_DISABLE_FIND_PACKAGE_BISON=ON)
common=(-DONLY_LIB=ON -DTARS_SSL=OFF -DTARS_MYSQL=OFF -DTARS_GZIP=OFF -DCMAKE_BUILD_TYPE=Release)
export TARSCPP_DIR="$work/current/cpp"
unset TARSCPP_INSTALL
old="$work/old/cpp"
export LEGACY_TARS2CPP="$old/build/bin/tars2cpp" TARS2CPP_REFERENCE="$old/build/bin/tars2cpp"

extract() {
    mkdir -p "$3"
    git -C "$1" archive "$2" | tar -x -C "$3"
}
cpp_source() {
    local repo rev
    for repo in cpp cpp/servant/protocol; do
        rev=HEAD
        if [ "$1" = old ]; then
            rev=$(awk -v repo="$repo" '$1 == repo {print $3}' "$tests/runtimes.lock")
            test -n "$rev"
        fi
        extract "$repo" "$rev" "$work/$1/$repo"
    done
    if [ -n "${TARS_GTEST_ARCHIVE:-}" ]; then
        mkdir -p "$work/$1/cpp/download"
        cp "$TARS_GTEST_ARCHIVE" "$work/$1/cpp/download/gtest.fixed-1.10.0.tar.gz"
    fi
}
old_cpp() {
    if [ ! -f "$old/.ready" ]; then
        cpp_source old
        cmake -S "$old" -B "$old/build" "${common[@]}"
        cmake --build "$old/build" --parallel "$jobs" --target tarsservant tars2cpp tars2c tars2node tars2case
        touch "$old/.ready"
    fi
}
current_cpp() {
    if [ ! -f "$TARSCPP_DIR/.ready" ]; then
        cpp_source current
        cmake -S "$TARSCPP_DIR" -B "$TARSCPP_DIR/build" "${common[@]}" "${current_flags[@]}"
        cmake --build "$TARSCPP_DIR/build" --parallel "$jobs"
        touch "$TARSCPP_DIR/.ready"
    fi
}
sdk() {
    local build="$TARSCPP_DIR/build"
    if [ "$1" = ON ]; then
        cpp_source shared
        build="$work/shared/cpp/build"
        cmake -S "$work/shared/cpp" -B "$build" "${common[@]}" "${current_flags[@]}" -DTARS_STD_SHARED_PTR=ON
        cmake --build "$build" --parallel "$jobs"
    fi
    local dest="$work/stage-$1"
    DESTDIR="$dest" cmake --install "$build"
    if [ -n "$(find "$dest" -iname '*tarsparse*' -print -quit)" ]; then
        echo "Unexpected parser library or headers installed" >&2
        return 1
    fi
    local prefix
    prefix="$dest$(sed -n 's/^CMAKE_INSTALL_PREFIX:[^=]*=//p' "$build/CMakeCache.txt")"
    cmp "$prefix/tools/tars2case" "$TARSC_EXECUTABLE"
    "$prefix/tools/tars2case" --web --dir="$dest/cases" "$tests/p6/Sample.tars"
    test -s "$dest/cases/Echo.json"
    TARSCPP_INSTALL="$prefix" bash "$tests/test_cpp_sdk.sh"
}
java_runtime() {
    export TARSJAVA_DIR="$work/current/java"
    if [ ! -f "$TARSJAVA_DIR/.ready" ]; then
        extract java HEAD "$TARSJAVA_DIR"
        (cd "$TARSJAVA_DIR" && ./gradlew --offline :examples:tars-native-server:installDist)
        touch "$TARSJAVA_DIR/.ready"
    fi
}
verify() {
    if [ "$1" = php ] && [ -n "${TARS_PHP_IMAGE:-}" ]; then
        extract php/tars2php 578fdba9578883665a5e15ce6d7a2c18efc3a37d "$work/legacy-php"
        docker run --rm --network=none -w /repo \
            -v "$PWD/php:/repo/php:ro" -v "$PWD/protoc/test:/repo/protoc/test:ro" \
            -v "$PWD/scripts/compat:/repo/scripts/compat:ro" \
            -v "$work/legacy-php:/legacy:ro" -v "$assets:/assets:ro" \
            "$TARS_PHP_IMAGE" bash scripts/compat/php-linux.sh
        return
    fi
    if [ "$1" = install ]; then
        (cd protoc && go test ./...)
        bash scripts/check-tarsc.sh "$assets"
        return
    fi
    if [ -f "$assets/tarsc.lock" ]; then
        unset TARSC_EXECUTABLE TARSC_BIN
        export TARSC_CACHE_DIR="$work/cache"
        TARSC_EXECUTABLE=$(sh scripts/install-tarsc.sh --assets "$assets")
    else
        TARSC_EXECUTABLE=$(sh scripts/install-tarsc.sh --resolve)
    fi
    export TARSC_EXECUTABLE TARSC_OFFLINE=1 P7_MIXED=1
    "$TARSC_EXECUTABLE" --version
    case "$1" in
        linux-x86_64)
            [ "$(uname -sm)" = "Linux x86_64" ] || { echo "Requires Linux x86_64" >&2; return 1; }
            EXPECTED_HOST=linux-amd64 python3 "$tests/test_distribution.py" "$assets"
            python3 "$tests/test_bootstrap.py" "$assets"
            bash scripts/compat/bytes.sh
            current_cpp
            sdk OFF ;;
        csharp)
            bash "$tests/p6/run.sh" cs-tup ;;
        cpp)
            current_cpp
            old_cpp
            bash "$tests/test_cpp.sh"
            python3 "$tests/test_mixed.py" --language cpp
            sdk OFF
            sdk ON ;;
        java|rust)
            python3 "$tests/test_sdk_defaults.py" "$assets" --language "$1"
            if [ "$1" = java ]; then java_runtime; fi
            python3 "$tests/test_mixed.py" --language "$1" ;;
        go|python)
            if [ "$1" = python ] && [ -z "${LEGACY_TARS2PY:-}" ]; then
                old_cpp
                local src="$work/old/python"
                extract python a2eabcc91648acc29cd8e452ff10530c15727b53:src/tars2python "$src"
                local libs=(-ltarsparse -ltarsutil -lpthread -ldl)
                if [ "$(uname -s)" = Darwin ]; then libs+=(-liconv); fi
                export LEGACY_TARS2PY="$src/tars2py"
                "${CXX:-c++}" -std=c++17 -fsigned-char -Wno-deprecated-declarations \
                    -I"$old/tools" -I"$old/util/include" -I"$old/servant" "$src"/*.cpp \
                    -L"$old/build/lib" "${libs[@]}" -o "$LEGACY_TARS2PY"
            fi
            python3 "$tests/test_go_python.py" --language "$1" ;;
        nodejs)
            if [ -z "${LEGACY_TARS2NODE:-}" ]; then
                old_cpp
                export LEGACY_TARS2NODE="$old/build/bin/tars2node"
            fi
            bash scripts/compat/node.sh "$work/node" ;;
        php)
            php php/tars-client/tests/push_connection.php
            php php/tars-client/tests/string_outputs.php
            bash "$tests/test_php.sh" ;;
        framework)
            local repo
            for repo in framework framework/tarscpp framework/tarscpp/servant/protocol; do
                extract "$repo" HEAD "$work/$repo"
            done
            cmake -S "$work/framework" -B "$work/framework/build" -DTARS_SSL=OFF \
                -DTARS_MYSQL=OFF -DTARS_GZIP=OFF -DCMAKE_BUILD_TYPE=Release
            cmake --build "$work/framework/build" --target FRAMEWORK-PROTOCOL --parallel "$jobs" ;;
        tup)
            bash scripts/compat/bytes.sh
            if [ "$(uname -s)" = Darwin ]; then
                local src=tup/tup-oc/tup
                local inc="$src/tup/Serializable" mtt="$src/tupTests/Protocol/Mtt"
                clang -fobjc-arc -framework Foundation -DTARSV2_ENUM_ETOS_AND_STOE_SUPPORTED=1 \
                    -I"$inc" -I"$mtt" "$inc/TarsEnumHelper.m" "$mtt/MttMethod.m" \
                    scripts/compat/enum.m -o "$work/test-enum"
                "$work/test-enum"
                bash "$tests/p6/run.sh" apple
                swift test --package-path tup/tup-swift --scratch-path "$work/swift"
            else
                echo "Apple runtime checks require macOS"
            fi ;;
        legacy)
            current_cpp
            old_cpp
            bash "$tests/p6/compare.sh" "$old/build/bin" "$TARSCPP_DIR/build/bin"
            LEGACY_BIN="$TARSCPP_DIR/build/bin" bash "$tests/p6/run.sh" legacy
            LEGACY_TARS2C="$old/build/bin/tars2c" bash "$tests/p6/c-codec.sh"
            python3 -u scripts/compat/cpp_legacy.py "$old" "$TARSCPP_DIR" ;;
        interop|protocols|android)
            local options=(--push)
            if [ "$1" = protocols ]; then
                options+=(--protocols --kotlin --behavior)
                export NODE_TEST_ROOT="${NODE_TEST_ROOT:-$PWD/protoc}"
                export NODE_RPC_ROOT="${NODE_RPC_ROOT:-$PWD/nodejs/rpc}"
                export TARSPHP_DIR="${TARSPHP_DIR:-$PWD/php}"
                export TARSPHP_LEGACY_DIR="$work/old/php"
                extract php/tars-client 189031f57cbddfc03fc4830322ce5362c13c473d "$TARSPHP_LEGACY_DIR/tars-client"
                "${TARSPYTHON_BIN:-python3}" python/unit-test/test_json_bytes.py
            fi
            if [ "$1" = android ]; then
                : "${TARS_ANDROID_SERIAL:?Select an Android emulator}"
                : "${ANDROID_JAR:?Set the path to android.jar}"
                adb -s "$TARS_ANDROID_SERIAL" shell getprop sys.boot_completed | tr -d '\r' | grep -qx 1
                options+=(--android)
            fi
            current_cpp
            java_runtime
            for repo in protoc go rust; do extract "$repo" HEAD "$work/current/$repo"; done
            if [ "$1" = android ]; then
                (cd "$TARSJAVA_DIR" && ./gradlew --offline :tars-codec:jar :tars-android:jar)
            else
                (cd "$work/current/protoc" && bash build.sh test-codec --langs=cpp,go,java,rust)
            fi
            bash "$work/current/protoc/test/interop/run_4x4.sh" "${options[@]}" ;;
    esac
}
{
    uname -sm
    for repo in . protoc cpp cpp/servant/protocol go java rust python nodejs/rpc nodejs/nodetools-cli \
                php/tars2php php/tars-extension php/tars-client php/tars-server framework framework/tarscpp tup web; do
        rev=$(git -C "$repo" rev-parse HEAD)
        echo "$repo $rev"
    done
} >"$work/versions.txt"
failed=0
for group in $groups; do
    echo "Testing $group"
    set +e
    (set -e; verify "$group") >"$work/$group.log" 2>&1
    code=$?
    set -e
    if [ "$code" = 0 ]; then
        echo "PASS $group" | tee -a "$work/results.txt"
    else
        tail -15 "$work/$group.log" >&2
        echo "FAIL $group ($code)" | tee -a "$work/results.txt"
        failed=1
    fi
done
exit "$failed"
