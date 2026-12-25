"""Attach a previously verified Windows x64 GoogleTest build to the offline kit."""
from collections import defaultdict
import csv
import hashlib
import json
import os
import tempfile
import re
import struct
import subprocess
from xml.etree import ElementTree

from windows import ROOT


def unit_files(results):
    cpp = ROOT / 'cpp'
    commit = subprocess.check_output(['git', '-C', cpp, 'rev-parse', 'HEAD'], text=True).strip()
    if not results.name.endswith('-' + commit[:7]):
        raise ValueError('Use the Wine results directory for the current TarsCpp commit')
    binary = (results / 'rpc.exe').read_bytes()
    digest = hashlib.sha256(binary).hexdigest()
    if (results / 'sha256.txt').read_text().split() != [digest, 'rpc.exe']:
        raise ValueError('Windows test program SHA256 mismatch')
    offset, = struct.unpack_from('<I', binary, 0x3c)
    if binary[:2] != b'MZ' or struct.unpack_from('<4sH', binary, offset) != (b'PE\0\0', 0x8664):
        raise ValueError('Expected a Windows x64 test program')

    names = (results / 'registered.txt').read_text().splitlines()
    if (len(names) != 392 or len(set(names)) != 392 or
            sum(n.startswith('HelloTest.') for n in names) != 114 or
            not all(re.fullmatch(r'\w+\.\w+', n, re.ASCII) for n in names)):
        raise ValueError('Unexpected GoogleTest registry')
    groups = defaultdict(list)
    with (results / 'attempts.tsv').open() as attempts:
        for row in csv.DictReader(attempts, delimiter='\t'):
            tag = row['batch'] + '-' + row['group']
            if not re.fullmatch(r'[A-Za-z0-9_-]+', tag) or tag in groups or row['exit'] != '0':
                raise ValueError(f'Invalid group {tag}')
            root = ElementTree.parse(results / 'xml' / (tag + '.xml')).getroot()
            if root.findall(".//property[@name='rpc_count']"):
                raise ValueError('RPC load override in reference results')
            for case in root.iter('testcase'):
                if (case.get('result') != 'completed' or case.get('status') != 'run'
                        or case.find('failure') is not None or case.find('skipped') is not None):
                    raise ValueError(f'Incomplete reference group {tag}')
                groups[tag].append(case.attrib['classname'] + '.' + case.attrib['name'])
            if not groups[tag] or len(groups[tag]) != int(row['tests']):
                raise ValueError(f'Wrong group size {tag}')
    if sorted(n for g in groups.values() for n in g) != sorted(names):
        raise ValueError('Test groups differ from registry')

    files = {'unit-test.exe': binary}
    for pattern in ('server/*.conf', 'certs/*.crt', 'certs/*.key'):
        for path in sorted((results / 'unit-test').glob(pattern)):
            if path.name == 'ca.key':
                continue
            name = path.relative_to(results).as_posix()
            data = subprocess.check_output(['git', '-C', cpp, 'show', f'{commit}:{name}'])
            if data != path.read_bytes():
                raise ValueError(f'Unexpected test fixture {name}')
            files[name] = data
    if len(files) != 16:
        raise ValueError('Missing Windows server configurations or TLS fixtures')
    manifest = dict(commit=commit, groups=[dict(id=k, tests=v) for k, v in groups.items()],
                    hashes={k: hashlib.sha256(v).hexdigest() for k, v in files.items()})
    files['manifest.json'] = json.dumps(manifest, indent=2).encode()
    # Pin the exact plan and fixture digests in the offline Windows launcher.
    plan_hash = hashlib.sha256(files['manifest.json']).hexdigest()
    with tempfile.TemporaryDirectory() as tmp:
        runner = ROOT / 'scripts/compat/windows/run-tests.go'
        subprocess.run(['go', 'build', '-trimpath', '-ldflags', f'-s -w -X main.manifestSHA={plan_hash}',
                        '-o', tmp + '/runner.exe', str(runner)], check=True,
                       env=dict(os.environ, GOOS='windows', GOARCH='amd64', CGO_ENABLED='0'))
        with open(tmp + '/runner.exe', 'rb') as f:
            files['runner.exe'] = f.read()
    files['LICENSE'] = (cpp / 'LICENSE').read_bytes()
    return {'tarscpp/' + k: v for k, v in files.items()}
