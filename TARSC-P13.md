# 安装和更新共享的 tarsc 编译器

当前 SDK 锁定 tarsc v1.1.5。首次安装默认从 [CNB Maven](protoc/docs/release.zh.md#cnb-maven-镜像) 下载，也可指定包含同版 ZIP 的离线目录。运行 `bash scripts/check-tarsc-cnb.sh` 可逐个验证九个 SDK 的下载、离线解析和代码生成。

## 首次构建

正常构建和 IDL 生成时会按需安装编译器。设置环境变量 `TARSC_AUTO_INSTALL=0` 可仅使用现有工具，设置 `TARSC_OFFLINE=1` 可禁止下载。也可从 Tars 总仓库、独立 TarsCpp 或 TarsJava 的根目录执行下列命令预装。

| 环境 | 安装 | 指定同批 ZIP 所在目录 |
| --- | --- | --- |
| macOS、Linux | `sh scripts/install-tarsc.sh` | `sh scripts/install-tarsc.sh --assets /path/to/assets` |
| Windows PowerShell | `.\scripts\install-tarsc.ps1` | `.\scripts\install-tarsc.ps1 -Assets C:\Tars\assets` |

安装脚本只处理构建主机的工具，交叉编译时也按主机选包。无需管理员权限、Go 或手动修改 PATH。Unix 版使用 sh、awk、shasum 或 sha256sum，首次解压需要 unzip，网络下载需要 curl。Windows 使用 PowerShell 和 .NET。若组织策略限制脚本执行，可通过合规渠道取得并校验程序后设置 `TARSC_EXECUTABLE` 的绝对路径。

安装完成后，当前终端即可使用原构建命令。验证 C++ 可在总仓库执行 `cmake -P cpp/cmake/CheckTarsc.cmake`，Java 可在 java 目录使用 JDK 21 执行 `./gradlew checkTarsc`。只运行已经编译好的服务时无需安装。

脚本将路径写到标准输出，直接使用编译器时可以运行：

```sh
compiler=$(sh scripts/install-tarsc.sh --resolve)
"$compiler" --version
```

PowerShell 用 `$compiler = .\scripts\install-tarsc.ps1 -Resolve`，然后执行 `& $compiler --version`。需要全局命令和版本切换时可选用 [tarsc 管理式安装](protoc/docs/distribution.zh.md)。脚本不会切换全局默认版本或安装旧别名。

## 使用本地 ZIP 目录

将匹配版本和构建主机的 ZIP 直接放入指定目录。例如 Linux x86_64 可使用 `tarsc-1.1.5-linux-amd64.zip` 或 `tarsc-v1.1.5-linux-amd64.zip`。无需解压。配置后重新执行原构建命令。

```sh
export TARSC_ASSETS_DIR=/opt/tianshu/deps
export TARSC_OFFLINE=1
```

```powershell
$env:TARSC_ASSETS_DIR = 'C:\Tars\assets'
$env:TARSC_OFFLINE = '1'
```

已验证的本机程序和缓存优先。需要安装时，显式 `--assets` 或 `-Assets` 优先于环境变量，指定目录缺包时直接报错。仅设置 `TARSC_ASSETS_DIR` 时，缺包会继续按原规则查找或下载。上例的 `TARSC_OFFLINE=1` 禁止下载，允许联网时可省略。两种文件同时存在时优先使用带 `v` 的锁文件名。校验失败时请替换损坏的包，安装器不会自动跳过它。

## 各项目入口

| 项目 | 安装脚本相对位置 | 原命令 |
| --- | --- | --- |
| C++、Java、Rust | `scripts/` | CMake、Gradle、Cargo |
| Framework、Python 源码 | `tarscpp/scripts/` | CMake |
| Python wheel | 包内 `tars/scripts/` | `tars2py`、`tars2python` |
| Go | TarsGo 下的 `tars/tools/tars2go/scripts/`，已安装启动器也可运行 `tars2go --install-tarsc --assets /path/to/assets` | `tars2go` |
| Node.js | `@tars/nodetools-cli/scripts/` | 新模板的 `npm run generate` |
| Web | `rpc/proxy/scripts/` | 两个 `create.sh` |
| PHP | `phptars/tars2php` 包的 `scripts/` | Composer 原入口 |

默认开发包不携带各平台编译器。Go 启动器只嵌入锁和脚本。Python wheel 只附带安装脚本和锁，不再复制编译器。C++ 原生构建和安装仍会产生用户已有的兼容命令，tars2case、解析库及可选的 pb2tarscpp 继续从兼容源码构建。

## 查找、安装和回退

1. 构建入口调用 `--ensure`（PowerShell 用 `-Ensure`），先检查本机。`--resolve` 和 `-Resolve` 始终只检查本机。显式指定 TARSC_EXECUTABLE 或旧变量 TARSC_BIN 时，路径必须绝对、可执行且匹配锁。错误或冲突需要修正或取消变量。
2. 未指定路径时校验 PATH 中的 tarsc，再校验 `~/.tars/versions/<版本>/<主机>/<二进制摘要>/`。Windows 使用用户目录。可用 TARSC_CACHE_DIR 指向共享缓存，建议使用绝对路径。不同项目锁定不同版本时可以共存。
3. 缺少匹配版本时默认自动安装。手动安装不受 `TARSC_AUTO_INSTALL` 限制。脚本用随可信源码分发的 tarsc.lock 验证 ZIP 的 SHA-256 和解压后的程序摘要，再调用 `share --lock` 写入缓存。重复执行复用校验通过的程序。锁文件使用 cmd/package 生成的标准缩进格式，请勿手动压缩或重排。
4. 离线使用 `TARSC_OFFLINE=1` 并指定本地资产目录。镜像设置 `TARSC_MIRROR`，按 `<根地址>/v<版本>/<文件名>` 提供 ZIP。未发布的开发版本可使用总仓库相邻的 protoc/dist。不同构建即使版本字符串相同也可能摘要不同。需要回退时恢复上一个受信的锁和对应安装脚本，并使用同批 ZIP。
5. 清理旧缓存前确认没有其他项目依赖对应摘要。旧 SDK 与旧发行包仍保留各自行为。

## 系统安装

[发布页](https://github.com/TarsCloud/protoc/releases)提供各架构的 ZIP、签名和校验文件。详见[安装与发布指南](protoc/docs/release.zh.md)。

| 系统 | 安装方式 |
| --- | --- |
| macOS、Linux | 运行 `brew tap tarscloud/tap` 和 `brew install tarscloud/tap/tarsc` |
| Debian、Ubuntu | 首次按安装指南检查并运行 `install-apt.sh` 配置签名源，之后可用 `sudo apt-get update && sudo apt-get install tarsc` |
| Windows | 下载对应架构的 ZIP，或在 WinGet 收录后使用 `winget install --id TarsCloud.Tarsc -e` |

系统渠道提供的最新版可能与项目锁定版本不同。如果摘要不匹配，请运行项目安装脚本，保留多个版本并存。

## 更新 SDK 版本

1. 从已验证的正式发布中取得旧版和新版资产，分别放入两个目录。保留各自的 `tarsc.lock`、签名、七个 ZIP、`checksums.txt`、`tarsc-compat.tar.gz` 和 `tarsc-compat.sha256`。核验签名和摘要后再同步。
2. 在总仓库根目录运行 `bash scripts/sync-tarsc.sh OLD_DIR NEW_DIR`。脚本先核对各项目旧锁及兼容源码包，再同步新锁、C++ 兼容包和 [protoc/scripts](protoc/scripts) 中的安装脚本。请确保检出的安装脚本与新版发布一致。
3. 运行 `bash scripts/check-tarsc.sh NEW_DIR` 检查九处锁文件、安装、缓存复用和异常处理。
4. 运行 `bash scripts/package-tarsc.sh NEW_DIR OUTPUT_DIR` 生成九个开发包和独立的离线资产目录。输出目录必须尚不存在。离线安装只需提供对应主机的 ZIP。
5. 先提交最深层的模块，再更新其父仓库的子模块指针，最后更新总仓库。需要回退时恢复对应提交及版本锁。
