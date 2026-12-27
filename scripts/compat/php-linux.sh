#!/usr/bin/env bash
# Run inside a Linux development image with PHP CLI, php-config and Composer.
set -euo pipefail
export TARSC_OFFLINE=1 P7_MIXED=1 LEGACY_PHP_DIR=/legacy COMPOSER_ALLOW_SUPERUSER=1
TARSC_EXECUTABLE=$(sh php/tars2php/scripts/install-tarsc.sh --assets /assets)
export TARSC_EXECUTABLE
read -ra includes <<< "$(php-config --includes)"
cp -R php/tars-extension /tmp/ext
mkdir /tmp/conf
export PHP_INI_SCAN_DIR=:/tmp/conf
for flag in -funsigned-char -fsigned-char; do
    echo "Testing PHP $flag"
    (
        cd /tmp/ext
        cc "$flag" -Werror=incompatible-pointer-types -D_GNU_SOURCE -O2 -DCOMPILE_DL_PHPTARS \
            -fPIC -shared -I. -Iinclude "${includes[@]}" tupapi.c ttars.c tup_c.c tars_c.c -o /tmp/phptars.so
        echo 'extension=/tmp/phptars.so' >/tmp/conf/phptars.ini
        php -m | grep -x phptars
        runner=$(php-config --extension-dir)/build/run-tests.php
        TEST_PHP_EXECUTABLE=$(command -v php) REPORT_EXIT_STATUS=1 NO_INTERACTION=1 \
            php "$runner" -q tests/basic/{signed_byte,vector_numeric,request_packet_type,optional_defaults,tup_exception,tup_v2_error}.phpt \
            | tee /tmp/phpt.log
        grep -Eq 'Tests passed *: +6 ' /tmp/phpt.log
    )
    php php/tars-client/tests/push_connection.php
    php php/tars-client/tests/string_outputs.php
    bash protoc/test/compat/test_php.sh
done
