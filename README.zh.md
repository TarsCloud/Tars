[Click me switch to English version](README.md)

# Readme.md

# Tars

- Twitter: [@TarsCloud](https://twitter.com/TarsCloud)
- [Mailing List](https://groups.google.com/g/tars-foundation-information)
- [官网](http://tarscloud.org/)
- [新闻](https://tarscloud.org/feed/newsroom)
- qq技术交流群群：733605310, 579079160(满), 669339903(满)
- 微信公众号: TarsCloud
- [更多联系方式请点击](https://tarscloud.org/about/contacts)

## 简介

Tars这个名字取自于电影"星际穿越"中的机器人，它是基于名字服务使用Tars协议的高性能RPC开发框架，配套一体化的运营管理平台，并通过伸缩调度，实现运维半托管服务。

Tars是腾讯从2008年到今天一直在使用的后台逻辑层的统一应用框架TAF（Total Application Framework），目前支持C++,Java,PHP,Nodejs,Go语言。该框架为用户提供了涉及到开发、运维、以及测试的一整套解决方案，帮助一个产品或者服务快速开发、部署、测试、上线。 它集可扩展协议编解码、高性能RPC通信框架、名字路由与发现、发布监控、日志统计、配置管理等于一体，通过它可以快速用微服务的方式构建自己的稳定可靠的分布式应用，并实现完整有效的服务治理。

目前该框架在腾讯内部，各大核心业务都在使用，颇受欢迎，基于该框架部署运行的服务节点规模达到上万个。

Tars详细介绍参见 [目录](https://tarscloud.github.io/TarsDocs/SUMMARY.html)。

## 统一 IDL 编译器

子模块 [protoc](protoc/README.zh.md) 提供多语言编译器 tarsc。构建时默认按需安装，设置 `TARSC_AUTO_INSTALL=0` 可关闭。手动预装可执行 `sh scripts/install-tarsc.sh`（Windows PowerShell 用 `.\scripts\install-tarsc.ps1`）。[安装、离线使用和版本切换](TARSC-P13.md)

[从 hello.tars 生成代码](docs/dev/tarsc.md) · [各项目安装入口](TARSC-P13.md#各项目入口) · [迁移与回退](docs/dev/tarsc-migration.md)

## 安装 

1. 如果你是新手安装Tars, 请务必阅读部署的整体的说明 [installation](https://tarscloud.github.io/TarsDocs/installation)
2. 如果你是第一次部署, 建议采用源码部署熟悉系统 [source](https://tarscloud.github.io/TarsDocs/installation/source.html)
3. 如果你比较熟悉, 可以采用docker部署 [docker](https://tarscloud.github.io/TarsDocs/installation/docker.html)


### 支持平台

目前运行的操作系统平台如下：

* Linux
* Mac(>=2.1.0 support)

### 支持语言

目前支持的开发语言如下：

* C++
* Java
* Nodejs
* PHP
* Go

### 版本管理

Tars由多种模块组成, 分散在多个仓库中, 并且基础框架版本和语言版本可以独立发展, 鉴于此, 从2.1.0版本开始, 框架的版本TAG打在TarsFramework仓库上, 不再体现在Tars这个仓库上.

另外各个组件会有自己独立的版本, 当有版本依赖说明时, 各组件会独立说明.


### 跨语言 RPC 测试

[Cross-language RPC 工作流](.github/workflows/rpc-interop.yml) 使用根仓库锁定的 SDK 版本。C++、Go、Rust、Java、Python、PHP、Node.js、TypeScript 和 Kotlin 互为客户端和服务端。Android 客户端在宿主 JVM 上调用这九种服务端，共计 90 个方向。每个方向都测试探活、10 个业务方法和推送。Go 另测异常、超时和协议演进，Python 和 Node.js 另测 TUP 和 JSON 的适用场景。

按工作流准备依赖并设置环境变量后，在根目录执行 `bash scripts/test-rpc-interop.sh`。每个方向的日志和汇总表在 `protoc/test/interop/.logs/`。CI 将它们保存为 `rpc-interop` 构件。测试使用本机 TCP 直连，PHP 使用 CLI 监听器。

### License

Tars的开源协议为BSD-3-Clause，详情参见 [LICENSE](https://github.com/TarsCloud/TarsDocs/blob/master/LICENSE)。

### 参与贡献

如果你有任何想法，别犹豫，立即提 Issues 或 Pull Requests，欢迎所有人参与到 TARS 的开源建设中。
提PR前请先确认签署了 [CLA](https://tarscloud.github.io/TarsDocs/cla.html) 哦。



