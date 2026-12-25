#!/usr/bin/env bash
# Run in an empty build directory with absolute paths to TarsCpp and GoogleTest 1.10.
set -euo pipefail
cpp=${1:?TarsCpp source directory}
gtest=${2:?GoogleTest source directory containing src/gtest-all.cc}
export cpp gtest
mkdir objects tests
compile() {
    x86_64-w64-mingw32-g++ -std=c++17 -O1 -DNOMINMAX -D_WIN32_WINNT=0x0601 \
        -I"$cpp/util/include" -I"$cpp/servant" -I"$cpp/util/src/epoll_windows" \
        -I"$gtest" -I"$gtest/include" -c "$2" -o "$1/$(basename "$2").o"
}
export -f compile
printf '%s\0' "$cpp"/util/src/*.cpp "$cpp"/util/src/epoll_windows/src/epoll.cpp |
    xargs -0 -n1 -P6 bash -ec 'compile objects "$1"' _
for f in "$cpp"/util/src/asm/{jump,make}_x86_64_ms_pe_gas.asm;do
    x86_64-w64-mingw32-gcc -x assembler-with-cpp -c "$f" -o "objects/$(basename "$f").o"
done
x86_64-w64-mingw32-ar rcs libtarsutil.a objects/*.o
printf '%s\0' "$gtest"/src/{gtest-all,gtest_main}.cc \
    "$cpp"/unit-test/util/test_tc_{config,option,json_move,json_node,xml_node,yaml,port,file,timer,coroutine,thread_pool,timeout_queue_map,timeout_queue_new,network_buffer,endpoint,encoder}.cpp |
    xargs -0 -n1 -P6 bash -ec 'compile tests "$1"' _
x86_64-w64-mingw32-g++ -static -o all.exe tests/*.o -Wl,--whole-archive libtarsutil.a -Wl,--no-whole-archive -lsetupapi -luuid -lws2_32 -lpdh
sha256sum all.exe libtarsutil.a
