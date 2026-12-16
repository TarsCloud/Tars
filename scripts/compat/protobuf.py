"""Exercise a full TarsCpp build with bundled Protobuf 3.11.3 and HTTP/2."""
from pathlib import Path
import os
import socket
import subprocess
import sys
import tempfile
import time

demo = Path(__file__).resolve().parents[2] / 'cpp/examples/GrpcDemo'
build, sdk = (Path(arg).resolve() for arg in sys.argv[1:])
third = sdk / 'thirdparty'
protoc = third / 'bin/protoc'
plugin = sdk / 'tools/pb2tarscpp'


def run(*args):
    return subprocess.run(args, check=True, timeout=90, stdout=subprocess.PIPE, text=True).stdout


def port():
    with socket.socket() as s:
        s.bind(('127.0.0.1', 0))
        return s.getsockname()[1]


def rpc():
    config = (demo / 'GrpcServer/config.conf').read_text()
    service, admin = port(), port()
    while service == admin:
        admin = port()
    config = config.replace('0.0.0.0 -p 8082', f'127.0.0.1 -p {service}').replace('-p 15001', f'-p {admin}')
    Path('config.conf').write_text('\n'.join(line for line in config.splitlines()
                                              if not line.strip().startswith(('locator ', 'stat '))))
    server = subprocess.Popen([build / 'bin/GrpcServer', '--config=config.conf'])
    try:
        for _ in range(100):
            if server.poll() is not None:
                raise RuntimeError('GrpcServer exited early')
            try:
                with socket.create_connection(('127.0.0.1', service), timeout=0.2):
                    break
            except OSError:
                time.sleep(0.1)
        else:
            raise RuntimeError('GrpcServer did not listen')
        for mode in ('sync', 'async'):
            output = run(build / 'bin/GrpcClient', f'--domain=127.0.0.1:{service}', '--thread=1',
                         '--count=2', f'--call={mode}')
            print(output)
            if 'finish count:2' not in output or 'exception' in output.lower():
                raise RuntimeError(mode + ' gRPC failure')
            if mode == 'sync' and not all(f'Hello world-{n}' in output for n in range(2)):
                raise RuntimeError('Incorrect gRPC replies')
    finally:
        server.terminate()
        try:
            server.wait(timeout=5)
        except subprocess.TimeoutExpired:
            server.kill()
            server.wait()


with tempfile.TemporaryDirectory(prefix='tars pb ') as work:
    os.chdir(work)
    if run(protoc, '--version').strip() != 'libprotoc 3.11.3':
        raise RuntimeError('Expected installed Protobuf 3.11.3')
    if list(sdk.rglob('*tarsparse*')):
        raise RuntimeError('Unexpected parser artifacts in SDK')
    source = (demo / 'GrpcClient/helloworld.proto').read_text()
    Path('helloworld.proto').write_text(source)
    Path('second.proto').write_text(source.replace('package helloworld;', 'package second;'))
    run(protoc, '--cpp_out=.', f'--plugin=protoc-gen-tars={plugin}', '--tars_out=.',
        'helloworld.proto', 'second.proto')
    Path('main.cpp').write_text(r"""
#include "second.tars.h"
#include "helloworld.tars.h"
#include <iostream>
class Greeting final : public helloworld::Greeter {
public:
    void initialize() override {}
    void destroy() override {}
    helloworld::HelloReply SayHello(const helloworld::HelloRequest& request, tars::TarsCurrentPtr) override {
        helloworld::HelloReply reply;
        reply.set_message("Hello " + request.name());
        return reply;
    }
};
int main() {
    GOOGLE_PROTOBUF_VERIFY_VERSION;
    helloworld::HelloRequest req, parsed;
    req.set_name("Tars");
    if (!parsed.ParseFromString(req.SerializeAsString())) return 1;
    Greeting service;
    helloworld::HelloReply reply;
    if (!reply.ParseFromString(service.SayHello(parsed, {}).SerializeAsString())) return 2;
    std::cout << reply.message() << std::endl;
    return reply.message() == "Hello Tars" ? 0 : 3;
}
""")
    run(os.environ.get('CXX', 'c++'), '-std=c++11', '-DTARS_PROTOBUF=1', '-DTARS_HTTP2=1',
        f'-I{sdk}/include', f'-I{third}/include', 'main.cpp', 'helloworld.pb.cc', 'second.pb.cc',
        f'-L{sdk}/lib', f'-L{third}/lib', f'-L{third}/lib64', '-ltarsservant', '-ltarsutil',
        '-lnghttp2_static', '-lprotobuf', '-lpthread', '-ldl',
        *(['-liconv'] if sys.platform == 'darwin' else []), '-o', 'demo')
    if run('./demo').strip() != 'Hello Tars':
        raise RuntimeError('Generated service round trip failed')
    print('Installed protoc 3.11.3 and pb2tarscpp: two files, compile, link and round trip passed')
    rpc()
