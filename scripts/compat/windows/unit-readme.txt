TarsCpp Windows x64 默认负载验证

将整个 ZIP 解压到可写、路径较短的本地目录，例如 C:\TarsCheck。
双击 run-tests.cmd 运行全部 392 项。自动化执行 run-tests.cmd --ci，成功退出码为 0。
verify.cmd 单独检查编译器，不能代替 run-tests.cmd。

需要 Windows x64。run-tests.cmd 直接调用包内的 runner.exe，无需 PowerShell。
包内是 MinGW 构建的 x64 程序，无需安装编译器、Python、Wine 或 Docker。
程序、配置和测试证书均在包内。不要导入测试证书或将测试密钥用于生产。
请在隔离测试机运行，避免其他服务占用固定端口，不要并行启动多份测试。
无需联网下载依赖。原始 HTTP、HTTPS 和下载用例会访问 www.qq.com、
www.baidu.com、cdn.tarsyun.com 等站点。完全断网时不能保证全部通过。
proxyConnectionTimeout 尝试连接 111.111.111.11 的 4444 端口，要求超时耗时
至少 5000 毫秒且小于 5050 毫秒。立即拒绝或网络抖动可能导致该项失败。

运行器核验 SHA256 和实际注册清单，清除当前子进程内的 TARS_TEST_RPC_COUNT
及 GTEST_*，按 69 组串行执行 114 项 RPC 和 278 项其他测试。
普通 RPC 为 1000 次，testCommunicator 为 10000 次，异步 UDP 为 100 次。
每组独立工作目录，最多等待 30 分钟。失败后继续执行其余组，不自动重试。
保存 results 下对应时间和随机后缀的目录。summary.log 末行应为
PASS Windows x64 392/392 (114 RPC)
每个实际运行组的 stdout.log、stderr.log 和 result.xml 用于排查。崩溃时 XML 可能缺失。
仅分享所需日志，先检查是否含本机信息。整个工作目录可能包含测试密钥。

复测失败组（可选）
  完整运行失败后，保留原结果目录。例如将其复制到解压目录下的 previous，
  在解压目录的 cmd.exe 中执行
    run-tests.cmd --ci --retry-failed previous
  复测会核对原清单摘要、注册列表、每组状态和成功组 XML，重跑所有失败组。
  仅使用可信的完整运行记录。复测结果另存，不覆盖首次记录。
  REUSED 表示复用已有通过记录。PASS combined 是跨次合并结果，
  单次全量验收仍需直接执行 run-tests.cmd --ci。
