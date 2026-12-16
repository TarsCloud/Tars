"""Build an offline Windows test kit from the same locked archives as the SDKs."""
import hashlib
import json
from pathlib import Path
import sys
import zipfile

from windows import ROOT, check_packages

if len(sys.argv) != 3:
    sys.exit('usage: package-windows.py DIST OUTPUT.zip')
assets, destination = map(Path, sys.argv[1:])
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
    for name in ('verify.cmd', 'verify.ps1', 'README.txt', 'expected.json'):
        data = (ROOT / 'scripts/compat/windows' / name).read_text(encoding='utf-8')
        kit.writestr(name, data.replace('\n', '\r\n').encode('utf-8'))
    for path in [assets / 'tarsc.lock', *archives]:
        kit.write(path, 'assets/' + path.name)
print(hashlib.sha256(destination.read_bytes()).hexdigest(), destination)
