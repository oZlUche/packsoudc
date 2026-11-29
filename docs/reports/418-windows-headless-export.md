# 418 Windows 一键无界面导出（2026-11-29）

## 目标

检查 Windows 导出配置，提供不打开 Godot 编辑器窗口的一键导出入口。

## 产出

- `tools/export.bat`：双击入口，调用 Windows PowerShell 5.1；保留结果窗口和失败退出码。默认只导出玩家版，`-Variant All` 可保留旧脚本的双版本导出用途。
- `tools/export_windows.ps1`：自动查找引擎，检查匹配模板和预设，无界面导入资源、导出并检查日志及新产物；每阶段默认超时六十分钟。
- `tools/EXPORT_WINDOWS.md`：使用方法、参数、模板位置、日志和分发文件说明。

## 配置检查与决策

本机实际可用的是 `G:/Godot_v4.7.2-stable_win64.exe`（`4.7.2.stable.official.ed1daf0bf`），标准导出模板在 `%APPDATA%/Godot/export_templates/4.7.2.stable/`。旧脚本写死 E 盘 4.7.1，但该版本模板未安装；新脚本优先读取项目最后使用的引擎路径，支持没有 console 伴随程序的 GUI 引擎并可靠等待结束。

现有预设实际名称为“玩家版”和“开发版”，平台均为 Windows Desktop、x86_64；不应把平台名称 `Windows Desktop` 当成预设名称。玩家版使用 release 模板、无 dev 特性；开发版使用 debug 模板和 dev 特性。两者均排除 tests、docs 和 godot_ai，保留游戏依赖的 tools 资源。

本地已有未提交的 `project.godot` 和 `export_presets.cfg` 变更，包括第三个 slice 预设、玩家版内嵌 PCK，以及两个主预设导出路径相同。保留这些用户变更，不纳入 PR；脚本显式把开发版输出到 `build/dev/packsoudc.exe`，玩家版输出到 `build/packsoudc.exe`，不依赖预设默认路径。切片预设不在本次脚本范围内。

输出目录创建 `.gdignore`，避免后续扫描／打包构建产物和日志。已有目录不会被清空，因此内嵌 PCK 配置变化时可能残留旧 `.pck`；分发前按说明核对实际文件。脚本当前针对标准 Windows x86_64 模板，自定义模板和其他架构未覆盖。

## 验证

验证使用 Windows PowerShell 5.1 和当前本地磁盘项目（含上述用户配置），未更改游戏逻辑。

- PowerShell 5.1 语法解析、`git diff --check` 通过。
- 缺失引擎：指定 `C:/missing-godot.exe`，退出 1，未进入导入阶段。
- 模板不匹配：指定旧 4.7.1 引擎，明确报告缺失对应模板，退出 1。
- 误选源码输出目录：`-OutputDirectory assets`，退出 1；未创建源码目录忽略文件。
- 超时：真实导入设置 `-TimeoutMinutes 2`，正确终止进程并返回 1。该阈值用于验证保护机制，正式默认值为六十分钟。
- 真实入口：设置 `EXPORT_NO_PAUSE=1` 后运行 `tools\export.bat -Variant All`，自动选中 GUI 子系统的 4.7.2 引擎；导入完成并成功导出玩家版，未打开编辑器窗口。
- 玩家版：`build/packsoudc.exe`，254,220,504 字节；文件末尾为 `GDPC`，确认当前本地预设的 PCK 已内嵌。SHA-256：`84410e0a3c9262f069b79363764fadf1246f52868a0a240cac77cbde46271eab`。
- 开发版：`build/dev/packsoudc.exe` 103,072,768 字节、`packsoudc.pck` 145,055,976 字节、`packsoudc.console.exe` 87,040 字节，三者均为本次生成。
- 开发版 SHA-256：exe `a96de0c295ef209a8078d3e9c1f57ad60f8e0eacb44bba1688f7e95b552978d4`；PCK `b3e2fedc4b3de737db1bce7c79bccc4516d0eafed3156cc9018bd5ed5b6267ca`；控制台包装器 `a51ef631506b6f5152775baddaf3cefa19210127203645c5a987002c26474bb4`。
- 一键 bat 完整流程最终退出码 **0**，最终运行日志中 `SCRIPT ERROR:`／`ERROR:` 匹配数 **0**。日志前缀为 `build/export-logs/b762cecd86164035b8357fe23a78248a-`；quiet 模式下无普通输出，错误仍单独捕获。全部产物和原始日志保留本机，不上传游戏二进制。

测试工具问题：默认终端沙箱初始化失败，改用获准的沙箱外执行；初轮无界面导入日志输出不充分，增加 stdout/stderr 独立日志。Windows PowerShell 5.1 异步进程的退出码可能为空，已通过保留进程句柄并等待结束修复，并以成功的真实玩家版导出验证。首次导入和逐文件打包耗时较长，增加阶段提示与可调超时，最终使用 quiet 模式减少逐文件输出；未据此断言性能优化效果。初轮手动中止的进程退出 -1 属于本次排查，不是游戏故障。

上面的缺失引擎／缺失模板／源码输出目录／短超时属于预期负向用例，不是游戏问题。此次是导出链路验证，未进行游戏画面、操作、存档和全量玩法回归；不据此认定游戏运行无缺陷。

## 遗留与下一步

用户可双击 `tools/export.bat` 导出玩家版；需要开发包时传 `-Variant Dev`。不需要先启动编辑器窗口。原始详细日志保留在本机被 Git 忽略的 `build/export-logs/`。
