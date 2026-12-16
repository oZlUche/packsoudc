# P07 · 趁乱脱身、败后求饶与大字号角色牌

2026-12-16 · [接入决定](../../collaboration/推进/acceptance.md#ransom-ten) · [上一轮 A1 与战前定向](2026-12-16-p05-release-p07-choice-and-odds.md)

**01S5 脱身演练可交接。新版求饶的实物抵价未通过。** [#1661](https://github.com/oZlUche/packsoudc/pull/1661) 的 [`6d9cb6b9d`](https://github.com/oZlUche/packsoudc/commit/6d9cb6b9dd1abc1aa048553ed231a56df9015bcb) 增加独立判定、求饶、演练及图形入口，本轮不重复跑未变的 A1 表。它与一线的候选分别测试，不代表正式局已经接入。

## 二线 L2-16 A2 · 主线实测

Linux，Godot 4.7.1.stable.official.a13da4feb。按各代码 SHA 导出 project.godot、assets、data、ui、core、tools、tests，独立 HOME 与 XDG 目录，`godot --path . --headless --editor --import` 均退出 0。以下无头用 `godot --path . --headless --script`，图形用 `xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --script`。双语演练和取帧设 `PACKSDC_TEXT_SIZE=large`。

| 入口及参数 | 观察 | 退出码 |
|---|---|---|
| 无头 `res://tools/p07/p07_escape_odds.gd -- --a2` | 种子 20261217，35 步对照和求饶表，正式随机流、物品编号、用户文件对照未变 | 0 |
| 无头 `res://tests/run_tests.gd -- /run/test_p07_escape_odds_try` | 1 套 51 项，全执行 | 0 |
| 图形 `res://tests/run_tests.gd -- /ui/test_p07_escape_odds` | 1 套 1224 项，全执行 | 0 |
| 图形 `res://tools/p07/p07_escape_odds.gd -- --replay --lang=zh`，再换 en | 中英文各 36 步，均 0 不符 | 0、0 |

**脱身与负例。** 85% 对应取样 84 成、85 败。先取两件单格物，负重 42，次数清零，开战受阻时拒绝。解除后概率 60%，取样 54 留点保物，不耗次，重发仍为原结果。再遇同敌，原重量保留、本次格数归零。取三格物后弃置，仍计三格，负重 62，概率 50%，取样 73 直接开战。恢复未动手样本后，探头付 2 点，再付 3 点被拒，单格 85%，偷取失手后只能开战。受阻、重复付款被拒均为预期。

**账目独立核算。** 按[十牌表](../../plans/2026-12-15-faithless-character-cards.md)只给最高的一件合法普通物多抵一半，向下取整。下表报价均为 100，有谈判。

| 物品及操作 | 期望 | 演练实际 |
|---|---|---|
| 40，主动讨价成交 | 40 + 20 + 40，0 金、1 次 | 第 26 步相符 |
| 70，不讨价 | 70 + 35，0 金、0 次，不找零 | 第 33～35 步只抵 95，余额 30 → 25，余量 1 |
| 70，尝试开启讨价 | 已足额，保留次数 | 附表显示 0 金、用 1 次省 5 金 |

[计算](https://github.com/oZlUche/packsoudc/blob/6d9cb6b9dd1abc1aa048553ed231a56df9015bcb/core/run/faith/p07_escape_odds_ransom.gd#L66-L90)、[测试](https://github.com/oZlUche/packsoudc/blob/6d9cb6b9dd1abc1aa048553ed231a56df9015bcb/tests/run/test_p07_escape_odds_try.gd#L112-L117)与[演练断言](https://github.com/oZlUche/packsoudc/blob/6d9cb6b9dd1abc1aa048553ed231a56df9015bcb/tools/p07/p07_escape_odds.gd#L528-L529)仍采用 1T 的 25% 上限，所以断言和回放通过不能证明符合十牌版。已交 [QA-Faithless-Choice](../../collaboration/qa/未解决区/QA-Faithless-Choice.md#ten-ransom)。实测限模拟付款，未在主干钱包扣款。

## 一线 L1-16 · 只核变更

[#1655](https://github.com/oZlUche/packsoudc/pull/1655) 从 `8cb0dd292` 到 [`780777877`](https://github.com/oZlUche/packsoudc/commit/780777877feaeb389fa7505fb568f802bf6dd472) 仅变更角色牌布局与取帧工具，`6914315e6` 只补图，`979a9f598` 只补文档。[Claude 的 A2 简报](https://github.com/oZlUche/packsoudc/blob/979a9f5981fb654865d8e75d29108db1a0ec52a1/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-16-more.md)使用 1280×1000 虚拟屏，与本次虚拟屏不同。简报全量退出 1，未作为独立通过证据。图形运行 `res://tools/p07/p07_encounter_actions_shot.gd -- <目录> zh narrow` 和 en，各退出 0。种子 38，走到战点 26。第 5 帧中英七张角色牌均在面板内，六条仅预览提示可读，留一手显示 2/3 → 3/4，选择后日志均为 `CHANCES (3, 4)`。工具提高生命并授予升级。

本次 `narrow` 参数请求 1280×1000，产图实际 1600×900，日志均为 `NARROW (1777.0, 1000.0) false`，只能证明该宽版结果。[检验线独立记录](2026-12-16-qa-slip-and-menu.md)在建场后设尺寸并等待布局，确认实际窄屏大字收纳、中字分列。原失败属测试窗口前提，沿 [QA-Action-Menu](../../collaboration/qa/未解决区/QA-Action-Menu.md) 跟进。异常保存与同号回放沿 [QA-Action-Ledger](../../collaboration/qa/未解决区/QA-Action-Ledger.md#escape-13dd)，未在主线重复复测。

## 范围

两组图形均有驱动不支持 V-Sync 的提示。一线中英取帧退出分别有 12262、12274 个 ObjectDB 实例和各 6316 个资源残留，沿[原退出记录](../../collaboration/qa/未解决区/QA-Earth-Preview.md#escape-exit)分类，不推断局内增长。日志与取帧留在本次环境 `/workspace/scratch/p07-choice-1670/<短 SHA>/`，无共享截图挂载，仓库只留复现参数和结果。未测正式偷取到求饶的整局、全量回归、其他字号与分辨率、真人及实机。
