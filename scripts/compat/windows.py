"""Verify both Windows packages anywhere and run the installer suite on Windows."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[2]
TESTS = ROOT / 'protoc/test/compat'


def check_packages(assets):
    # Anchor hashes in the SDK lock, not a lock shipped alongside the ZIP.
    lock = (ROOT / 'cpp/tarsc.lock').read_bytes()
    if (assets / 'tarsc.lock').read_bytes() != lock:
        raise ValueError('Release lock does not match the SDK')
    spec = json.loads(lock)
    for arch, machine in [('amd64', 0x8664), ('arm64', 0xaa64)]:
        entry = spec['platforms']['windows-' + arch]
        name = f"tarsc-v{spec['version']}-windows-{arch}.zip"
        path = assets / name
        if entry['file'] != name or hashlib.sha256(path.read_bytes()).hexdigest() != entry['sha256']:
            raise ValueError(f'Wrong archive or SHA256 for {name}')
        with zipfile.ZipFile(path) as z:
            if z.namelist() != ['tarsc.exe']:
                raise ValueError(f'Unexpected contents of {name}')
            binary = z.read('tarsc.exe')
        if hashlib.sha256(binary).hexdigest() != entry['binary_sha256']:
            raise ValueError(f'Executable SHA256 mismatch for {name}')
        offset, = struct.unpack_from('<I', binary, 0x3c)
        signature, cpu = struct.unpack_from('<4sH', binary, offset)
        if binary[:2] != b'MZ' or signature != b'PE\0\0' or cpu != machine:
            raise ValueError(f'Unexpected PE machine type for {name}')
        print(f'{name} archive, executable and PE machine verified', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('assets', type=Path)
    parser.add_argument('--packages-only', action='store_true', help='Skip Windows execution explicitly')
    args = parser.parse_args()
    assets = args.assets.resolve()
    check_packages(assets)
    if args.packages_only:
        return
    if os.name != 'nt':
        parser.error('Native suite requires Windows. Use --packages-only for static checks.')
    # Use the same tests as the Windows release jobs. Ignore external host overrides.
    env = {k: v for k, v in os.environ.items() if k not in ('EXPECTED_HOST', 'PYTHONOPTIMIZE')}
    for name in ('test_distribution.py', 'test_bootstrap.py'):
        subprocess.run([sys.executable, '-B', TESTS / name, assets], cwd=ROOT, env=env, check=True)


if __name__ == '__main__':
    main()
