# Each independently distributed generator gets the same small bootstrap.
tarsc_projects=(cpp framework/tarscpp python/tarscpp java rust php/tars2php nodejs/nodetools-cli web/rpc/proxy go/tars/tools/tars2go)
stage_tarsc() {
    mkdir -p "$2/scripts"
    cp "$1/tarsc.lock" "$2/"
    cp "$root"/protoc/scripts/install-tarsc.{sh,ps1} "$2/scripts/"
}
