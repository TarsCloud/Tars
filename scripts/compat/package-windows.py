"""Build an offline Windows test kit from the same locked archives as the SDKs."""
import argparse
import hashlib
import json
from pathlib import Path
import zipfile

from windows import ROOT, check_packages

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('assets', type=Path)
parser.add_argument('destination', type=Path)
parser.add_argument('--unit-results', type=Path, help='Verified Wine x64 results for the current cpp HEAD')
args = parser.parse_args()
assets, destination = args.assets, args.destination
extra = {}
if args.unit_results:
    from windows_unit import unit_files
    extra = unit_files(args.unit_results)
check_packages(assets)
spec = json.loads((ROOT / 'cpp/tarsc.lock').read_bytes())
files = [
    'cpp/tarsc.lock', 'cpp/scripts/install-tarsc.ps1', 'scripts/compat/windows.py',
    'protoc/hello.tars', 'protoc/scripts/install-tarsc.ps1', 'protoc/scripts/install-tarsc.sh',
    'protoc/test/compat/p6/Sample.tars', 'protoc/test/compat/p6/Cases.tars',
    'protoc/test/compat/test_distribution.py', 'protoc/test/compat/test_bootstrap.py',
]
archives = []
for entry in spec['platforms'].values():
    path = assets / entry['file']
    if hashlib.sha256(path.read_bytes()).hexdigest() != entry['sha256']:
        raise ValueError(f'Unexpected archive digest: {path}')
    archives.append(path)
with zipfile.ZipFile(destination, 'x') as kit:
    for name in files:
        kit.write(ROOT / name, name, zipfile.ZIP_DEFLATED)
    for name, payload in extra.items():
        kit.writestr(name, payload, zipfile.ZIP_DEFLATED)
    scripts = ['verify.cmd', 'verify.ps1', 'README.txt', 'expected.json']
    if extra:
        scripts.extend(['run-tests.cmd', 'run-tests.ps1'])
    for name in scripts:
        data = (ROOT / 'scripts/compat/windows' / name).read_text(encoding='utf-8')
        if extra and name == 'README.txt':
            data = (ROOT / 'scripts/compat/windows/unit-readme.txt').read_text(encoding='utf-8') + '\n' + data
        kit.writestr(name, data.replace('\n', '\r\n').encode('utf-8'))
    for path in [assets / 'tarsc.lock', *archives]:
        kit.write(path, 'assets/' + path.name)
print(hashlib.sha256(destination.read_bytes()).hexdigest(), destination)
