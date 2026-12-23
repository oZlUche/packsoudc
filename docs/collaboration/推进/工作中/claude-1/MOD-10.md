# MOD-10 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m10) · [物品开关裁决](../../acceptance.md#item-views-08) · [05/06/09 裁决](../../acceptance.md#camp-map-progress) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-10 结算与构筑接入 · r1（一线，MOD-07 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `06e8bf32`
- 认领时间：2026-12-17T16:42:42Z
- 基线 SHA：`df2d6ca138275d45968c9062003f9a6664679746`（第一批「04、07、08、10 独立取 df2d6ca13」）
- 远端分支：`collab/mod-10-settle-r1`，草稿 PR 目标 `main`，候选勿合并
- 目标：A1 GameFlow 结算、MetaState 汇入、RunState 投放、RunResult、编译器及效果调用点、进度与回放写点按开关接入，替身验证可选结算消费者全关仍可战败或撤离、必需权益各记一次，保留吸收去重与存盘时序，不整体删旧委托计数；A2 接 07、08、09（09 仅 105653463 的 core/run/mod_09 与测试），四类经验来源、跨存档去重与完整重播，交每键入口/规则/存档/结算四列矩阵
- 允许写入范围：本文件与同级 `MOD-10-evidence/`（含 `.gdignore`）；GameFlow 结算、MetaState 汇入、RunState 投放、RunResult、编译器及效果调用点、进度与回放写点及对应界面；按取件清单导入 04/07/08/09 指定文件；新增 `tests/**/test_mod_10_*`、`tools/mod_10_*` 及 UID。不改正式默认值、其他线文件
- 交件点：A1 结算开关接入 + 替身全关测试；A2 07/08/09 接线实跑 + 四列矩阵

## 取件

- 81eb018d2：07 交件 [486daccb7](https://github.com/oZlUche/packsoudc/commit/486daccb7)（df2d6ca13..486daccb7 全部代码、测试、工具、UID）与 04 交件 3dd3afec6、b6a97f94b、db4fbba21 三笔代码（RunModuleManifest、view/is_on、存档 module_manifest、drop_module_state）。两卡共有的 main 542e0f3ce 只带一次；两卡工作记录不带。RunState 两卡新增字段并列，无语义冲突。

## 交件 A1（r1）

**结算步骤表** `core/run/mod_10/mod10_settle.gd` `Mod10Settle`：按 `_settle_run` 原顺序登记 18 步（结算 16、战后 2），每步 `required` 或 `optional` + 所问的键。`allow(id, on)` / `runs` / `plan` / `optional_keys`；开关值由宿主以 `Callable(key) -> bool` 传入，规则层不读配置；非布尔沿用原基线（开），未登记步骤不跑。

| 步骤 | 类别 | 键 | 关闭后 |
|---|---|---|---|
| absorb（钱、仓库、见识、战败保钱、settled_runs 去重） | 必需 | — | — |
| codex（absorb 内点亮与计数） | 可选 | progress.codex | 还原本局写入，本局点亮 0，旧图鉴不动 |
| core_clear | 必需 | — | — |
| commission.merge | 可选 | camp.commissions | 不汇入；已接、待领与旧计数不动 |
| formal_extractions | 必需 | — | 旧计数照记（不整体删除） |
| pantheon.visit | 必需 | — | — |
| commission.arrive | 必需 | — | 剧情到来是事实；它带来的信由委托同步在开着时发 |
| nursery.advance | 可选 | camp.nursery | 不推进、不追算 |
| commission.board | 可选 | camp.commissions | 不扣时限、不补位、不抽 |
| barter.after_run | 可选 | camp.barter（+07 的 camp_why） | 不补货、不动集市随机流；付费刷新价照原样归零 |
| chapter.unlock / tutorial.reward / difficulty.unlock | 必需 | — | — |
| achievements | 可选 | progress.achievements | 不检查、不授予；已完成的与其解锁保留 |
| run.record（runs.jsonl） | 可选 | progress.stats | 不写新行，旧行可读 |
| meta.save（写成才删本局存档） | 必需 | — | 时序不变 |
| battle.stats（每场伤害统计） | 可选 | progress.stats | 不写 |
| battle.replay（每场回放簿） | 可选 | progress.replay | 不写；战斗、回放屏、战利品照旧 |

**宿主** GameFlow：新 `settle_switch`（替身注入）、`settle_on(key)`（camp.* 走 07 的 `camp_on`，其余读共享设置同名布尔，没写 = 开）、`settle_runs(id)`。`_settle_run` 按表先问再交；absorb 前快照图鉴，关时还原。`after_run_market` 同时问 05 判断与本表。战后 `_record_damage` / `_record_replay` 按表跳过。存盘时序、absorb 去重原样。

**与 05 旧表的差异（落实 acceptance#camp-map-progress 第 4 条）**：05 表把 commission.arrive 判为随委托关跳过。裁决要求保留独立剧情的抵达事实、委托发布延后，所以本卡把 arrive 列为必需：到来照记，信件由 07 已接的委托同步（auto_take / first_fill 只在委托开时跑）在恢复后发。若 Codex 认为到来本身也应延后，改为可选只动这一行。

**测试** `tests/run/test_mod_10_settle.gd`（Godot 4.7.1，`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_10`，退出码 0，60 项）：
- run_table：必需九步全关仍跑，可选九步全关跳过，七个键，未登记不跑，非布尔沿用开。
- run_fail_all_off：替身全关战败，settled_runs 与局数各一次，必需账（钱、见识、局数、仓库件数、解锁、撤离局数、到来）与全开同种子一致；图鉴、集市库存、告示栏、委托汇入、成就均不动；重复结算存档一字不变；写盘读回仍一次。
- run_extract_all_off：同种子走一步后撤离，必需账与全开一致，图鉴不点亮、委托不汇入。
- run_battle_points：真实开战，关 progress.replay/stats 时回放簿 0 场、无统计文件，全开 1 场且有文件；回放屏照常。

相关套件 `test_mod_ test_fonts test_layering test_runner_health test_game_flow test_commissions test_damage test_market test_notice test_nursery`：2458 项全过（另 1 项过滤词未命中）。`tools/warnings.sh` 0 条。全量留到 A2 后一起跑。

**替身与实局**：四个用例均为真实 GameFlow 结算；「全关」是替身开关（`settle_switch`），不是正式设置页。progress.* 键在 A2 改由 09 的冻结配置给值。

## 交件 A2（r1）

**取件** fb65d470b：MOD-08 [f2598a213](https://github.com/oZlUche/packsoudc/commit/f2598a213)（`core/inventory/mod_08/`、test_mod_08_items、test_mod_08_items_a2、tools/mod_08_items.gd 与 UID，和二线 025a33dc9 的同名文件一致）；MOD-09 [105653463](https://github.com/oZlUche/packsoudc/commit/105653463)（`core/run/mod_09/` 与 test_mod_09_progress、UID）。原样，未改。

**接线** 7fa1b48f4 + 存档版本号修正：
- RunState：`mod08`（Mod08ItemKeys 快照）、`mod09`（Mod09Config）、`mod09_ledger`（胜利事件号）随档；开局与正式续玩按共享设置，回放按存档快照（同 07）。`item_on` / `progress_on` / `xp_allowed`。存档里关、这次开的物品键记 `mod08_resuming`。
- 08：额外背包（search_opened 放行前问键，随机流续抽仍看原开关）、新词条（_stamp_new）、编译（compile_player：套装键不并套装修饰与规则；词条、独行、阶段加成任一关时编 `Mod08ItemHost.view_board` 克隆棋盘，原实例与扎根不动）、GrowthModule（关 = 不累计、不清零；续玩重开按当前位置重建）、HonorModule、WearModule（关 = 能供能照常、不扣不碎）。
- 09：经验写点统一在 `LevelModule.gain`：progress.xp 关拒绝战斗、走深、祷告、事件四类，信仰与祭品经验不归它；`prayers_left` 同判，祷告选项不出也不扣时。Mod09XpGate 未用（宿主已在唯一写点判断，不改信号连接）。`settle_on` 对 progress.* / assist.* 读本趟冻结配置。`check_achievements` 内问成就键、图鉴关时暂停图鉴类成就，补发难度解锁照常。战后回放与统计按事件号只写一次。地图节点浮窗按 assist.preview、背包窗「试算」键按 assist.trial（直调也拒绝）。

**矩阵**：[MOD-10-evidence/a2_matrix.md](MOD-10-evidence/a2_matrix.md)（每键入口 / 规则 / 存档 / 结算，逐格注实局、替身、未覆盖、不适用）。**待接，不宣布全局开关完成**：items.solo_bags 悬浮提示（build_tip 独行行）；items.extra_bags / affix_new / solo_bags / sets 仅接线，本卡无同种子实跑；assist.preview / trial 无界面截图；items.affix_lock 不在本基线（交 11/13）；图鉴类成就暂停与苗圃结算一格只接线未单测。

**四项重点对照**（tests/run/test_mod_10_wiring.gd，全部实局通过）：关市场仍结收费预设（清单价扣一次）；关军功仍长自然件（奉自然之神的种子）；关倒计时仍计食物时长（走一步减一）；关日志、回放、成就仍完成章节解锁。另：编译视图四组合、普通经验四来源、普通局出征后两次读档（开关快照、经验门、事件账随档，第三次按当前设置重开生长）与二次登录只结一次、缺三键旧档按原基线全开。

**测试**（Godot 4.7.1）：
- `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_10`：114 项，退出码 0。
- 全量 `bash tools/test.sh --full`（7fa1b48f4）：455 套件 62124 项，2 项失败均为存档往返逐字一致（mod08 快照的版本号读回成浮点）。已修，重跑 test_run_state、test_save_reliability_173、test_crystal_148、test_growth_207、test_mod_10 共 442 项通过，退出码 0。
- `tools/warnings.sh`：0 条。

**给 Codex 的问题**
1. commission.arrive 按裁决列为必需（见 A1），是否认可？
2. 关词条或阶段加成时用克隆棋盘编译：战斗中若有道具把状态写回实例（如射击消耗），写在克隆上不回原件。本基线我没找到这类写回，但想确认这个前提。
3. 关普通经验时祭品（offering）经验仍给：祭品属神坛，不在四类内。若要一起停，只动 `xp_allowed` 一行。
