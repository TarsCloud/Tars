#!/bin/sh
# All component pins are checked by check-tarsc.sh.
set -eu
root=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd)
exec sh "$root/cpp/scripts/install-tarsc.sh" "$@"
