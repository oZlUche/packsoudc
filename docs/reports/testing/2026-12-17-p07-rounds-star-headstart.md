# P07 · 万神院往返、改星与先手准备

2026-12-17 · 主 Codex 独立定向 · [退出码、测试与事件摘录、往返回执和图形帧校验值](evidence/2026-12-17-p07-rounds-star-headstart/results.txt)

三份开发候选分开核验。7 个选中套件共 1614 项断言通过，套件内跳过 0。所有命令退出 0，T07 有退出清理错误。只确认下述路径，尚未做合流和阶段放行。

| 任务与独立版本 | 差异范围 | 断言 | 追加验证 |
|---|---|---|---|
| [T07 #1749](https://github.com/oZlUche/packsoudc/pull/1749) `647349503913ff415dce28b320a5bf41810859ef` | 自 28c9b0c30 起的目录、流程测试和往返工具 | 27 + 102 | 键盘、鼠标各一轮，均 0 失败 |
| [T16 #1752](https://github.com/oZlUche/packsoudc/pull/1752) `4a202d88a28b5945b601e58c4cd43f243ac82023` | 自 826fa032b 起的改星核心、A2 测试、界面及回放 | 85 + 63 + 969 | 中文大字 1280×1000，21 步无偏差 |
| [T23 #1754](https://github.com/oZlUche/packsoudc/pull/1754) `4551efabd7c6ba415a052b5bd483f389ad76cb82` | 对 937d14acf 的演练核心、界面、工具及测试 | 34 + 334 | 独立事件表，中文大字窄窗 20 步无偏差 |

## 实测路线

- **T07**　中文中号宽窗。键盘用 Tab、回车和 Esc，从无信角色组进入目标选单，先试大地双盾再试狩猎对照，返回时焦点跟随原行。鼠标先选狩猎第二目标 regen 打对照，再试大地。两轮均回原组和「想试什么？」，滚动分别保持 32 和 64，末行可见且返回键固定。初始开目录、末尾滚到底由工具直接调用，途中用模拟输入。未把其他分支的入口一并算入。
- **T16**　只改 6 仍会提前接敌。只改 1，首战从 1 移到 11，盾从 16 降为 8，正好达标。两处都改则盾为 0，差 8。换种子可抽到商店。核重复回调、重开、04S1 双揭晓待选读回后键选第二项、无合法替换及构建失败不扣次数，另含模拟手柄返回。因核心变化一并重跑原核心套件。
- **T23**　来伤 8，洞察 1 挡 6、失血 2，先手加值为 3、0。洞察 2 全挡，先手加值为 3、6。对照自损、零伤、反击、未命中、多段、重发、撤销和关窗重开。错误猜测和失败题按预期处理。

## 复现与限制

分别检出表内版本，隔离 HOME，沿用导入缓存，使用 Godot 4.7.1.stable.official.a13da4feb。先执行 `godot --headless --import`。图形命令用 Xvfb 1920×1200、Mesa llvmpipe，以下以 godot 代指同版引擎。按对应版本分别执行，OUT 为本轮输出目录。

```bash
# FILTER 依次取 /test_p07_pantheon_trials、/test_p07_trial_star、/test_p07_trial_headstart
xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tests/run_tests.gd -- "$FILTER"
# T07 的 MODE 分别取 keys 和 mouse
PACKSDC_TEXT_SIZE=medium xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_pantheon_trials_rounds.gd -- "$OUT" zh "$MODE"
# T16
PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_trial_star.gd -- --replay --lang=zh --size=1280x1000 --shot="$OUT"
# T23
godot --headless -s res://tools/p07/p07_trial_headstart.gd -- --table
PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_trial_headstart.gd -- --replay --lang=zh --narrow --shot="$OUT"
```

- T07 定向、键盘、鼠标分别报 ObjectDB 35238、9834、9837 及资源 4267、4266、4266，伴随锚点警告和渲染资源释放错误。[原检验单补证](../../collaboration/qa/未解决区/QA-Earth-Preview.md#t07-a2)。未测持续增长，无法归因于正式游戏。图形环境另有 V-Sync 提示。
- 先记退出码再截取日志。T23 导入日志仅保留前 130000 字节，截取时管道关闭，未核导入日志尾部。附件只列导入退出码，测试输出略去重复纹理释放行及临时路径，图形帧仅列哈希。
- [T20 #1751](https://github.com/oZlUche/packsoudc/pull/1751) 只核交件差异，沿用[上轮定向](2026-12-17-p07-picker-ransom.md)。开发者报告 558c3133b 快速层因 5 条子窗错误及 3 条烘焙告警退出 1，基线归属为开发者判断。未计入本次独立实测。
- 未跑全量回归、完整语言字号矩阵、真人体验及实机。后两项留待统一验证。接续见[推进区](../../collaboration/推进/acceptance.md#ransom-case)。
