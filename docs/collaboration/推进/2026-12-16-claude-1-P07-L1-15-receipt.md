# P07-L1-15 r1 · A1：真实支付点的本战账目（claude-1 简报）

- 卡：[P07-L1-15](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-15.md) A1；设计见卡里链的本批设计第 1 节。
- 分支：`collab/p07-l1-15-battle-receipt-r1`（基线 `3c2bc9731`），认领 `d56a60729`，PR [#1648](https://github.com/oZlUche/packsoudc/pull/1648) → `collab/p07-l1-06-pantheon-play-r1`，候选，勿合并。
- **A1 可测 SHA = `1f0f8e8aa`**（代码与测试同一提交）。本段没有新界面，没有截图；地图入账日志的数字改为实收（见下）。

## 入口

设置里的 P07 候选开关（`GameSettings.earth_trial`）开着出发（不是教程章）→ 本局建账 `RunState.battle_receipt`。之后每打赢一场（节点、搜索遭遇、猎手、秒杀都走同一处）记一笔。关着出发 = 原路，存档不多一个键。

## 做了什么

| 项 | 落点 |
|---|---|
| 账本 | `core/run/p07/p07_battle_receipt.gd` `P07BattleReceipt`：`start / mine / load_state`；`open`（打赢先锁一笔「结算中」）、`pay`（支付点交数 →「已入账」）、`leave`（展示结束 →「已离开」）、`light`（首次展示亮一次）；读数 `entry(id)`、`current`、`book`、`view`（余额 = 钱包现值、本战实收、要不要写「本战 +N」）、`log_amount` |
| 结算身份 | `槽位:远征:地图:点:第几笔`（同一点连打两场是两笔），另记遭遇类型与战斗号（`last_battle.battle_id`，有就记） |
| 支付点 | `NodeEvents._pay_battle_reward`：基础额、战斗修正后、入账前余额、`Wallet.earn` 的返回值（实收，含钱包加成）一起发新信号 `battle_paid`，在原来的 `rewarded` 之前；`rewarded` 照旧交修正后、钱包加成前的数（旧消费者语义不动） |
| 订阅方 | 核过：`rewarded` 只有地图日志一个订阅方（`map_screen.gd`「进账 N 币」）。候选开着时日志写实收（`log_amount`），关着写旧数 |
| 接线 | `RunState._wire_events`：`battle_finished`（赢）→ `open`；`battle_paid` → `pay`。`to_dict / from_dict` 带 `battle_receipt`（JSON 读回的数一律回到整数）。`GameFlow` 出发时和其他 P07 状态同一处 `start` |
| 不发钱 | 账本从不写钱包；重复回调（同一笔再交）不重记；零额照记「已入账 +0」（钱包不发信号，账上知道是零） |
| 三个状态 | 结算中 / 已入账 / 已离开，另有「亮过」标记（存退读回不重亮）。结算中就离开（立即关闭）记离开，晚到的钱照记、不再写本战 |

## 核对（卡面方法）

| 样例 | 结果 |
|---|---|
| 88 + 40 | 构造基础 30、军功 ×1.2、钱包 +10%，真打一场：账 = 基础 30、修正后 36、实收 40、前 88 后 128；钱包 128；`view` 写金币 128、本战 +40、已入账；`rewarded` 仍交 36；日志写 40 |
| 再交易 −10 | 余额 118，本战实收仍 40 |
| 夹入任务奖励 | 发奖后紧接一笔 25 的任务奖励：本战 40、入账后 128，余额 153 |
| 零额 | 钱包信号 0 次；账：已入账、+0、余额 88 |
| 立即关闭 | 结算中离开 → 已离开；晚到的 40 照记、不写本战、不亮 |
| 连续两战同点 | 两笔、身份不同；各 40，第二笔从 128 起；钱包增量 = 两笔之和 |
| 读回 | JSON 来回原样；亮过的不再亮；没离开的仍写本战 +40 |
| 重复回调 | 同一笔再交不收；亮、读、离开都不动钱包 |
| 输了、跳过 | 没有账 |
| 正式流程 | 种子 38、出生点 7，候选开着出发建账（槽位、地图对）；真打最近的战斗点：实收 = 钱包增量，基础 = 经济规则现算；看完战果与搜刮钱包不再动 |
| 关候选同种子 | 同一个点、同一笔钱、同一个基础；没有账、存档没有这个键 |

## 测试

| 套件 | 内容 |
|---|---|
| `tests/run/test_p07_battle_receipt.gd`（9 组） | 上表前九行 + 关着原路 |
| `tests/ui/test_p07_battle_receipt_flow.gd`（1 帧） | 正式流程开 / 关对照 |

## 自测

| 命令（Godot 4.7.1，`--headless --path . --script res://tests/run_tests.gd -- …`） | 结果 |
|---|---|
| `/test_p07_battle_receipt` | 47 / 2 套件通过，退出 0 |
| `/test_p07_battle_receipt /test_characters_256 /test_economy /test_characters_136 /test_character_skills /test_layering /test_fonts /test_map_screen /test_p07_sun_run /test_p07_hunt_run` | 1042 项、13 个套件通过，退出 0 |
| `tools/warnings.sh` | 共 3 条（`bake.gd` 旧的），本段 0 |
| 新增与改动的非 ASCII 字符都在 `assets/fonts/charset.txt` | 是 |
| `tools/test.sh --full`（`1f0f8e8aa`，独立工作区） | 通过 67109 项断言、484 个套件，SCRIPT ERROR 0；EXIT=1 只来自基线：5 条独占窗 ERROR（QA-Earth-Window）+ 3 条 bake.gd 静态警告 |

## 真实与构造

- 真实：支付点就是 `NodeEvents._pay_battle_reward` 本身、真实钱包；正式流程种子 38 的出发、地图、敌人、经济规则。
- 构造：经济规则平价（30、0）、军功倍率与钱包加成、我方生命（只保证输赢）、任务奖励那一笔、立即关闭（直接调 `open / leave / pay`）、同一点再站一回（改点状态）。

## 未覆盖与交检验线

- 界面（搜刮右盘下的余额行、战果页、轻亮、旧页不覆盖新页）是 A2。
- 求饶、偷取、留点逃跑：本段只核到「输了 / 跳过没有账」；求饶与逃跑后重入同敌只给一次实际金币放 A2 核（偷取、留点逃跑要等 L1-16、L1-17 的入口）。
- L1-14 的预估不在这条分支上（基线 `3c2bc9731`）；实收不依赖预估，也不倒推基础（基础从支付点直接取）。
- 人工与真机：待统一验证。

## 下游可取文件

`core/run/p07/p07_battle_receipt.gd`（`entry(run, id)` 按结算身份读账，给 L1-17）、`core/run/node_events.gd`（`battle_paid` 信号）、`core/run/run_state.gd`（`battle_receipt` 存读与接线）。
