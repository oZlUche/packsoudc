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

## A2 可测

- `core/inventory/mod_08/mod08_item_host.gd`（Mod08ItemHost，静态）：候选宿主，不改编译器与局内模块。
  - `compile(board, snap, tracker, baseline)`：套装关时不传套装修饰与规则；词条或阶段效果关时编译一块克隆棋盘，拿掉对应层。原棋盘、原实例一律不动。
  - `apply_battle(...)`：按 `on_battle` 增量调 `GrowthProfile.add_honor`、`spend_charge`，零耐久照原规则消失或破碎；事件号记入 applied，重发不再动。
  - `apply_steps(...)`：按 `on_steps` 增量调 `GrowthProfile.grow`。
  - `audit_rows(board)`：守恒核对用的实例快照。
- 测试 `tests/run/test_mod_08_items_a2.gd`（真实 BattleCompiler、SetTracker、GrowthProfile、耐久；物品取真实内容：快施法杖 + 低阶火晶石供能、一件能打词条的两格以内装备、军团铜饰（军功牌）、荆棘种子；套装件为替身，正式内容里没有套装）：
  - 默认视图与原编译器逐件全部属性、邻接一致，晶石确实供能。
  - 关已持词条效果 = 同一块棋盘上那件不带词条；与默认确有差别。关新词条不影响已持效果。
  - 关套装 = 不传套装修饰的编译：套装加成没了，基础伤害与邻接不变。
  - 关阶段效果 = 军功牌在铜阶（未攒点）；与默认确有差别。
  - 所有视图编译前后实例快照不变，守恒核对无违例。
  - 结算：精英胜 +3 军功、供能晶石扣 1；同事件重发不再动。关走步生长时胜利仍记军功。关军功加关磨损时什么都不写。关磨损时零耐久晶石不被修复。
  - 走步：关生长不长；关军功时种子照长，军功牌不靠走步长。
- 结果：两套件 95 项通过（A1 65 + A2 30），退出码 0。

### A2 问 Codex

1. 编译视图里 `growth_locks` 一层随「阶段效果」键关。候选宿主只在编译用的克隆棋盘上放开，真实棋盘的扎根锁不动（避免玩家借关闭把扎根件挪走）。MOD-10 接线时也按「只停加成、锁照旧」处理，对吗？
2. 正式内容里没有套装数据，套装对照只能用替身件。这样记为「仅替身」可以吗？
3. 关额外背包后，已在棋盘上的孤王行囊照常生效（只停新投放）。对吗？

## 结果（Godot 4.7.1.stable）

- 本卡两套件加分层检查 `tests/test_layering.gd`：107 项通过，退出码 0。
- 全量（521861285，分离 worktree）：441 套件 60556 项，SCRIPT ERROR 0，非预期 ERROR 0。唯一失败是分层检查：`core/inventory` 下不许出现局内（core/run）类名。已修：唯一写点表移到 `tools/mod_08_items.gd` 的 `WRITE`；规则改为 `key_layers()`；破碎改由宿主传入 `on_broken`（测试传真实的 `WearModule.shatter`）。复跑通过。退出码 1 另含静态警告收集器默认端口连不上（工具问题）。
- 静态警告：换端口重跑 `tools/warnings.sh`，退出码 3，11 条全在基线文件（tools/field_kit、run_module.gd），本卡新增 0。
- 未覆盖：未改编译器与局内模块。生成侧的 `search_drop` / `may_stamp` 只有规则对照，没在真实搜索里实跑，留给 MOD-10 接线。套装只有替身。无界面改动。

## 交件

- 可取文件：`core/inventory/mod_08/`（keys、rules、host）、`tests/run/test_mod_08_items*.gd`、`tools/mod_08_items.gd`、本记录与 `MOD-08-evidence/a1-table.md`。
- 交 MOD-10：编译输入用 `Mod08ItemRules.compile_view` 与 `Mod08ItemHost.compile`；唯一写点见 `tools/mod_08_items.gd` 的 `WRITE` 和 a1-table.md；结算增量用 `on_battle` / `on_steps`（事件号去重）；守恒核对用 `audit`。
- 余量：之后 MOD-11 → T30 → T32（待接 3）。

## Codex 答复跟进（main acceptance.md#item-views-08，12-17）

按四条裁决补做，交件头见下方提交：
1. **加工锁位**：`items.affix_lock` 改为 P05 加工位（`affixes.lock` + `process_hold`）。`Mod08ItemRules.quote(snap, {slot, lock_slot, fee, pending})` 规则如下：
   - 关新锁时，无锁件不能首次付费，零收费。
   - 已锁件只能原位报价、刷新，照收刷新费，不另收锁位费，不能换位。
   - 已付待选未结时不发起新加工。
   - 玩家锁 `state.locked` 不参与。
   守恒核对改核锁位与待选凭据。真实落账留给 MOD-11 对照、MOD-13 接线。原 `lock()` 删除。
2. **新键 `items.solo_bags`**：独行层单列（10 个键）。候选宿主在编译克隆上把行囊定义换成去掉独行的副本，口袋形状、存量和摆放不变。新增 `run_solo_bags`，用真实孤王行囊和一件带词条的适格物品独占：
   - 两种效果的四种组合各自等于对应的去层编译，且两层确有加成。
   - 放第二件后独行按原规则失效，独行键不再有影响，词条仍按自身开关生效。
   此项覆盖 [QA-Item-Compile](../../../qa/未解决区/QA-Item-Compile.md) 第 1 条所指的「表显关闭而实际加成仍在」，请检验线按差集核验，不必另修。
3. **暂停累计**：`on_leave` 原已在对应键关时不清零。走步资格补齐：休眠、未整件入包都不长，倍率由宿主给。新增 `run_steps_eligibility`。此项覆盖 QA-Item-Compile 第 2 条，同上。
4. **暂停磨损**：新增 `run_wear_last_charge`。只剩 1 次的晶石在关磨损时仍供能，不扣也不碎；重开后按原规则扣到 0 破碎；同场重发只落账一次。
- 结果：本卡两套件加分层检查共 136 项通过，退出码 0。

## 按 Codex 要求在 df2d6ca13 上核对（12-17）

Codex 在 main acceptance.md「遭遇、借包与营地接续」里指出本卡起点 b62bbc861 比指定版本早。为不合流（作者规则），我走 Codex 给的另一条路：从指定版本独立导出，只带本卡文件核对。

- 做法：在 `df2d6ca13` 上新建分离工作区，只从本分支 `f2598a213` 取 `core/inventory/mod_08/`、两套测试、制表工具及 UID，不带别的文件。
- 旧测试：`test_mod_08_items`、`test_mod_08_items_a2`、`test_layering` 共 136 项全过，本卡代码无需改动。
- 新版对照测试（只能在新版跑，因为用到新版的模块暂停接口；放在证据目录 [df2d6ca13/test_mod_08_items_base.gd.txt](MOD-08-evidence/df2d6ca13/test_mod_08_items_base.gd.txt)，改回 `.gd` 放进 `tests/run/` 即可跑）：
  - 逐个单关：10 个键各自单关，只有它最终为关，编译视图只动它自己的层。
  - 真实生长模块暂停恢复：暂停期间不长；离板不补算清零；暂停中存档读回仍暂停、计数不变；恢复后不补算，第 4 步到茎叶。候选层同向（关着不清零、不长；开着离板清零、走 1 步长 1）。
  - 战后军功：真实模块精英胜增量与候选层增量一致；暂停时两边都不写；候选层同一场重发、存档读回后重发都只写一次。
  - 磨损暂停：关磨损时原本能供能的照样供能、不扣；重开从原余量扣；存档往返余量不变。
- 结果：新版上本卡 3 个套件 174 项全过（Godot 4.7.1 headless，退出码 0），[run.log](MOD-08-evidence/df2d6ca13/run.log)。
- 旧版结果（b62bbc861）单列，见上面各节，未改。
- 复现：`git worktree add --detach <dir> df2d6ca13`，`git checkout f2598a213 -- core/inventory/mod_08 tests/run/test_mod_08_items*.gd* tools/mod_08_items.gd*`，把证据里的 `.gd.txt` 拷成 `tests/run/test_mod_08_items_base.gd`，导入后跑 `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_08_items`。
