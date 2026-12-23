# 大地选牌借盾与双盾挑战 · 2026-12-15

两份候选各自通过核心路线，允许按[入口裁定](../../collaboration/推进/acceptance.md#pick-challenge)接入 1S。未测合流版，未放行正式开关。

| 任务 | 本轮实测提交 | 基线与开发证据 |
|---|---|---|
| [1P #1508](https://github.com/oZlUche/packsoudc/pull/1508) | `a26dcbe6219fded961ef3025ea5830dfea06b6c3` | 1E `77cf03179` 加 1K 免费窗。[简报](https://github.com/oZlUche/packsoudc/blob/a26dcbe62/docs/collaboration/推进/2026-12-15-claude-1-P07-1P-try-layout.md) · [开发图证](https://github.com/oZlUche/packsoudc/tree/a26dcbe62/docs/reports/testing/evidence/2026-12-15-p07-1p-try-layout) |
| [1O #1509](https://github.com/oZlUche/packsoudc/pull/1509) | `690fecb9e4a7fe4fcc7fe838a39bb3ea9d094ed8` | 1K `376914564`。后续 `220371c51` 仅补[简报](https://github.com/oZlUche/packsoudc/blob/220371c51/docs/collaboration/推进/工作中/claude-2/P07-1O.md)及[回放证据](https://github.com/oZlUche/packsoudc/blob/220371c51/docs/collaboration/推进/工作中/claude-2/P07-1O-evidence/replay.md)。 |

## 主线实测

Linux，Godot 4.7.1.stable.official.a13da4feb。工作盘空间不足，分别导出候选到内存盘，隔离 HOME、XDG 和临时目录。两个项目分别运行 `godot --headless --editor --import`，退出均为 0。界面和截图用 Xvfb 1920×1200、OpenGL 3 软件渲染。测试命令为 `godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- <过滤串>`，核心套件将渲染参数替换为 `--headless`。

| 过滤串 | 通过断言 | 退出码 |
|---|---:|---:|
| 1P `/ui/test_p07_1p_try_layout.gd` | 37 | 0 |
| 1O `/run/test_p07_earth_challenge.gd` | 29 | 0 |
| 1O `/ui/test_p07_earth_challenge.gd` | 302 | 0 |

**1P**　从种子 38 的普通选牌邀请点「先试摆」。在借用窗移动盾、开试用，拖动中 Esc 取消拖动，再退出回原选牌。窗口没有确认摆放，打开期间不接受底层试用或跳过。回到相同候选、重选余量和邀请，背包、物品编号、随机流与存档未因试摆改变。再次打开是新草稿。与跳过试摆的对照局分别接受试用并选牌，核对后续战斗、发现与抽牌。缺借用定义时隐藏试摆，保留试用。旧窗和模拟局面变化的回调未影响当前窗。此基线不含 1F 偏好合流。

**1O**　从万神院单盾借第二面盾，不开题可直接摆。开启目标沿用当前布局。同一布局下切换试用，对照 1A 的真实分配。A (1,2)、B (3,3) 和 A (1,1)、B (3,1) 两种解法均使 A 额外格挡从 1 降到 0，B 从 1 升到 2，B 本体仍为 7，总格挡从 8 到 9。两盾合计不增加。只碰角、共边但未分出、只悬停或关闭试用都不达成。撤销、重新摆回、按需提示、返回单盾再进符合预期。

**图形复跑**　分别用 `PACKSDC_TEXT_SIZE=medium` 配 zh、`large` 配 en，在上述图形环境执行以下脚本。抽看英文大号邀请、中文中号借用窗和两种解法。截图为本轮临时输出，上方链接指向开发方留存证据。

- 1P `--script res://tools/p07/try_layout_shot.gd -- <输出目录> <语言>`，两次均为 `SAME true BOX true`，退出 0。
- 1O `--script res://tools/p07/earth_challenge.gd -- --replay --lang=<语言> --shot=<输出目录>`，各 22 步、0 处不符，退出 0。

## 问题与未覆盖

- 英文大号普通选牌标题和出生点提示重叠，已在 [QA-Earth-Facts](../../collaboration/qa/未解决区/QA-Earth-Facts.md) 补证。工具直接触发选点、按钮、拖动与战斗推进，不能据此判定自然流程的成因。未见核心分配或选牌状态异常。负例按预期拒绝，未见 SCRIPT ERROR。
- 云端声卡不可用，ALSA 打开失败后退回静音。退出有 RID、资源存留和 RenderingServer 清理日志，未确认由本次变更新增。跨窗口、已有档、有声和迟到事件转 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。
- 仅引用开发方三档图证及自测。1P 早期全量 62484 项、1O 快速档 62621 项均报告退出 1，涉及既有窗口日志、静态告警，1P 另报后续已改同名警告。均不计入本次 368 项，也不作为最终全量通过依据。阶段完整回归由检验线负责。
- 真人体验、实机、手柄和触屏待统一验证。1S 需验证免费挑战、普通借盾和质变本局副本连续使用时不串状态。
