"""Require the full Tars workspace matrix, even if a runner flag is lost."""
import csv
from itertools import product
from pathlib import Path
import sys

SERVERS = "cpp go rust java python php node typescript kotlin".split()
CLIENTS = SERVERS + ["android_jvm"]
CASES = [
    "RPC-04-business-and-remote-error", "RPC-04-unknown-method",
    "RPC-06-timeout-late", "RPC-06-oneway", "RPC-06-reverse-duplicate",
    "EVO-01-02-04-schema",
]


def check(path, expected, fields, full=False):
    pending = set(expected)
    results = {}
    with path.open(encoding="utf-8") as stream:
        for row in csv.DictReader(stream, delimiter="\t"):
            key = tuple(row[field] for field in fields)
            if key not in pending:
                raise SystemExit(f"{path}: duplicate or unexpected {key}")
            if row["result"] != "PASS" or (full and row.get("profile") != "full"):
                raise SystemExit(f"{path}: incomplete or failed {key}")
            pending.remove(key)
            results[key] = row
    if pending:
        raise SystemExit(f"{path}: missing {sorted(pending)}")
    return results


def main(logs):
    fields = ("client", "server")
    pairs = list(product(CLIENTS, SERVERS))
    rpc = check(logs / "matrix.tsv", pairs, fields, full=True)
    check(logs / "push.tsv", pairs, fields)
    behavior = check(logs / "behavior.tsv", product(["go"], SERVERS, CASES), fields + ("case",))
    for server in SERVERS:
        report = (logs / f"protocols-{server}.log").read_text().splitlines()
        if f"{server} TUP v2/v3 and JSON v5 passed" not in report or not any(
                line.startswith("NODE_CLIENT_OK ") for line in report):
            raise SystemExit(f"Missing protocol results for {server}")

    print(f"### RPC and Push passed for all {len(rpc)} pairs")
    print(f"\n{len(behavior)} Go behavior checks passed. Protocol probes passed on {len(SERVERS)} servers.\n")
    print("| Client / Server (ms) | " + " | ".join(SERVERS) + " |")
    print("|---|" + "---:|" * len(SERVERS))
    for client in CLIENTS:
        times = [str(int(rpc[client, server]["ms"])) for server in SERVERS]
        print(f"| {client} | " + " | ".join(times) + " |")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
