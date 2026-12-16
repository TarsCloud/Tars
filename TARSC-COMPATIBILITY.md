# tarsc v1.0.0 开发者兼容性验收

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

可以单独执行下表任一组。每次运行创建一个临时结果目录，保留 `versions.txt`、`results.txt`、分组日志和构建目录，便于失败后排查。任一组失败都会返回非零状态。检查完可删除本次结果目录。默认并行编译数为 4，可设置 `JOBS`。C++、Framework、Node RPC 和跨语言工程使用 Git 提交导出，部分示例及测试脚本直接读取工作区。复测修改前先确认各仓库 HEAD 和工作区内容。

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
- Android 仅使用 JVM 和 TarsJava 流适配验证字节一致性。C# 只检查生成结果。未覆盖 Android 真机、C# 执行、Windows 原生构建、其他 CPU 架构全量构建、数据库部署或线上升级。通过本轮检查不能推断所有第三方业务工程均兼容。
