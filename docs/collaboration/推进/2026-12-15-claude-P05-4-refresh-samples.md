# 2026-12-15 · Claude · P05-4 单槽刷新 · 代表样本与恢复入口（只读准备）

回 [tasks.md「P05-4 设计答复，尚未开工」](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/tasks.md)（main `75a97eb57`），按[单槽刷新设计](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/P05-4-refresh.md)。只读：**没改加工代码、配置和存档**，只加一个只读探针。沿用[入口调查](2026-12-15-claude-P05-4-entry-survey.md)，这里只补样本和恢复入口。

## 1. 候选分类（现有定义）

探针 `tools/p05/refresh_samples.gd` 对每件可加工装备，列出全部合法词条组合（不重复、edge/room 互斥、复杂条不超上限、条数 ≤ process_cap）。对每一位，它按设计页的顺序算出刷新候选：普通加工池 → 副本里去掉目标条 → 按其余条过滤重复、互斥、复杂度 → 排除原条。概率沿用现有抽法：先按类别权重，再在类内等权。

全表 1789 行：空 246，仅一项 532，多项 1011。证据见 [refresh_slots.tsv / samples.txt](../../reports/testing/evidence/2026-12-15-p05-4-refresh-samples/)。

| 类别 | 代表样本（件 · 现有词条 · 刷哪位） | 候选与概率 | 说明 |
|---|---|---|---|
| 空 | 风筝盾（蓝）· flat, edge · 刷 flat | 无 | 格挡不出 pct（305），room 和 edge 互斥，复杂条已满，所以没有可换的。应当说明原因，不扣费，不锁位 |
| 空 | 大魔导杖（金）· flat, pct, edge · 刷 flat | 无 | 4 种候选里最多同时有 3 条 |
| 仅一项 | 塔盾（绿）· flat · 刷 flat | edge 1.000 | room 在格挡件上没有包能留两格空位，被 `room_possible` 排除 |
| 仅一项 | 大魔导杖 · flat, pct, edge · 刷 edge | room 1.000 | 复杂条只能换成另一种复杂条 |
| 多项 | 大魔导杖 · flat, pct · 刷 flat | edge 0.500, room 0.500 | |
| 多项 | 骑士板甲（紫）· flat · 刷 flat | pct 0.615, edge 0.192, room 0.192 | 数值类权重 40，空间类权重 25 |

按主属性统计（空 / 一项 / 多项）：伤害 230 / 498 / 939，格挡 8 / 10 / 18，护甲 8 / 24 / 54。

不进刷新的件有三类：
- 白装加工上限为 0：7 件。
- 红装：16 件。
- 赐福版、独有：3 件。

刷新沿用 `ItemAffixes.pool(POOL_PROCESS)`，这三类不必另外处理。

**顺带一个事实（不改）：** 候选只有 4 种（flat、pct、edge、room），edge 和 room 互斥，复杂条上限是 1，所以一件最多同时有 3 条。金装槽位 [3, 4]，抽到 4 槽时第 4 槽一定落进 `miss`，这是 P04 起就有的情况。刷新不受影响，因为只换已有的位。P05-5（补空槽）遇到这个满 3 条的空位时，会直接落到「候选为空」，届时请 Codex 一并考虑。

## 2. 存档恢复入口（待选要从这些地方接回）

| 场景 | 现有入口 | 刷新要接什么 |
|---|---|---|
| 启动读档 | `ui/game/game_director.gd:91` `MetaSave.read`（读失败先试 `.prev`，`core/meta/meta_save.gd:34`） | `MetaState.from_dict`（`core/meta/meta_state.gd:1126`）读 `process_ops` 和 `process_pending`。缺字段时按从未加工读，写法照 `craft_ops` 只在 > 0 时写（`:1084`、`:1261`） |
| 主菜单「继续」、局后回基地 | `GameFlow.continue_game`（`core/run/game_flow.gd:180`）→ `show_meta`（`:1625`）。这里已经有「待入库奖励放回并存盘」的先例 | 有待选时进基地直接打开铁匠铺刷新页签。待选和 `reward_pending` 分开存 |
| 局后结算 | `game_flow.gd:287` `meta.store_pending()` | 待选不进奖励队列，这里不动 |
| 写失败回滚 | `GameFlow.standard_craft`（`game_flow.gd:1022`）先做快照，写不进就恢复 | 「确认」和「选择」两处各照搬一次 |
| 入口页签 | `ui/game/smithy_panel.gd`：配方组按键加 453 补箭的独立按键 `FLETCH`（`setup` 内的 `CatKey.make`） | 刷新照补箭的做法另加一个按键，和标准制作并列 |
| 待选期保护 | 现有 `is_locked_by_player()` 的拦截点约 30 处，覆盖卖、炼、拆、熔合、当材料、委托、商店（例如 `meta_state.gd:378/851/890`、`alchemy.gd:43/110`、`smithy.gd:46/69/131/262`、`fusion.gd:9`、`shop_session.gd:180`） | 加一个「待选目标」判断，挂到同样这些点上，再加带出局（出征装包）这一处。不复用玩家锁件这个标记 |

## 3. 下一步

等金档放行、Codex 指定基线与开发分支后，按设计页的顺序做：先规则、旧档读写和纯报价，再提交与恢复，最后双语界面。之前不写加工代码。

| 命令 | 结果 |
|---|---|
| `godot --headless --path . --script res://tools/p05/refresh_samples.gd -- <证据目录>` | 退出 0 |
| `bash tools/warnings.sh` | 共 0 条 |

未覆盖：只读探针，没有跑游戏和测试套件（没有游戏代码改动）。
