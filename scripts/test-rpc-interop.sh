#!/usr/bin/env bash
# Use the checked-out SDKs after the build steps in rpc-interop.yml.
set -euo pipefail
cd "$(dirname "$0")/.."
unset PYTHONOPTIMIZE
export GOWORK=off
if [[ -z ${TARSC_EXECUTABLE:-} ]]; then
    TARSC_EXECUTABLE=$(sh cpp/scripts/install-tarsc.sh --ensure)
    export TARSC_EXECUTABLE
fi
bash protoc/test/interop/run_4x4.sh --protocols --push --behavior --kotlin --android-jvm
python3 scripts/compat/rpc_report.py protoc/test/interop/.logs | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
