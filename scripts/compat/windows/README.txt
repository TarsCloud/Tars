Tars 编译器 Windows 离线验证

请校验 ZIP 的 SHA256，将整个目录解压到可写的本地 NTFS 目录，再双击 verify.cmd。
适用 Windows x64 / ARM64，需要系统允许执行 Windows PowerShell 5.1 脚本。
无需管理员权限、Python、联网或预装 tarsc。不要在 ZIP 预览窗口直接运行。

基础验证
  验证两个 Windows ZIP 的摘要，按本机架构执行 PowerShell 离线安装和解析，
  核对程序版本和提交，安装 tars2case 与 tars2cpp 别名。
  对 tars2case、tarsc case 和 tarsc --compat=tars2case 分别执行普通、JSON、Web 生成，
  每个入口比对 7 个文件的 SHA256，再生成 C++ 头文件并卸载临时别名。
  工具和输出文件位于独立临时目录，验证结束后清理。不会修改系统 PATH。
  命令行自动化可执行 verify.cmd --ci，其退出码应为 0。
  请保留 result.log。最后一行应包含 PASS Windows native smoke 和实际平台名。
  一台机器只验证本机架构，两个架构的原生结论需要分别执行。
  如果系统策略禁止运行脚本，请按组织的脚本签名或审批流程处理。

扩展回归（可选）
  如已安装与系统架构一致的 Python 3.10 或更高版本，在解压目录的 cmd.exe 中运行
  python -B scripts\compat\windows.py assets > full.log 2>&1
  echo %ERRORLEVEL%
  退出码应为 0。包括七平台离线 SDK 组装、并行安装、缓存、别名冲突与卸载。
  安装器测试使用本机 127.0.0.1 临时 HTTP 镜像，不需要互联网或第三方 Python 库。
  请一并保留 full.log。两套测试均不执行 MSVC 编译或 WinGet 线上安装。
