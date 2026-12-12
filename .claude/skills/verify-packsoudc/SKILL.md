---
name: verify-packsoudc
description: 在本仓库里像玩家一样把游戏跑起来、操作某个功能、截图留证。改完界面或流程后要证明「真的能用」、做走查、给测试报告配截图时使用。只跑测试用 tools/test.sh。
---

# 验证背包搜打撤

由通用 skill create-verification-skill（改编自 pstack，MIT）为本仓库生成。2026-12-12 在云端完整跑通一遍：出征准备四张截图、退出码 0，用时约 2 分钟。

## 启动

```bash
bash .claude/skills/verify-packsoudc/run.sh <走查脚本，仓库相对路径> <截图目录> [-- --profile=slice]
```

- 走查脚本从 `walk_template.gd` 复制到 `docs/reports/testing/evidence/<日期>-<主题>/`，改 `exercise()`。脚本要和测试报告一起提交。
- `run.sh` 会先体检，再用一次性的 `XDG_DATA_HOME` 启动（不碰作者存档），云端自动套 `xvfb-run`，默认 600 秒超时（`VERIFY_TIMEOUT` 可改）。
- **能用了**的标志是脚本打印出 `VERIFY_OK`，退出码 0。只看到进程起来不算。

## 体检

```bash
bash .claude/skills/verify-packsoudc/run.sh doctor
```

检查 Godot 是 4.7.x、没有别的 Godot 脚本在跑、`--import` 没有脚本错误。不对劲时先跑它。

## 操作

`walk_template.gd` 提供：`boot()` 启动主界面（用一次性的设置和存档路径），`settle()` 等排版，`click(控件)` 向视口发真实的鼠标事件，`press_key()`，`capture(名字)` 截图，`expect(条件, 说明)` 失败即退出 1。

- 优先走真实的玩家输入（`click`、`press_key`）。只有 xvfb 下确实触发不了的（比如悬停弹窗）才直接调界面方法，并在报告里注明。
- 句柄用方法名、节点变量、`tooltip_text`，不用屏幕坐标。
- 各功能的具体步骤见 `features/`。

## 证据

- 截图：`<截图目录>/<序号>-<名字>.png`，1600×900。截图会落后一帧，`capture()` 已经多等了几帧。
- 日志：`<截图目录>/run.log`，`run.sh` 只打印 `VERIFY_` 行和意料之外的 `ERROR`（退出时的显存泄漏提示是引擎噪声，已过滤）。
- 动作前、后都要截；改了存档的，要再读一次存档确认写进去了。
- 截图给作者看时放进 `/mnt/project-files/` 并附在回复里；写进测试报告的放 `docs/reports/testing/images/`。

## 收尾

`run.sh` 退出时只删自己建的临时存档目录，截图和日志保留。不要按进程名杀 Godot；超时由 `timeout` 自己结束。临时走查脚本不提交的话记得删掉。

## 注意

- 同一台机器不要同时跑两个 Godot（测试或走查）。
- headless 截图是黑的，所以 `run.sh` 用 opengl3 加 xvfb。作者的 Windows 机器没有 xvfb，会直接开窗口。
- 更多走查的坑记录在项目记忆 testing-scripts-in-repo 里（出生点要先选、结算页侧栏约 400 帧后才出现等）。
