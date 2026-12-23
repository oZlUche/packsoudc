# MOD-10 A2 · 每键四列矩阵（入口 / 规则 / 存档 / 结算）

状态：**实局** = 真实 RunState / GameFlow 路径在 MOD-10 测试里跑过；**替身** = 只在本卡替身或同级卡（08/09 原测试）验过；**未覆盖** = 本卡未接或未测；**不适用** = 该键在这一列没有内容。测试文件：A = tests/run/test_mod_10_settle.gd，B = tests/run/test_mod_10_wiring.gd。

## MOD-08 物品构筑（items.*）

| 键 | 入口 | 规则 | 存档 | 结算 |
|---|---|---|---|---|
| items.extra_bags | 实局接线（RunState search_opened 放行 extra_ids 前问键），**未覆盖**：本卡无普通搜索掉孤王行囊的同种子对照（08 原测试替身） | 替身（08 search_drop） | 实局：mod08 快照随档（B two_logins） | 不适用 |
| items.affix_new | 实局接线（_stamp_new 先问键），**未覆盖**：本卡无搜索打词条实跑（08 原测试替身） | 替身 | 实局 | 不适用 |
| items.affix_effects | 实局：compile_player 编克隆棋盘（B compile） | 实局 | 实局 | 实局：实物词条不动（audit_rows） |
| items.solo_bags | 实局接线（同一 view_board），**未覆盖**：本卡无独占行囊四组合实跑；悬浮提示（ui/inventory/build_tip.gd 独行行）**待接** | 替身（08） | 实局 | 不适用 |
| items.affix_lock | 不适用（P05 加工位不在本基线，交 MOD-11/13） | 替身（08 quote） | 不适用 | 不适用 |
| items.sets | 实局接线（compile_player 不并套装修饰/规则），**仅替身**对照（08 compile_views） | 替身 | 实局 | 不适用 |
| items.growth | 实局：GrowthModule 不累计、不清零（B accumulate）；续玩重开按当前位置重建（B two_logins） | 实局 | 实局：mod08_resuming | 不适用 |
| items.honor | 实局：HonorModule 胜利不加点（B accumulate） | 实局 | 实局 | 不适用 |
| items.growth_effects | 实局：编译 = 初阶（B compile）；扎根锁原样不动 | 实局 | 实局 | 不适用 |
| items.wear | 实局：WearModule 不扣不碎、供能照常（B accumulate） | 实局 | 实局 | 不适用 |

## MOD-09 进度与辅助（progress.* / assist.*）

| 键 | 入口 | 规则 | 存档 | 结算 |
|---|---|---|---|---|
| progress.xp | 实局：LevelModule.gain 四类来源拒绝，信仰经验照加；祷告选项不出（B xp） | 实局 | 实局：mod09 快照随档（B two_logins） | 不适用（经验是局内） |
| progress.codex | 不适用 | 实局 | 局外图鉴还原 | 实局：本局点亮 0、旧图鉴不动（A fail/extract）；图鉴类成就暂停（接线，**未单测**） |
| progress.achievements | 不适用 | 实局 | 不适用 | 实局：不检查不授予，补发难度解锁照常（A fail） |
| progress.stats | 不适用 | 实局 | 实局：mod09_ledger 随档 | 实局：runs.jsonl 不写（接线）、战后伤害统计不写（A battle_points） |
| progress.replay | 不适用 | 实局 | 实局：mod09_ledger 随档 | 实局：回放簿不写（A battle_points）；同一场事件号只写一次 |
| assist.preview | 实局接线（map_screen 节点浮窗不算预览），**未覆盖**界面截图 | 替身（09 assist） | 实局 | 不适用 |
| assist.trial | 实局接线（背包窗不出「试算」键，直调拒绝），**未覆盖**界面截图 | 替身（09 assist） | 实局 | 不适用 |

## 结算侧营地键（05，A1 接表）

| 键 | 入口 | 规则 | 存档 | 结算 |
|---|---|---|---|---|
| camp.commissions | 07 已接 | 05 | 不适用 | 实局：不汇入、告示栏不动；到来事实照记（A fail/extract） |
| camp.nursery | 07 已接 | 05 | 不适用 | 接线（与 07 苗圃只读同判），**未单测**结算一格 |
| camp.barter | 07 已接 | 05 | 不适用 | 实局：不补货（A fail） |
| camp.market | 07 已接 | 05 | 不适用 | 实局：关集市仍按清单价结收费预设（B market_preset） |

## 四项重点对照

| 对照 | 结果 | 用例 |
|---|---|---|
| 关市场仍结预设 | 实局通过：camp.market 关，出发按收费预设清单价扣一次，开局照常 | B run_market_preset |
| 关军功仍长自然件 | 实局通过：items.honor 关，奉自然之神的种子走步照长；胜利军功不加 | B run_accumulate |
| 关倒计时仍计食物时长 | 实局通过：countdown 关，走一步食物剩余减一 | B run_food_countdown |
| 关日志仍完成解锁 | 实局通过：progress.stats/replay/achievements 关，章节许诺的解锁照给 | B run_unlock_without_log |
