# tarsc 开发者兼容性验收

## 2026-12-18 正式版 v1.1.2

[正式发布](https://github.com/TarsCloud/protoc/releases/tag/v1.1.2)对应提交 `35db950659c4c50cd20b38a0421dc54b7c2c010c`。[发布 CI](https://github.com/TarsCloud/protoc/actions/runs/50209941425) 在 Windows、macOS 和 Linux 的 x64、ARM64 主机上验证了中英文输出、安装和缓存复用，并检查了 14 种语言的生成文件一致性。已验证 29 个附件的摘要、锁文件签名、七个平台的可执行文件摘要和 APT 签名。

九处 SDK 共用 SHA-256 为 `7dc54c6163f1a748c2702e22deb02a66571ad059ce99ba68051f62edaa156027` 的 `tarsc.lock`。在 macOS ARM64 上执行 `bash scripts/check-tarsc-cnb.sh` 和 `bash scripts/check-tarsc.sh protoc/dist/v1.1.2`，首次下载、离线解析、并发安装及代码生成均通过。依赖英文诊断的脚本可设置 `TARSC_LANG=en`。

## 2026-12-18 正式版 v1.1.1

[GitHub Release](https://github.com/TarsCloud/protoc/releases/tag/v1.1.1) 对应提交 `b17887df64cc099bf1d87799897a19c047545cf5`。已核验 `tarsc.lock` 的 Ed25519 签名、7 个平台的压缩包及可执行文件 SHA-256。9 处 SDK 使用相同的锁。旧版 v1.1.0 及其附件保持不变。

在 macOS ARM64 上验证了 14 种语言的代码生成、13 个兼容命令及其 `--compat` 入口的版本输出。运行 `bash scripts/check-tarsc-cnb.sh` 验证各 SDK 的首次下载、离线复用及代码生成。准备好正式版文件后，运行 `bash scripts/check-tarsc.sh protoc/dist/v1.1.1` 验证离线安装、完整性检查和并发安装。

## 2026-12-17 正式版 v1.1.0

本轮使用 [TarsCloud/protoc v1.1.0](https://github.com/TarsCloud/protoc/releases/tag/v1.1.0) 的签名锁和发布包，对应提交 `ef70e0959007e8a25d085f779890f00a8b4ceeba`。TarsCpp、Framework 和 Python 内嵌的两份 TarsCpp、Go 的 tars2go、Java、Rust、Node.js CLI、PHP 的 tars2php、Web 代理共九处锁均与正式版逐字节一致。安装脚本和可选 Protobuf 插件源码归档未变，没有向语言仓库添加编译器二进制文件。

### 安装和复测

在总仓库根目录运行。旧版可留在缓存中。若设置过 `TARSC_EXECUTABLE` 或 `TARSC_BIN`，先取消旧路径覆盖。Python 用户应从更新后的源码重建并安装 wheel，旧 wheel 仍会按旧版本锁校验。

```sh
unset TARSC_EXECUTABLE TARSC_BIN
sh scripts/install-tarsc.sh
compiler=$(sh scripts/install-tarsc.sh --resolve)
"$compiler" --version
```

离线测试时先将正式版附件放在 `protoc/dist/v1.1.0`。完整复测需要下文列出的各语言 SDK 和测试依赖。Android 组需先启动模拟器，使用默认端口单独运行。

```sh
export TARSC_ASSETS="$PWD/protoc/dist/v1.1.0"
sh scripts/install-tarsc.sh --assets "$TARSC_ASSETS"
bash scripts/test-compat.sh all
bash scripts/test-compat.sh csharp
bash scripts/test-compat.sh android
python3 -B scripts/compat/windows.py "$TARSC_ASSETS" --packages-only
```

### 兼容性结果

修正本机 Python wheel 和 npm 缓存配置后，`bash scripts/test-compat.sh all` 从头连续通过 12/12 组，退出码为 0。补充的 Android、C#、Linux、Windows 及 14 种语言编解码测试单独执行。汇总和日志保存在本机 `cpp/build/unit-results/20261217-tarsc-v1.1.0/`。

- 九处安装入口均能拒绝旧候选版并从缓存解析正式版。Web 在临时目录重新生成七个代理及类型文件，原有代理方法均可用。
- 编解码矩阵覆盖 C++、Go、Java、Rust、Python、PHP、Node.js、TypeScript、Kotlin、C、C#、Objective-C、Android 和 Swift。952 项基准检查通过，196 个跨语言方向各通过 33 项。此矩阵使用 JVM 验证 Android 绑定。
- C++ 新旧编译器和 SDK 交叉调用通过 16/16。C++、Go、Java、Rust 的 RPC 和 Push 矩阵各通过 16/16，Go 并发 Push 通过 4/4。
- macOS ARM64 验证 C++ 两种智能指针模式、Framework 协议生成和 Python wheel 构建。Linux x86_64 与 ARM64 分别验证 SDK 搬移、客户端和服务端编译、增量生成，以及 C/C++ 默认、有符号和无符号 char 模式。
- Windows x64、ARM64 校验 ZIP、程序摘要和 PE 架构。Wine 11 使用 Windows x64 正式版跨盘重复生成 C++ 头文件并执行 `case --json`。本轮未在原生 Windows 上运行语言 SDK 测试。

- Android 14 API 34 ARM64 模拟器通过 20/20 个 RPC 方向和 20/20 个 Push 方向，覆盖 Android 客户端调用 C++、Go、Java、Rust 服务端。模拟器使用独立网络实例，测试使用默认服务端口。
- Java 独立互通测试 16/16，Rust 平台服务 8/8，Go Push 测试通过。Node.js RPC 单测 19 项通过，JS 和 TS 新旧客户端与服务端双向互调通过。PHP 扩展在有符号、无符号 char 两种配置下分别通过 5 项 PHPT 和 RPC 检查。C#、Tup.Tars、C 的编码字节一致。

以下为历史记录。复现旧版时应使用该版本的仓库检出和匹配的锁文件。当前分支请使用上方正式版命令，旧版 Windows 全量测试包与旧 TarsCpp 提交绑定。

## 2026-12-16 本地 1.1.0-dev.2 候选版

分支 `codex/tarsc-v1`。九处工具锁已统一到候选版。正式版 v1.0.0 没有 `tars2case`，也不匹配这些锁。候选包未发布，未提交二进制文件。当前工作区的离线包在 `protoc/dist/v1.1.0-dev.2`，安装脚本按摘要校验后放入用户缓存。

```sh
sh scripts/install-tarsc.sh --assets protoc/dist/v1.1.0-dev.2
compiler=$(sh scripts/install-tarsc.sh --resolve)
"$compiler" case --web protoc/test/compat/p6/Sample.tars
./scripts/test-compat.sh install
```

- TarsCpp 原有 CMake 目标和 SDK 的 `tools/tars2case` 继续可用。Framework 部署目录也保留同名可执行文件。命令行支持 `tarsc case` 和 `tarsc --compat=tars2case`。普通用例和 JSON 模式省略 `--dir` 时写当前目录，Web 模式省略时写标准输出。`--out` 只接受 Web 文件的基本名。
- 新构建和安装目录不再需要 Bison、Flex、libtarsparse 或其头文件。外部 Makefile 需移除 `-ltarsparse`。直接调用解析器 API 的项目要先迁移或暂时保留旧 SDK。升级请使用干净的构建和安装目录，旧安装中的文件不会自动删除。
- 只有开启 `TARS_PROTOBUF` 时才解包 C++ 插件源码。回归脚本中涉及历史 TarsCpp 的测试仍会单独构建旧解析器。日常构建只使用锁定的宿主机工具。

### 验证范围

前一候选版 `1.1.0-dev` 的 `scripts/test-compat.sh all` 12 组通过。新旧编译器和 SDK 组成的四种客户端与四种服务端交叉调用通过 16/16，覆盖同步、异步、同步 TUP 和异步 TUP。C++、Go、Java、Rust 互通通过 16/16。

- macOS ARM64 在禁用 CMake 查找并拦截 bison、flex、yacc、lex 的环境中完成 TarsCpp 静态库、动态库、Framework 和 Python wheel 构建。安装和搬移后编译客户端、服务端并验证增量构建。Linux x86_64 容器也通过 SDK 搬移检查。
- 本地收集的 48 个输入均能用新版处理。旧版拒绝了 23 个输入，涉及保留前缀及枚举默认值。其余 25 个中有 2 个没有用例输出，23 个共生成 158 个可比较文件。普通模式逐字节一致，JSON 和 Web 按解析后的内容一致。可用 `protoc/test/compat/p6/compare.sh OLD_BIN NEW_BIN` 复测仓库中的固定样例。
- Linux x86_64 与 ARM64 生成的 Cases.tars 三种格式逐字节相同。Linux ARM64 独立编译了可选插件，用 Protobuf 3.21 一次生成两个服务头文件。macOS ARM64 还通过了下述内嵌 Protobuf 3.11.3 全量构建和运行测试。
- C# 使用 Mono。Android 14 API 34 ARM64 模拟器参与的跨语言互通矩阵通过 20/20。Windows x64 和 ARM64 验证 ZIP、程序摘要与 PE 架构，本轮未运行原生 Windows 测试。

### 内嵌 Protobuf 3.11.3

在干净的 TarsCpp 检出目录上用 CMake 3.31 构建。TarsCpp 会在源码目录中生成部分示例文件，下面用临时导出隔离。脚本假设已安装锁定的 tarsc。

```sh
set -e
work=$(mktemp -d)
mkdir -p "$work/src/servant/protocol"
git -C cpp archive HEAD | tar xf - -C "$work/src"
git -C cpp/servant/protocol archive HEAD | tar xf - -C "$work/src/servant/protocol"
cmake -S "$work/src" -B "$work/build" -DCMAKE_BUILD_TYPE=Release -DONLY_LIB=OFF \
  -DTARS_PROTOBUF=ON -DTARS_HTTP2=ON -DTARS_SSL=OFF -DTARS_MYSQL=OFF -DTARS_GZIP=OFF \
  -DCMAKE_DISABLE_FIND_PACKAGE_BISON=ON -DCMAKE_DISABLE_FIND_PACKAGE_FLEX=ON
cmake --build "$work/build" --parallel 8
cmake --install "$work/build" --prefix "$work/SDK with spaces"
python3 scripts/compat/protobuf.py "$work/build" "$work/SDK with spaces"
```

已构建 Protobuf、nghttp2、TarsCpp 库、工具、示例及单元测试目标。完整单元测试使用下文单独开启 MySQL、SSL、GZIP 的配置。安装后保留 protoc 执行权限和已有头文件，不再清空原安装前缀的 include 目录。在 DESTDIR 暂存目录和带空格的独立安装前缀均通过以下检查。

- 安装后的 protoc 报告 libprotoc 3.11.3。使用安装后的 pb2tarscpp 一次生成两个服务的头文件，编译链接 SDK 并执行消息序列化、反序列化与服务方法。
- 使用仓库 GrpcServer 和 GrpcClient 在回环地址分别发起两次同步和两次异步调用。同步检查返回内容，异步检查完成计数。

### TarsCpp 全量单元测试

#### 2026-12-17 UDP 调度器修复后三端回归

TarsCpp `2b54dce` 在三端分别以 Release 配置运行完整测试，不过滤用例，不设置 `TARS_TEST_RPC_COUNT`。启用 SSL、GZIP、MySQL、HTTP/2 和 Protobuf 3.11.3，使用独立 MySQL 8.0 实例。三端的 33 个套件与注册清单逐项一致，退出码均为 0，无失败、错误、禁用或跳过。

| 平台 | 全量通过 | 其中 RPC | 全量耗时 | 追加复测 |
| --- | ---: | ---: | ---: | ---: |
| macOS ARM64 | 395/395 | 114/114 | 19 分 08 秒 | 60/60 |
| Linux x86_64 | 395/395 | 114/114 | 18 分 57 秒 | 60/60 |
| Linux ARM64 | 395/395 | 114/114 | 18 分 34 秒 | 60/60 |

每端另在同一进程连续执行 20 轮 `RunUdp`、`rpcFailsFastWhenConnectionRefusedConcurrently` 和 `rpcUsesHealthyEndpointWhenOtherEndpointRefused`，均正常退出。Linux 使用 Apple Silicon 上的 Docker，ARM64 原生运行，x86_64 通过 Rosetta 转译。仅 Linux ARM64 全量测试进程设置 `MALLOC_ARENA_MAX=2` 和 `MALLOC_TRIM_THRESHOLD_=131072`，请求量和并发数保持默认。逐项结果、日志、XML 和程序校验值位于本地 `cpp/build/unit-results/20261217-default-2b54dce/`。

#### 2026-12-17 默认负载复测

TarsCpp `a6195c9` 使用 Release 配置，开启 SSL、GZIP、MySQL、HTTP/2 和 Protobuf 3.11.3。每个平台均用独立 MySQL 8.0 实例，未设置 `TARS_TEST_RPC_COUNT`，未过滤或拆分套件。三份 XML 各与 33 个套件的注册清单逐项一致，进程退出码为 0，无失败、错误、禁用或跳过。

| 平台 | 全量通过 | 其中 RPC | 耗时 |
| --- | ---: | ---: | ---: |
| macOS ARM64 | 395/395 | 114/114 | 17 分 51 秒 |
| Linux ARM64 | 395/395 | 114/114 | 17 分 06 秒 |
| Linux x86_64 | 395/395 | 114/114 | 19 分 01 秒 |

Linux 在 Apple Silicon 的 Docker 环境运行，ARM64 原生执行，x86_64 经 Rosetta 转译。仅 Linux ARM64 测试进程使用 `MALLOC_ARENA_MAX=2` 和 `MALLOC_TRIM_THRESHOLD_=131072` 控制内存占用，未改请求量或并发数。

macOS 首轮在 `rpcUsesHealthyEndpointWhenOtherEndpointRefused` 段错误，旧程序专项复测第 23 轮再次崩溃。32 个线程共用回调时，代理指针和模块名存在并发写入。修复后按回调地址选锁，同步更新两项状态并保护模块名读取，保持公开类布局不变。各平台另将该用例与 `rpcFailsFastWhenConnectionRefusedConcurrently` 连续执行 50 轮，共 300 项次全部通过。

本地记录在 `cpp/build/unit-results/20261217-default-a6195c9/`，包含逐项耗时、XML、日志和二进制校验值。`initial/` 中的旧版 macOS 崩溃和主动停止的旧版 Linux ARM64 执行均不计入结果。

#### 2026-12-16 全量验证

2026-12-16，TarsCpp `d5a6581`、protoc `f289ab1`，macOS ARM64 Release。全量执行耗时 18 分 15 秒，33 个套件的 395 项测试全部通过，含 114 项 HelloTest。将 XML 与 GoogleTest 注册清单逐项比对，395 项均为 run/completed，失败、错误、禁用、跳过均为 0。新旧 C++ 客户端与服务端双向互通、两种智能指针模式的 SDK 搬移和增量构建均通过。

本次恢复了 C++ 代理对 routekey 的传递，覆盖同步、异步、Promise 和协程调用。染色用例的两份日志各生成 4 条记录。目录扫描达到数量上限后仍释放剩余条目，POSIX 串口采用原始模式，保留二进制帧中的回车字节。

2026-12-16，TarsCpp `24e8df2`、protoc `f289ab1`。两个 Linux 架构各自不加过滤地执行完整测试程序，XML 与 395 项注册清单逐项一致。两个架构还分别对协程休眠、唤醒、存活状态和重复定时器共 5 项用例连续复测 15 轮，均通过。

| Linux 架构 | 套件 | 通过 | 失败 / 错误 / 禁用 / 跳过 | 耗时 | 四种服务模式启停前后的文件描述符数量 |
| --- | ---: | ---: | --- | --- | --- |
| ARM64 | 33 | 395/395 | 0 / 0 / 0 / 0 | 16 分 56 秒 | 27 → 27 |
| x86_64 | 33 | 395/395 | 0 / 0 / 0 / 0 | 18 分 52 秒 | 33 → 33 |

Linux 两组测试在 Apple Silicon 上的 Docker 环境中执行，ARM64 原生运行，x86_64 通过转译运行。两个独立容器均使用 Ubuntu 22.04.5、GCC 11.4、CMake 3.22.1、Release 和 TarsCpp 默认的 `-fsigned-char`。为每个容器提供独立的 MySQL 8.0 实例，端口为容器内的 `127.0.0.1:33307`。Linux 编译 MySQL 客户端需安装 ncurses 开发包，Ubuntu 可使用 `libncurses-dev`。

首次并行全量执行时，Docker 虚拟机因内存不足终止了 ARM64 测试。ARM64 复测只在测试进程中设置 glibc 的分配区数量和内存归还阈值。x86_64 使用同样参数时，Rosetta 的虚拟内存跟踪器在第 100 项耗尽并中断执行，故 x86_64 改用 glibc 默认参数。建议内存有限的主机串行运行两个架构。这两个环境变量不改变 SDK 或服务程序的默认配置。

以刚导出的源码为例，使用独立构建目录。请在空的临时工作目录运行测试程序，避免影响同名文件。测试使用固定端口，不能在同一主机并发运行多份。原有下载、远程 HTTPS 和连接超时用例依赖外部网络。

```sh
cmake -S "$work/src" -B "$work/unit" -DCMAKE_BUILD_TYPE=Release -DONLY_LIB=OFF \
  -DTARS_PROTOBUF=ON -DTARS_HTTP2=ON -DTARS_SSL=ON -DTARS_MYSQL=ON -DTARS_GZIP=ON \
  -DCMAKE_DISABLE_FIND_PACKAGE_BISON=ON -DCMAKE_DISABLE_FIND_PACKAGE_FLEX=ON
cmake --build "$work/unit" --target unit-test --parallel 8
(
  set -e
  mkdir "$work/results"
  cd "$work/results"
  export TARS_TEST_PASSWORD=$(openssl rand -hex 18)
  db=$(MYSQL_PASSWORD="$TARS_TEST_PASSWORD" docker run -d --rm -p 127.0.0.1:33307:3306 \
    -e MYSQL_RANDOM_ROOT_PASSWORD=yes -e MYSQL_DATABASE=tests -e MYSQL_USER=sdkcheck \
    -e MYSQL_PASSWORD mysql:8.0)
  trap 'docker stop "$db" >/dev/null' EXIT
  retries=90
  until MYSQL_PWD="$TARS_TEST_PASSWORD" docker exec -e MYSQL_PWD "$db" \
      mysql -h 127.0.0.1 -u sdkcheck tests -e 'SELECT 1' >/dev/null 2>&1; do
    retries=$((retries - 1))
    [ "$retries" -gt 0 ] || { docker logs --tail 10 "$db"; exit 1; }
    sleep 1
  done
  if [ "$(uname -s)-$(uname -m)" = Linux-aarch64 ]; then
    export MALLOC_ARENA_MAX=2 MALLOC_TRIM_THRESHOLD_=131072
  fi
  "$work/unit/bin/unit-test" --gtest_output=xml:unit-test.xml
)
```

MySQL 用例通过 `sdkcheck` 账号执行 SELECT 并校验结果。如果没有提供 `TARS_TEST_PASSWORD`，GoogleTest 会将数据库查询明确标为跳过。Docker 客户端用例使用本地模拟 API，无需访问宿主机 Docker 套接字或拉取业务镜像。macOS 和 Linux 的串口用例以伪终端收发数据，不访问物理串口。

### Wine 下的 Windows x64 验证

2026-12-16，在 Apple Silicon 上运行 QEMU x86_64 Linux 和 Wine 10.0。对照 SDK 锁校验 `1.1.0-dev.2` 的 Windows x64 和 ARM64 ZIP、程序摘要与 PE 架构。运行 x64 程序时禁用外部网络，设置 `TARSC_EXECUTABLE` 指向已校验的 Windows 程序，并启用 `TARSC_OFFLINE=1`。

- 核对 `tarsc.exe --version` 的版本和提交 `f289ab1`。在含空格的目录安装 `tars2case.exe` 和 `tars2cpp.exe`，测试完成后执行卸载并检查别名清理。
- 对 `Cases.tars` 分别运行别名、`tarsc case` 和 `tarsc --compat=tars2case`。每个入口生成普通、JSON 和 Web 输出，合计 21 个文件与 `scripts/compat/windows/expected.json` 逐项一致。
- 对 `Sample.tars` 使用 `tars2cpp.exe` 和 `tarsc.exe --compat=tars2cpp`，两份头文件的 SHA-256 均为 `436bd66b5da99ebf0630c33a4c1db3922078994a1045812faf602fdbbd937988`。

在 Linux 上安装 MinGW-w64 的 x86_64 POSIX 线程版工具链和 Wine x64，准备 TarsCpp 依赖的 GoogleTest 1.10.0 源码。下列命令在空目录交叉编译 `tarsutil` 静态库和 16 个单元测试文件，并使用独立的 Wine 前缀执行。前缀所在文件系统应能报告容量和剩余空间。首次运行需完成 Wine 初始化。

```sh
root=$PWD
work=$(mktemp -d)
(
  set -e
  cd "$work"
  bash "$root/scripts/compat/build-wine-x64.sh" "$root/cpp" "$GTEST_SRC"
  export WINEPREFIX="$work/prefix"
  wineboot -u
  wine ./all.exe --gtest_output=xml:results.xml
)
```

`GTEST_SRC` 是包含 `src/gtest-all.cc` 的绝对目录。本次使用 GCC 12-posix，静态库包含 66 个 util 源文件、Windows epoll 实现及两份协程汇编。验证范围包括配置、编解码、文件、系统信息、网络缓冲区、协程、线程池和定时器。未启用可选的 SSL、MySQL、HTTP/2、Protobuf 和 GZIP 集成。结果不覆盖完整的 395 项套件、MSVC 构建、原生 Windows、PowerShell 安装器或 WinGet。

TarsCpp `985cb15` 的 17 个套件共 139 项，在默认顺序和随机顺序（种子 174）下均通过。MinGW 路径用 Windows FLS 退出回调验证线程清理期间的 JSON 读写，避免在 MinGW 清理模拟 TLS 后读取已经失效的测试对象。线程清理用例连续复测 20 次通过。Windows 重复定时器按每次等待最多增加 16 毫秒的容差检查，仍要求触发 20 次并在取消后停止，连续复测 10 次通过。macOS ARM64 同步复跑编码、系统信息、定时器和 JSON 所有权相关测试，31 项通过。

Wine 的 PDH CPU 计数器返回了无效的非正规浮点值。已检查该场景按接口约定返回 `-1`，真实 CPU 使用率仍需在 Windows 主机验证。编译时仍有旧式 `register`、弃用的 `std::iterator` 和 `INVALID_SOCKET` 转为 `int` 的警告。

### Wine 下的 TarsCpp RPC 回归测试

在 Linux x86_64 的 Wine 10 环境中使用 MinGW-w64 GCC 12 POSIX 线程版、GoogleTest 1.10.0 和 OpenSSL 1.1.1l。先用本地 TarsCpp 的 CMake 目标 `unit-test` 生成协议头文件，包括 `servant/servant/*F.h` 和 `unit-test/server/{Hello,Push}.h`。使用全新的构建目录。测试会在当前目录创建或删除测试配置文件。

```sh
set -e
root=$PWD
work=$(mktemp -d)
# OPENSSL_SRC 指向独立解压的 OpenSSL 源码目录，GTEST_SRC 见上文
(
  cd "$OPENSSL_SRC"
  perl Configure mingw64 --cross-compile-prefix=x86_64-w64-mingw32- no-shared no-tests no-asm
  make -j4 build_libs
)
(
  cd "$work"
  bash "$root/scripts/compat/build-wine-rpc.sh" "$root/cpp" "$GTEST_SRC" "$OPENSSL_SRC"
  export WINEPREFIX="$work/prefix"
  wineboot -u
  wine ./rpc.exe --gtest_list_tests
  wine ./rpc.exe --gtest_filter='-HelloTest.*' --gtest_output=xml:util.xml
  TARS_TEST_RPC_COUNT=3 wine ./rpc.exe --gtest_filter='HelloTest.*' --gtest_output=xml:rpc.xml
)
```

`TARS_TEST_RPC_COUNT` 可选范围为 2 至 1000。未设置时沿用 1000 次循环，通信器反复创建销毁测试默认 10000 次。单独写死次数的场景仍按原值执行，例如异步线程退出测试发送 10000 个请求。可用 `--gtest_filter` 分组，独立保存每组 XML。多个进程使用相同的固定端口，需串行运行或使用独立虚拟机。外部 HTTP 测试需要联网，`proxyConnectionTimeout` 需要能够丢弃连接请求的隔离网络，立即返回拒绝连接会改变测试条件。

2026-12-16 的分批记录按套件和用例名去重，只有进程返回 0 且 XML 记录执行完成的用例才计入。共 392 项取得通过记录，其中 114 项为 RPC，278 项为其他测试。最终统计仅采用 TarsCpp `8cf93be` 同一份 `rpc.exe` 的分组结果，SHA-256 为 `76a148b4d0efb54938cfd770a0f94631b9fb9cabcf8162e4f93f8261dd4d1561`。QEMU 下部分 RPC 组将测试副本 `unit-test/server/hello.conf` 中的 5 个处理线程缩为 1 个，保留四种服务模式。仓库配置和默认循环数保持原值。MinGW 下协程调度器、RPC 上下文、收包队列和对象池使用 Windows FLS 托管存储和析构，避免退出线程时访问已释放的模拟 TLS。其他编译器沿用 C++ 的线程局部存储。

与 macOS 的 395 项列表相比，MinGW 构建未启用 MySQL，缺少两个 MySQL 用例和两个依赖 POSIX socketpair 的分段发送用例，新增 Windows 磁盘查询测试。Windows 下 `winServerFdLeak` 会运行重启流程，文件描述符数量断言只在 Linux 生效。Wine 结果不能覆盖原生 Windows、MSVC 或默认压力规模。模拟器负载高时，5 秒连接超时用例曾超过 5050 毫秒上限，隔离网络下保持原阈值连续复测 5 次通过。

复测时保留 `HelloAdapter` 的默认 5 个处理线程。`testDyeing` 要同步回调同一服务，单线程配置会阻塞。一次 `winServerAsync` 异常退出（退出码 5），随后同一程序整组通过，单项连续 4 次通过，缩减线程数后整组连续 2 次通过。未定位这次异常退出的根因。macOS 对相关用例另做了 84 项回归，全部通过。

在上述全量分组验证后，`c9776bd` 只修改了 `test_dyeing.cpp`，按调用前后的差值断言每个日志文件恰好新增 4 行，避免重复执行时统计旧记录。该增量构建仅复测 3 项染色测试，Wine 和 macOS 各自同进程连续 5 轮通过。在同一个 Wine 环境再次启动进程时，原构建和增量构建各有一次打印通过并写出 XML 后仍未退出，最终超时（退出码 124）。两次均未计入通过记录，退出卡住的原因仍待定位。

本地记录保存在 `cpp/build/unit-results/20261216-wine-rpc/`，不纳入版本控制。`results.tsv` 可按批次和组名对应 XML，`attempts.tsv` 和 `logs/` 保留调试与重试记录。

#### Wine 退出问题专项复测

TarsCpp `d21f9f7` 修正了测试回调中的计数器生命周期问题。回调在完成断言后才报告完成，避免测试线程离开作用域后回调仍读取栈上的计数器。此前退出码 5 的现场没有调用栈，无法确认是否只由该竞态引起。

染色测试超时的线程栈显示，退出线程在 `TarsLoggerThread::terminate` 中等待日志锁，后台线程在 `RemoteTimeWriteT::sync2remote` 中等待远程调用。原测试并未为每个用例启动模拟日志服务。修复后每项测试都先启动模拟服务，结束时依次刷新本地、远程队列，再停止模拟服务。仅调整测试进程末尾的关闭顺序仍有 2/10 次超时。

在上述构建目录中可单独复测，保留 `hello.conf` 默认线程数。每次独立启动都检查进程退出码，避免仅凭 GoogleTest 输出判断成功。

```sh
set -e
for i in $(seq 1 20); do
  timeout -k 5 60 wine ./rpc.exe --gtest_filter='HelloTest.Dyeing*' --gtest_output="xml:dye-$i.xml"
done
TARS_TEST_RPC_COUNT=1000 timeout -k 5 240 wine ./rpc.exe --gtest_filter=HelloTest.winServerAsync --gtest_repeat=3 --gtest_output=xml:win-async.xml
```

专项验证使用不带诊断代码的 `rpc.exe`，SHA-256 为 `436d34ea57108dfe5c32fab0836a58bdf251b042cc5785969f2092c9aa409849`。4 个独立 Wine 环境各串行启动 5 次染色组，20 次均通过。另有单项重复与混合组复测。合计每个染色用例 29 次，`winServerAsync` 27 次，其中 3 次使用默认请求量，其他轮次设置 `TARS_TEST_RPC_COUNT=3`。本地明细在 `cpp/build/unit-results/20261216-wine-exit/`。本轮只复测相关用例。

#### 2026-12-16 Wine 全量复测

TarsCpp `a2e313e` 的同一份 Windows x64 程序在 9 个隔离环境中分 65 组运行，全部正常退出。按注册名去重后通过 392/392 项，其中 RPC 114 项、其他测试 278 项。逐项检查了 XML 完成状态，无跳过。SHA-256 为 `31f188c8343ecea36de487b1a306c21c3d284a6dad6b55c59421907fed60dec7`。

首轮将通知和服务重启组放进了连接超时测试使用的受限网络，两个分组超时。复测将本地服务移回回环网络，保留原分组超时限制。`UtilEpollTest.OUTEvents` 曾因固定等待 5 毫秒和跨线程计数不同步而失败，断言提前返回又导致事件循环无法结束。修复后先等待初始可写事件，再逐轮检查 100 次重新注册，各需恰好一次回调，并保证循环退出。Wine 与 macOS 各追加连续 30 轮通过。

沿用上文的缩减负载配置，染色测试保留默认处理线程数。首轮与最终记录分别位于本地 `cpp/build/unit-results/20261216-wine-full-d21f9f7/` 和 `cpp/build/unit-results/20261216-wine-full-a2e313e/`。`results.tsv` 按批次和组名关联 `xml/`，`attempts.tsv` 记录进程退出码，`logs/` 保留实际运行参数和完整输出。

#### 2026-12-17 Wine 默认负载全量复测

TarsCpp `2b54dce` 使用 MinGW x64、OpenSSL 1.1.1l 和 GoogleTest 1.10.0 重新构建 Windows 测试程序。程序 SHA-256 为 `f0ef93c2f9a0345b1e79376187c876b801858043efa4f5809ae7fcdb5403f803`。使用原版 `hello.conf`，未设置 `TARS_TEST_RPC_COUNT`。常规 RPC 请求量为 1000，`testCommunicator` 为 10000，异步 UDP 为 100。

Wine 10（Linux x86_64 隔离虚拟机）分组执行 331 项，Wine 11（macOS）串行执行 61 项。69 个进程退出码均为 0。逐项比对注册清单及 XML，114 项 RPC 与 278 项其他测试全部通过，无重复、跳过、禁用或失败。此结果仅覆盖 Wine，原生 Windows 仍待验证。

首轮 `UtilEpollServerTest.RunUdp` 异常退出，三次诊断在第 27、3、18 轮捕获相同调用栈。UDP 在协程调度器尚未全部注册时到达，接收队列检查第 0 个调度器后可能解引用另一个空指针。单条和批量入队现均原子读取目标调度器，持有引用直到通知完成。修复后另用三个独立 Wine 10 环境各重复 40 轮，120 次均通过。macOS 原生另跑 `UtilEpollServerTest.*` 10 轮，70 次均通过。

本地记录位于 `cpp/build/unit-results/20261217-wine-default-2b54dce/`。`results.tsv` 按批次和组名关联 XML，`attempts.tsv` 记录退出码。`initial/` 保留旧版失败及诊断记录，`stress/` 保留修复后的重复测试，均不计入 392 项。

#### 2026-12-16 Wine 默认负载 RPC 复测

TarsCpp `13d1d3e` 在同一份 MinGW x64 测试程序上通过全部 114 项 RPC 测试。Wine 10（Linux x86_64 隔离虚拟机）执行 53 项，Wine 11（macOS）串行执行 61 项。63 个进程均正常退出，XML 中无失败或跳过。SHA-256 为 `f6f1da510cc36ec34e011c73144cefc283a7ccabb9c5c5059b7975ae3e7d8971`。

本轮未设置 `TARS_TEST_RPC_COUNT`，未修改 `hello.conf`。常规负载为 1000 次，`testCommunicator` 为 10000 次，异步 UDP 保留专用的 100 次。连接超时用例单独使用丢包环境。其余本地服务使用回环网络。每个批次均检查程序、配置文件哈希和注册清单。

初次运行时部分异步请求在建连阶段超时。测试辅助方法 `checkASync` 现在与 `checkSync` 一样，在提交请求前执行一次 `tars_ping()`。这会预先建立连接，保留原业务请求量和超时阈值。异步 HTTP 异常回调会报告测试失败并完成计数，避免等待线程永久阻塞。两项修改只涉及测试代码。

本地记录位于 `cpp/build/unit-results/20261216-wine-rpc-default-13d1d3e/`。`results.tsv` 对应各组 XML，`attempts.tsv` 对应退出码，`logs/` 保存参数和原始记录。批次 `ph`、`pi` 使用 Wine 11，其余使用 Wine 10。`initial/` 留存修复前与中间版本的测试记录，含超时、内存不足和切换执行环境时中止的批次，均不参与最终统计。

### Windows 离线验证包

#### TarsCpp x64 默认负载全量验证

2026-12-17，TarsCpp `2762d06` 在 macOS 的同一个 Wine 11.0 前缀中执行一次 `wine cmd /c run-tests.cmd --ci`。默认负载下 69 组全部正常退出，耗时 21 分 58 秒。注册清单与 69 份 XML 逐项匹配，114 项 RPC 和 278 项其他测试全部通过，无跳过、重试或复用。Windows 原生运行仍待验证。

Windows 同步客户端在发起连接后注册事件。异步连接等待期间按递增间隔检查 `SO_ERROR`，在 Wine 漏报连接拒绝时及时通知调用方，保留原超时期限。查询当前进程工作集使用 `GetCurrentProcess()`。原 6 项失败用例连续通过 100 轮，记录见本地 `cpp/build/unit-results/20261217-wine11-2762d06/back.log`。同目录的 `summary.log` 和 `results.tsv` 仅记录独立全量运行。

本地包 `cpp/build/TarsCpp-Windows-x64-2762d06.zip` 与同名 `.sha256` 校验文件配套使用。解压到可写的短路径，双击 `run-tests.cmd`，自动化使用 `run-tests.cmd --ci`。该入口直接调用包内的 Windows x64 运行器，无需 PowerShell。成功时退出码为 0，`results/<时间-随机后缀>/summary.log` 末行应为 `PASS Windows x64 392/392 (114 RPC)`。每组保留标准输出、错误日志和可用的 XML。请勿多开。

运行器核对程序、测试配置和证书摘要，检查注册清单后串行执行 69 组，清除子进程的请求量和 GoogleTest 环境覆盖。保留外部 HTTP、下载和连接超时用例。无需联网安装工具，但完全断网或连接被立即拒绝时可能无法全部通过。详见包内 README.txt。测试用证书与密钥仅限隔离测试环境。

打包机使用 Go 1.23 或更高版本编译运行器（本次使用 1.25.6）。使用已有的 Wine 全量结果目录重新打包，要求 TarsCpp 当前提交和对应的 Windows 程序及测试资源一致。未指定 `--unit-results` 时仍只生成编译器验证包。

```sh
python3 -B scripts/compat/package-windows.py protoc/dist/v1.1.0-dev.2 \
  cpp/build/TarsCpp-Windows-x64-2762d06.zip \
  --unit-results cpp/build/unit-results/20261217-wine11-2762d06
```

原包在 Wine 11 的 PowerShell 占位程序下直接返回 0，未生成结果。修订版将清单摘要写入运行器，逐组核对进程退出码及 XML，区分大小写，按用例统计通过数。修改配置文件会导致校验失败并返回 1。可用 `go test scripts/compat/windows/run-tests*.go` 运行汇总逻辑回归测试。

仅需复测时，将可信的完整失败记录目录复制到解压目录下的 `previous`，执行 `run-tests.cmd --ci --retry-failed previous`。运行器验证清单摘要、注册列表、分组状态及通过组的 XML，重新执行失败组，并将结果另存。复测汇总使用 `REUSED` 标注复用组，合并通过时末行为 `PASS combined 392/392 (114 RPC)`。每次独立全量验收均应省略复测参数。

##### 旧版 2b54dce-r2 验证记录

2026-12-17 在 macOS 的 Wine 11 下执行修订包的 `run-tests.cmd --ci`，69 组共 392 项全部执行。独立核对 XML，386 项通过，6 项失败，进程返回 1。失败包括 `rpcFailsFastWhenConnectionRefusedSync`、`rpcFailsFastWhenConnectionRefusedAsync`、`rpcFailsFastWhenConnectionRefusedConcurrently`、`rpcHashUsesHealthyEndpointWhenOtherEndpointRefused`、`RunEnableManualListen` 和 `testGetPidMemUsed`。本机 Wine 11 将回环连接拒绝报告为超时，进程内存查询未返回正值。

使用相同 ZIP 在 Linux x86_64 虚拟机的 Wine 10 下执行复测入口，保留原请求量和断言。3 个失败组共 154 项全部通过，另 66 个通过组复用 238 项。跨环境合并为 392/392。该结果不代表单一 Wine 环境或 Windows 原生全量通过。完整运行和复测记录分别在本地 `cpp/build/unit-results/20261217-wine-oneclick-2b54dce/wine11/` 和 `wine10/`，`results.tsv` 按用例标明采用的验证环境。

#### 编译器验证

```sh
python3 -B scripts/compat/package-windows.py protoc/dist/v1.1.0-dev.2 tarsc-windows-check.zip
```

打包程序要求输出文件不存在。包内包含七个平台的锁定 ZIP，用于完整 SDK 测试。解压到可写的 NTFS 目录，双击 `verify.cmd`，或在命令行运行 `verify.cmd --ci`。检查 `result.log` 的最终 PASS 和平台名。基础验证使用 Windows PowerShell 5.1，无需 Python。可选完整测试见包内 README.txt。

本机已校验新版 ZIP 和程序摘要并在 macOS 解压运行分发及安装脚本测试。前一候选版的相同验证脚本还完成 PowerShell 7.4 语法检查。另在 Linux x86_64 上用 Linux 版工具替代 Windows 安装和可执行文件，验证了三种入口的 21 项文件比对、C++ 头文件生成与卸载。Windows x64 和 ARM64 原生执行均待对应主机验证。

### 从本地提交复现候选包

使用 Go 1.25.6，在 Tars 根目录执行。锁固定编译器的提交和构建时间。该提交包含可选 Protobuf 插件修复和 C++ 路由键传递修复。

```sh
set -e
tmp=$(mktemp -d)
git clone --no-local --no-checkout ./protoc "$tmp/src"
git -C "$tmp/src" checkout --detach f289ab1e562439d6fef2057fcb0d0a4e2fdb915a
(cd "$tmp/src" && TARSC_VERSION=1.1.0-dev.2 TARSC_BUILD_DATE=2026-12-16T09:52:25Z bash build.sh "$tmp/dist")
cmp cpp/tarsc.lock "$tmp/dist/tarsc.lock"
cmp cpp/tools/tarsc-compat.sha256 "$tmp/dist/tarsc-compat.sha256"
sh scripts/install-tarsc.sh --assets "$tmp/dist"
```

## v1.0.0 历史验收记录


2026-12-16，本地分支 `codex/tarsc-v1`。使用已发布的 v1.0.0 编译器，版本信息中的源码提交为 `11337a6`。本轮未修改发布包、标签或远程分支。

## 对现有项目的影响

首次生成代码前安装一次锁定版本的宿主机工具。已有匹配版本时可以直接构建。各仓库的安装脚本共用缓存，语言库保留原来的命令入口。只在历史版本回归测试中编译旧工具。

```sh
# 在 Tars 根目录执行。独立 SDK 按本仓库 README 的路径操作。
sh scripts/install-tarsc.sh
sh scripts/install-tarsc.sh --resolve
```

Windows 对应入口为 `./scripts/install-tarsc.ps1`。离线安装使用 `--assets 目录` 或 PowerShell 的 `-Assets 目录`。若旧环境设置了 `TARSC_EXECUTABLE` 或 `TARSC_BIN`，需确保它们指向匹配的可执行文件。构建不会自动联网替换工具。

- C++ 可以继续使用 `tars2cpp` 和 `gen_tars`。安装的 CMake 模板会传递 SDK 的共享指针选项。更换指针模式后请重新配置并编译依赖方，不能混链两种模式的目标文件。
- Java、Kotlin、Go、Rust 保留 Gradle、Make、`go generate` 和 Cargo 入口。Go 项目仍需在 PATH 提供 `tars2go` 启动器。
- Python wheel 保留 `tars2py`、`tars2python`。升级后按 Python README 重新生成服务端代码以使用新版 TUP 和 JSON 分发。Node.js、Web 和 PHP 示例仍可执行项目自带的生成脚本。

## 复测

在完整的 Tars 检出目录执行。验收脚本需要 macOS 或 Linux、Bash、Python 3 和对应的开发工具。使用同一批发布资产，包含 `tarsc.lock`、各平台 ZIP 和 `tarsc-compat.tar.gz`、`tarsc-compat.sha256`。默认资产目录为 `protoc/dist`。

```sh
export TARSC_ASSETS=/path/to/release-assets
./scripts/test-compat.sh install
./scripts/test-compat.sh cpp
./scripts/test-compat.sh legacy
./scripts/test-compat.sh all
```

可以单独执行下表任一组。`all` 保留原来的 12 组检查。需要专用运行环境的平台组在下文单独执行。每次运行创建一个临时结果目录，保留 `versions.txt`、`results.txt`、分组日志和构建目录，便于失败后排查。任一组失败都会返回非零状态。检查完可删除本次结果目录。默认并行编译数为 4，可设置 `JOBS`。C++、Framework、Node RPC 和跨语言工程使用 Git 提交导出，部分示例及测试脚本直接读取工作区。复测修改前先确认各仓库 HEAD 和工作区内容。

| 分组 | 验收内容 | 本轮结果 |
| --- | --- | --- |
| install | 编译器 Go 测试、缺失提示、镜像下载、离线复用、完整性和并发安装 | 通过 |
| cpp | 历史和当前回调、双向 RPC、SDK 移动后编译链接和增量生成 | 两种指针模式通过 |
| java | Gradle 离线生成、增量、错误摘要拒绝、Kotlin RPC 和新旧 Java 互调 | 通过 |
| go | 安装启动器、Make、go generate、EchoTest、新旧互调 | 通过 |
| rust | Cargo 离线锁定构建、增量、错误摘要拒绝和新旧互调 | 通过 |
| python | wheel 两个命令、保留已有初始化文件、真实响应包、同步异步回调、TUP 和 JSON | 通过 |
| nodejs | npm ci、仓库 RPC 单测、JS/TS 双向互调、Web 代理重建 | 19 项单测和互调通过 |
| php | 请求包、默认值、字节符号、Push、字符串输出、新旧 PHP 代理和 TUP | Linux ARM64 两种 char 模式各 5 项 PHPT 和 RPC 通过 |
| framework | 使用嵌套 TarsCpp 生成 FRAMEWORK-PROTOCOL | 通过 |
| tup | C/C++ 默认、有符号、无符号 char，macOS 额外运行 Objective-C 枚举、Swift 和 Foundation | 通过 |
| legacy | 原版 C++ QuickStartDemo，旧命令，C 编解码字节和原生生成结果比对 | 4 种构建产物组成 16 对，分别验证同步、异步、同步 TUP、异步 TUP，共 64 项通过 |
| interop | C++、Go、Java、Rust 编解码、常规 RPC 及 Push | 34 个样本共 272 项基线检查，16 对各 33 项编解码，RPC 和 Push 均为 16/16 |

## 测试环境和边界

- 需要本地保留 `protoc/test/compat/runtimes.lock` 和脚本中引用的历史提交。历史 C++ 示例固定监听 `127.0.0.1:8999`，端口占用会使测试失败。其余示例在临时目录修改地址、依赖路径或配置，不覆盖开发者源码。
- 本次主机为 macOS ARM64，使用 CMake、C++17、Flex、Bison、Go、JDK 21、Gradle 和 Cargo。先准备 Gradle 及 Cargo 的离线依赖。Python 使用从本分支构建的 CPython 3.13 wheel，运行前激活对应虚拟环境。可指定 `LEGACY_TARS2PY`、`LEGACY_TARS2NODE`，否则从旧源码构建。
- Node.js 需要 npm 依赖源或缓存。可用 `NODE_TEST_ROOT` 指定已有 TypeScript 和 @types/node 的 npm 前缀。RPC 单测使用仓库锁文件安装依赖。旧版依赖仍会有弃用警告。
- PHP 默认使用本机 PHP、phptars 和 Composer。设置 `TARS_PHP_IMAGE` 可在本地 Linux 镜像内断网编译两种扩展。镜像需有 Bash、C 编译器、PHP CLI、开发头文件、php-config、run-tests.php、Composer、sockets 和安装脚本所需工具，且不预加载 phptars。本次使用 PHP 8.2。
- 另行验证了 Framework 的全量 Release 构建，启用 MySQL，关闭 SSL 和 GZIP。Java 的 `:interop:test` 独立通过 16 对互调，Rust 平台服务测试 8 项通过，Go Push 测试通过。Linux ARM64 容器中验证了编译器镜像和 C/C++ 的三种 char 模式。

## 平台补充验收

以下结果使用同一批 v1.0.0 发布资产。命令均从根目录执行，Unix 示例沿用上文的 `TARSC_ASSETS`。发行包检查需要锁文件列出的全部 ZIP。

### Linux x86_64

在 Apple Silicon 上通过 Docker 的 linux/amd64 环境运行 Ubuntu 22.04，CMake 识别的目标处理器为 x86_64。使用 Linux 版发布程序完成安装、离线解析、并发安装、摘要拒绝、9 个旧命令入口、生成及卸载。C/C++ 默认、signed char、unsigned char 三种模式均通过。编译 TarsCpp Release 并移动安装目录后，带空格路径的客户端和服务端编译链接、IDL 修改后再生成和无修改增量构建均通过。

```sh
./scripts/test-compat.sh linux-x86_64
```

本轮使用断网容器。通过 `TARS_GTEST_ARCHIVE` 指定已缓存的 `gtest.fixed-1.10.0.tar.gz`，由 CMake 校验。此组使用默认指针模式，关闭 SSL、GZIP 和 MySQL。

### Android

在临时 Android 14 API 34 ARM64 模拟器上运行。Gradle 构建本分支的 tars-codec 和 tars-android，使用 `--android_out=client` 生成代理，经 javac、D8 编译后用 adb 在 ART 上执行。Android 客户端向 C++、Go、Rust、Java 服务端分别发起普通调用和 Push 测试，4/4 通过。包含原有四语言客户端的矩阵合计 20/20。另用 TarsJava 流适配旧版 tars2android 模型，JVM 编解码字节与 C 一致。

```sh
# 选择已启动的 Android Studio 模拟器，客户端通过 10.0.2.2 访问宿主机服务。
export TARS_ANDROID_SERIAL=emulator-5584
export ANDROID_JAR="$ANDROID_HOME/platforms/android-34/android.jar"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/build-tools/34.0.0:$PATH"
./scripts/test-compat.sh android
```

此组需要前述 C++、Go、Java 和 Rust 构建环境。模拟器序列号按 `adb devices` 调整。未覆盖 Android 实体机、APK 安装和 Android 服务端。

### C#

本轮使用 Mono 6.13 和 Roslyn。原生生成代码已实际编译、执行编解码和本地分发，额外示例可编译成 DLL。旧命令模式生成的代码与仓库 Tup.Tars 运行库共同编译，通过常量默认值、旧 LIST 字节数据读取和 SIMPLE_LIST 写回检查。C#、Tup.Tars 与 C 输出字节完全一致。此组不依赖 Apple 工具链。

```sh
# PATH 提供 mono 和 csc。若只提供 csc.exe，可设置 CSC_EXE 为其绝对路径。
./scripts/test-compat.sh csharp
```

未覆盖远程 C# RPC、Windows .NET CLR 或 Unity IL2CPP。

### Windows

本地核对了 x64 和 ARM64 两个 ZIP 的 SHA-256、唯一文件名、可执行文件摘要和 PE 架构。损坏的 ZIP 被拒绝。9 个 SDK 入口的安装脚本与被测 PowerShell 脚本一致，锁文件与发布锁一致。

本轮还在 QEMU x86_64 Linux 虚拟机中的 Wine 10 上执行了校验过的 Windows x64 发布程序。检查了版本命令、带空格的输出目录、C# 原生及旧命令生成、Android 旧命令生成。`tars2cpp.exe` 和 `tarsc.exe --compat=tars2cpp` 为同一份 Sample.tars 生成的头文件 SHA-256 相同。此项仅验证 x64 命令行兼容性，未在 Wine 中执行 Windows 安装器。

原生执行证据来自 v1.0.0 标签 `11337a6` 的既有 [Windows Server 2025 x64 作业](https://github.com/TarsCloud/protoc/actions/runs/49742913431/job/153236710004) 和 [Windows 11 ARM64 作业](https://github.com/TarsCloud/protoc/actions/runs/49742913431/job/153236709999)。两者均通过发行包及 PowerShell 安装脚本测试，包括缓存、完整性、旧命令、生成和卸载。该次工作流失败的是后续 Homebrew 推送步骤。核对过当前分支与标签的编译器源码、安装脚本及这两项测试，内容无差异。

```powershell
# 在对应架构的 Windows 主机执行，使用 Python 3.12。
python scripts/compat/windows.py C:\Tars\assets
```

在其他系统可以显式指定 `python3 scripts/compat/windows.py "$TARSC_ASSETS" --packages-only`。未指定此参数时，非 Windows 主机会返回非零状态。以上记录不覆盖当前分支的 Windows MSVC 全量构建、WinGet 在线安装或新提交的 Windows 原生复跑。
