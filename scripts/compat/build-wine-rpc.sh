#!/usr/bin/env bash
# Run in an empty directory. Generate the IDL headers in the source tree first.
set -euo pipefail
cpp=$(cd "${1:?TarsCpp with generated headers}" && pwd)
gtest=$(cd "${2:?GoogleTest directory containing src/gtest-all.cc}" && pwd)
ssl=$(cd "${3:?MinGW OpenSSL build with libssl.a and libcrypto.a}" && pwd)
version=$(sed -n 's/^set(TARS_VERSION "\([^"]*\)").*/\1/p' "$cpp/cmake/Common.cmake")
: "${version:?Missing TARS_VERSION in cmake/Common.cmake}"
export cpp gtest ssl version
export testpath=${TARS_WINE_TEST_PATH:-./unit-test}
for file in "$cpp"/unit-test/server/{Hello,Push}.h "$cpp"/servant/servant/AdminF.h \
            "$gtest/src/gtest-all.cc" "$ssl"/lib{ssl,crypto}.a; do
    [[ -s "$file" ]] || { echo "Missing $file" >&2; exit 1; }
done
mkdir objects unit-test
mkdir unit-test/server
cp "$cpp"/unit-test/server/*.conf unit-test/server/
cp -R "$cpp/unit-test/certs" unit-test/
compile() {
    x86_64-w64-mingw32-g++ -std=c++17 -O1 -DNOMINMAX -D_WIN32_WINNT=0x0601 \
        -DTARS_SSL=1 "-DTARS_VERSION=\"$version\"" "-DCMAKE_SOURCE_DIR=\"$testpath\"" \
        -I"$ssl/include" -I"$cpp/util/include" -I"$cpp/servant" \
        -I"$cpp/servant/protocol" -I"$cpp/servant/protocol/framework" -I"$cpp/servant/protocol/servant" \
        -I"$cpp" -I"$cpp/unit-test" -I"$cpp/unit-test/server" -I"$cpp/util/src/epoll_windows" \
        -I"$gtest" -I"$gtest/include" -c "$1" -o "objects/$(basename "$1").o"
}
export -f compile
for f in "$cpp"/util/src/asm/{jump,make}_x86_64_ms_pe_gas.asm; do
    x86_64-w64-mingw32-gcc -x assembler-with-cpp -c "$f" -o "objects/$(basename "$f").o"
done
printf '%s\0' "$cpp"/servant/libservant/*.cpp "$cpp"/mock/*.cpp \
    "$cpp"/unit-test/{server,rpc,util}/*.cpp "$cpp"/unit-test/*.cpp \
    "$gtest/src/gtest-all.cc" "$cpp"/util/src/*.cpp "$cpp/util/src/epoll_windows/src/epoll.cpp" |
    xargs -0 -n1 -P"${JOBS:-6}" bash -ec 'compile "$1"' _
x86_64-w64-mingw32-g++ -static -o rpc.exe objects/*.o "$ssl/libssl.a" "$ssl/libcrypto.a" \
    -lsetupapi -luuid -lws2_32 -lpdh -lcrypt32 -liphlpapi -lpsapi -lversion -lshlwapi -ldbghelp
sha256sum rpc.exe
