"""Compile unmodified QuickStartDemo sources with both compilers and runtimes."""
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(root / 'protoc/test/compat'))
from test_go_python import server


def build(work, source, compiler, runtime):
    shutil.copytree(source, work)
    src = work / 'Server'
    # Do not let an existing header shadow the generated one.
    if (src / 'Hello.h').exists():
        raise RuntimeError('Use a fresh Git export without generated headers')
    subprocess.run(['tars2cpp', 'Hello.tars'], cwd=src, check=True, timeout=30,
                   env=dict(os.environ, PATH=str(compiler.parent) + os.pathsep + os.environ['PATH']))
    flags = [os.environ.get('CXX', 'c++'), '-std=c++17', '-fsigned-char',
             '-Wno-deprecated-declarations', '-IServer', '-I' + str(runtime / 'servant'),
             '-I' + str(runtime / 'util/include')]
    libs = ['-L' + str(runtime / 'build/lib'), '-ltarsservant', '-ltarsutil', '-lpthread', '-ldl']
    if sys.platform == 'darwin':
        libs.append('-liconv')
    for name, files in [('service', ['Server/HelloImp.cpp', 'Server/HelloServer.cpp']),
                        ('caller', ['Client/main.cpp'])]:
        subprocess.run([*flags, *files, *libs, '-o', name], cwd=work, check=True, timeout=180)
    for file in source.rglob('*'):
        if file.is_file() and file.read_bytes() != (work / file.relative_to(source)).read_bytes():
            raise RuntimeError(f'Changed historical input: {file}')


def main(old, new, tmp):
    source = old / 'examples/QuickStartDemo/HelloServer'
    if (old / 'build/bin/tars2cpp').read_bytes() == (new / 'build/bin/tars2cpp').read_bytes():
        raise ValueError('Expected distinct old and new compilers')
    cells = {}
    for generator, tool in [('old', old), ('new', new)]:
        for sdk, runtime in [('old', old), ('new', new)]:
            key = f'{generator}-compiler-{sdk}-sdk'
            build(tmp / key, source, tool / 'build/bin/tars2cpp', runtime)
            cells[key] = tmp / key
            print('compiled', key, flush=True)
    # The historical client hardcodes localhost:8999. Never send test calls
    # to an existing service or edit the client's address to force a pass.
    for name, service in cells.items():
        with socket.socket() as probe:
            probe.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            probe.bind(('127.0.0.1', 8999))
        with server(service, 8999, './service', '--config=Server/config.conf'):
            for caller, folder in cells.items():
                for mode in ('sync', 'async', 'synctup', 'asynctup'):
                    result = subprocess.run(['./caller', '--count=2', '--call=' + mode, '--thread=1',
                                             '--buffersize=16', '--netthread=1'], cwd=folder,
                                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                            text=True, timeout=25, check=True)
                    if '----------finish count:2' not in result.stdout or 'exception' in result.stdout.lower():
                        raise RuntimeError(f'{caller} -> {name} {mode}: {result.stdout}')
                print(f'{caller} -> {name}: sync async synctup asynctup passed', flush=True)


if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as tmp:
        main(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve(), Path(tmp))
