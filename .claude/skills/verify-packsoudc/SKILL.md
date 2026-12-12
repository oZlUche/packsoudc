---
name: verify-packsoudc
description: 在本仓库里像玩家一样把游戏跑起来、操作某个功能、截图留证。改完界面或流程后要证明「真的能用」、做走查、给测试报告配截图时使用。只跑测试用 tools/test.sh。
---

# 验证背包搜打撤

由通用 skill create-verification-skill（改编自 pstack，MIT）为本仓库生成。按玩家功能分成 5 个专项，每个专项一个走查脚本（`walks/`），2026-12-12 在云端全部跑通（退出码 0，每项约 2 分钟）：

| 专项 | 命令里的名字 | 验证什么 |
|---|---|---|
| 出征准备 | `setup` | 新游戏 → 教程询问 → 角色、装备、地图三页 |
| 地图 | `map` | 出生点、背包开合、沿路线走一步到达 |
| 战斗 | `battle` | 战前准备屏 → 开战 → 战斗结束、打赢 |
| 战利品 | `loot` | 剪影 → 快速搜索 → 全部拾取后背包变多 → 回地图 |
| 营地 | `camp` | 进营地，真实点击左侧 6 个页签逐页切换 |

## 启动

```bash
bash .claude/skills/verify-packsoudc/run.sh <专项名> <截图目录>            # 例如 run.sh battle /tmp/shots/battle
bash .claude/skills/verify-packsoudc/run.sh <走查脚本路径> <截图目录> [-- --profile=slice]
```

- 改了哪块就跑哪个专项。专项不够用时，新写一个 `extends "res://.claude/skills/verify-packsoudc/walks/_base.gd"` 的脚本：临时的放进 `docs/reports/testing/evidence/<日期>-<主题>/` 和测试报告一起提交；以后会反复用的就加进 `walks/`，并补一份 `features/` 说明。
- `run.sh` 会先体检，再用一次性的 `XDG_DATA_HOME` 启动（不碰作者存档），云端自动套 `xvfb-run`，默认 600 秒超时（`VERIFY_TIMEOUT` 可改）。
- **能用了**的标志是脚本打印出 `VERIFY_OK`，退出码 0。只看到进程起来不算。

## 体检

```bash
bash .claude/skills/verify-packsoudc/run.sh doctor
```

检查 Godot 是 4.7.x、没有别的 Godot 脚本在跑、`--import` 没有脚本错误。不对劲时先跑它。

## 操作

`walks/_base.gd` 提供：`boot()` 启动主界面（用一次性的设置和存档路径），`boot_run(点类型, 生命)` 用自由模式和固定种子直接开一局、出生点旁边就有指定类型的点（出征准备之后的捷径，和测试用同一套助手），`overlay_screen()`，`done()`，`settle()` 等排版，`click(控件)` 向视口发真实的鼠标事件，`press_key()`，`capture(名字)` 截图，`expect(条件, 说明)` 失败即退出 1。

- 优先走真实的玩家输入（`click`、`press_key`）。只有 xvfb 下确实触发不了的（比如悬停弹窗）才直接调界面方法，并在报告里注明。
- 句柄用方法名、节点变量、`tooltip_text`，不用屏幕坐标。
- 地图、战斗、战利品三项调用的是屏幕自己的方法（`step`、`start_battle`、`skip_reveal`、`take_all`），和测试一样，比真实点击高一层；营地和出征准备走的是真实点击或流程入口。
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
