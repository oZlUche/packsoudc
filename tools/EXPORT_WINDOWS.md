# Windows 一键导出

双击本目录的 `export.bat`。默认导出玩家版到项目的 `build/packsoudc.exe`；结束后窗口保留结果，按任意键关闭。全程无 Godot 编辑器窗口。

命令行也可以运行（从项目根目录）：

```powershell
.\tools\export.bat
.\tools\export.bat -Variant Dev
.\tools\export.bat -Variant All
.\tools\export.bat -Godot "G:\Godot_v4.7.2-stable_win64.exe"
```

| 参数 | 默认值 | 含义 |
|---|---|---|
| `-Variant` | `Player` | `Player` 玩家版 release；`Dev` 开发版 debug；`All` 两者 |
| `-Godot` | 环境变量 `GODOT` | 明确指定引擎路径；未指定时自动查找 |
| `-OutputDirectory` | `build` | 相对项目根目录解析；项目内仅允许 `build/`、`export/`，也可选项目外独立目录 |
| `-TimeoutMinutes` | `60` | 每个导入／导出进程的最长运行分钟数 |

开发版固定放在输出目录的 `dev/packsoudc.exe`，避免覆盖玩家版。分发时复制对应输出目录的全部游戏文件（不需要 `.gdignore` 和 `export-logs/`）；是否需要同名 `.pck` 和 `.console.exe` 由导出预设决定。已有输出目录不会被清空，旧的多余文件需要自行核对。

## 引擎和模板

自动查找顺序：`-Godot`／`GODOT` → `.godot/editor/project_metadata.cfg` 中上次使用的引擎（优先同目录 console 版本）→ PATH 中的 `godot`／`godot4` → 旧机器路径 `E:\Godot\Godot_v4.7.1-stable_win64_console.exe`。显式指定的路径无效时直接失败。

需要安装与引擎**完整版本匹配**的 Windows x86_64 导出模板。例如 4.7.2 stable 对应 `%APPDATA%\Godot\export_templates\4.7.2.stable\windows_release_x86_64.exe` 和 `windows_debug_x86_64.exe`。自包含引擎改用引擎目录下的 `editor_data/export_templates/`。脚本使用现有预设中的标准模板，不下载引擎或模板；自定义模板或其他架构需先相应调整脚本。

脚本先检查预设和模板，再无界面导入资源、更新类缓存，最后导出。任一步失败就停止并返回非零退出码，不会把旧 exe 当作成功结果。日志在 `build/export-logs/`，每次使用独立名称；查看失败提示中的日志及旁边的 stdout/stderr 文件。

自动化调用可直接执行 PowerShell 脚本，无需暂停：

```powershell
& "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" `
  -NoProfile -ExecutionPolicy Bypass -File .\tools\export_windows.ps1 -Variant All
```

若自动化必须调用 bat，可先设环境变量 `EXPORT_NO_PAUSE=1`。运行前请保存项目文件；脚本读取当前磁盘内容，不要求 Git 工作区干净。实际导出包的功能与特性由 `export_presets.cfg` 决定。

Godot 官方命令说明：[命令行导出](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html#exporting)。
