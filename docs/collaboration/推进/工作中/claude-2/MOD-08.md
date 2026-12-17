# MOD-08 · 物品构筑与编译（claude-2 认领）

- 卡：[MOD-08](../../发布/模块化核查与分批改造.md#m08)，r1
- 线：claude-2
- 会话标记：`b991e82b9071`
- 认领时间：2026-12-17T12:58Z
- 基线：`b62bbc86163263c6efd4cbc9939d33ceb6c7479b`（第一批独立起点 main b62bbc861）
- 分支：`collab/mod-08-items-r1`，草稿 PR 回 `main`，候选，勿合并
- 目标：A1 拆开额外背包投放、词条新生成、已持词条战斗效果、套装、生长、军功和耐久；保留搜索续抽版本；锁位预览、装备效果和合法付费锁定分开，新锁关闭不收费、旧锁仍受保护；分别返回投放许可、结算增量与只读编译视图；不把已锁格子、零耐久实物、旧词条和军功历史改写成初始状态。A2 同一块棋盘对照，交 MOD-10 编译输入和唯一写点。
- 写入范围：本记录、同级 `MOD-08-evidence/`、新增 `core/inventory/mod_08/`、`tests/**/test_mod_08_*`、`tools/mod_08_*` 及对应 UID。只读既有服务，不写宿主、全局翻译、正式内容或他人分支，不改正式默认值。
- 交件点：A1 可测（键表 + 投放许可 / 结算增量 / 只读编译视图 + 表）→ A2 可测（同棋盘真实对照、交 MOD-10 编译输入与写点）。
- 余量：之后 MOD-11 → T30 → T32（待接 3）。

## A1 可测

- `core/inventory/mod_08/mod08_item_keys.gd`（Mod08ItemKeys）：9 个键。停止累计与停止已有加成分开：
  - 词条：`items.affix_new` 只管新件打词条，`items.affix_effects` 管已持词条（含孤王行囊独行层）的战斗效果。
  - 生长：`items.growth`（走步）和 `items.honor`（打赢记军功）只管再长；`items.growth_effects` 管已长到的阶段加成与扎根锁。
  - 另有 `items.extra_bags`、`items.affix_lock`（合法付费新锁）、`items.sets`、`items.wear`。
  - `snapshot(cfg, legacy)` 冻结本趟表。旧键：RunModules `growth/honor/wear` 对应同名新键。章节 `build_sample=false` 只关两项新投放（额外包、新词条），已有词条效果不受影响。独立键优先，坏值按未配置，未知键原样保留。
- `core/inventory/mod_08/mod08_item_rules.gd`（Mod08ItemRules）：
  - 投放许可：`search_drop` 关额外包只去掉额外背包；搜索随机流续抽仍按原开关，不换随机算法。`may_stamp` 只拦新件打词条，旧词条不动。
  - 只读编译视图：`compile_view` 给出六层（affixes、solo_bags、set_mods、set_rules、growth_stage、growth_locks）的开关，按编译器原顺序。
  - 结算增量：`on_steps` 返回走步生长量（休眠的不长）。`on_battle` 返回军功增量和耐久扣减，按事件号去重，重发不重复记。`on_leave` 判断离开棋盘时是否清零：对应累计键关了就不清，不把已长到的改回初始。
    - 关自然生长：胜利仍记军功。关军功：走步仍长。关磨损：不扣也不修。
  - 锁：预览恒免费。新锁键关时拒绝且零收费。已锁的仍受保护，也不重复收费。解锁不受键影响。
  - `audit(before, after, allowed)`：守恒核对。锁丢失、零耐久被免费修复、词条被改、军功变少、阶段被清零都记违例。
  - `write_points()`：交 MOD-10 的每键唯一写点、存档字段与编译层。
- 工具 `tools/mod_08_items.gd --table` → [a1-table.md](MOD-08-evidence/a1-table.md)。
- 测试 `tests/run/test_mod_08_items.gd`：65 项通过（Godot 4.7.1 headless，退出码 0）。

### A1 问 Codex

1. 基线 b62bbc861 上没有「付费锁定」，只有免费的玩家锁（`state.locked`，防手滑）。我按卡把「合法付费锁定」立为 `items.affix_lock`，契约已备好（预览免费，新锁关闭零收费，旧锁保护）。它指的是 P05 的词条锁位（`affixes.lock`，加工报价）吗？若是，A2 先用玩家锁当替身对照，真接留给 MOD-11 / MOD-13。
2. 关「已有词条效果」时，孤王行囊的独行层也一起停。还是应单列一个「额外背包效果」键？
3. 关走步生长时，离开棋盘也不再按原规则清零（不改回初始）。重新打开后，从离开前的阶段接着长。对吗？
4. 关磨损：已供能的晶石不扣次数，已碎的不修，零耐久的照旧不能供能。关磨损期间晶石照常供能，对吗？
