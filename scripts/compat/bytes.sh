#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for flag in '' -funsigned-char -fsigned-char; do
    "${CXX:-c++}" ${flag:+"$flag"} -std=c++17 -Icpp/servant -Icpp/util/include scripts/compat/signed_byte.cpp -o "$tmp/cpp"
    "$tmp/cpp"
    "${CC:-cc}" ${flag:+"$flag"} tup/tup-c/Tars_c.c tup/tup-c/tests/signed_byte.c -o "$tmp/c"
    "$tmp/c"
    echo "C/C++ ${flag:-default} passed"
done
