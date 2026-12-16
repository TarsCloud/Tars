#!/usr/bin/env bash
# Resolve the test application against this checkout of @tars/rpc.
set -euo pipefail
prefix=$1
modules="$prefix/node_modules"
mkdir -p "$prefix/rpc" "$modules/@tars"
git -C nodejs/rpc archive HEAD | tar -x -C "$prefix/rpc"
(
    cd "$prefix/rpc"
    npm ci --ignore-scripts --no-audit --no-fund
    node_modules/.bin/mocha test/unit --exit
)
if [ -n "${NODE_TEST_ROOT:-}" ]; then
    tools=$(cd "$NODE_TEST_ROOT/node_modules" && pwd)
    ln -s "$tools/.bin" "$modules/.bin"
    ln -s "$tools/@types" "$modules/@types"
else
    npm install --prefix "$prefix" --ignore-scripts --no-audit --no-fund typescript@5.9.3 @types/node@20.19.43
fi
ln -s "$prefix/rpc" "$modules/@tars/rpc"
ln -s "$prefix/rpc/node_modules/@tars/stream" "$modules/@tars/stream"
NODE_TEST_ROOT="$prefix" python3 protoc/test/compat/test_node.py
