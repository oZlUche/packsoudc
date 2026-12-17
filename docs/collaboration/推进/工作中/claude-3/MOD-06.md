# MOD-06 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m06) · [接口与交付](../../发布/模块化核查与分批改造.md#接口与交付) · [共同交付要求](../../发布/功能开关与背包决策.md) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-06 地图生成与行动 · r1（三线，T34 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `00ac02e5`
- 认领时间：2026-12-17T11:40:00Z
- 基线 SHA：`f0b27aa23a8df78ea3d05962687881dad507dcba`（main，#1782 后）
- 远端分支：`collab/mod-06-map-r1`，草稿 PR 目标 `main`，候选勿合并
- 目标：按建图前、落点、交互、耗时四段产出地图策略；稀有点、资源合并、事件及特殊试炼、普通与精英箱、搜索及风险、节点商店、付费撤离、猎手、侵蚀、负重、预算和倒计时分键；保留基础敌人、原图可达性和普通撤离；缺内容不生成死按钮；预置必经点无合法替代时开局前拒绝组合
- 允许写入范围：本文件与同级 `MOD-06-evidence/`（含 `.gdignore`）；新增 `core/run/mod_06/`（含 UID）、`tests/**/test_mod_06_*.gd`、`tools/mod_06_*`。不改宿主、全局翻译、正式内容、正式默认值或他人分支
- 交件点：A1 四段策略与键表（替身 + 真实章节）；A2 固定图与生成图各一份的逐项对照（关箱、关付费撤离、关资源合并、猎手 / 侵蚀互关、只关预算、关倒计时、关负重），交 07 点位、可交互命令及代价对照表

## 交件（A1 + A2）

- 代码 SHA：见 PR #1790 头提交；可测提交 `3510e8195`（快速层跑在 `7b52a928e`，两者之间只改了 `mod06_matrix.gd` / 测试 / 工具与证据，宿主零改动）
- 写入：只新增 `core/run/mod_06/`（8 个脚本 + UID）、`tests/run/test_mod_06_policy.gd`、`tests/run/test_mod_06_switches.gd`、`tools/mod_06_map.gd`、本记录与 `MOD-06-evidence/`。**宿主、全局翻译、正式内容、正式默认值均未改**；没有界面改动，所以无键鼠 / 中英三档 / 窄窗截图。

### 入口

```gdscript
var cfg := Mod06Config.from(raw_switches)          # 冻结：独立键 > 旧键(countdown/hunters/erosion) > 默认开
cfg.query(&"map.chest")                            # {enabled, reason: ""|disabled|requires:<键>|..., deps, phase, owner, source, invalid}
var refusal := Mod06Check.refuse(chapter, cfg, seed)   # 预设图必经点无合法替代 → [{id, type, key, reason: must_pass}]
var res := Mod06Run.start(chapter, seed, items, enemies, sets, cfg, args)  # {run, chapter, rejected, report{build, removed, dead}}
Mod06Run.restore(loaded_run, run.module_inputs[Mod06Run.INPUT])            # 读档后按本趟快照重套规则副本
Mod06Run.plant_trial(run, cfg)                     # 代替 GameFlow 里的 JimiePath.plant
Mod06Actions.table(run) / Mod06Actions.clock(run)  # 07 的点位、命令、代价与耗时一段
```

### 键表（`Mod06Keys`，15 键，全部默认开）

| 键 | 阶段 | 硬依赖 | 宿主服务 / 存档 | 关闭后 |
|---|---|---|---|---|
| map.search | 落点 | — | `NodeEvents._open_search` / search_kind | 搜索点改过路点，随机点不揭成搜索 |
| map.rare | 建图前 | search | `RareNodes.roll` / search_kind | 稀有种类直接摘掉，不掷名额 |
| map.resource_merge | 建图前 | search | `ResourceNodes.unify` / resource_kinds | 每个资源点只留自己的种类 |
| map.search_risk | 交互 | search | `SearchRules.encounter_curve` | 遭遇概率 0，每搜一掷保留，翻到的东西逐次一致 |
| map.events | 落点 | — | `EventPlacer.fill`、`NodeEvents.reveal` / event、event_group | 事件点改过路点，任何点不挂事件，随机点不揭成事件 |
| map.trials | 落点 | events | `JimiePath.plant` | 不种特殊试炼 |
| map.chest | 建图前 | — | `ChestPlacer.roll` / chest | 箱点在抽箱池之前改过路点，随机点不揭成箱 |
| map.elite_chest | 交互 | — | `NodeEvents._gets_elite_chest` | 精英打赢不留箱（候选只覆盖 A0，见观察 2） |
| map.shop | 落点 | — | `NodeEvents._open_shop` | 商店改过路点，随机点不揭成商店 |
| map.paid_extract | 落点 | — | `PaidExtracts.mark` / fee | 所有撤离点免费，普通撤离保留 |
| map.hunters | 耗时 | — | `HunterMechanic`（旧键 hunters） | 不装猎手，侵蚀照常 |
| map.erosion | 耗时 | — | `ErosionMechanic`（旧键 erosion） | 不装侵蚀，猎手照常 |
| map.encumbrance | 耗时 | — | 章节 `encumbrance_rules` | 走路倍数 1，无战斗减益 |
| map.countdown | 耗时 | — | `CountdownModule`（旧键 countdown） | 无步数上限、无超时失败、无过半关点、无预算扣步；行动时钟照走 |
| map.budget | 耗时 | countdown | `CountdownModule` carry_value | 超带不扣步，倒计时保留 |

共用底座不登记、不能关：基础敌人（战斗 / 精英 / 核心）、原图点边、免费撤离、物品归属、结算。

### 四段怎么做（不改宿主的候选做法）

1. **建图前**：`Mod06MapSource` 包住章节的地图来源，拿到图后、任何落点之前把关掉类型的点改成过路点（`type = junction`，原类型与原因写在 `content.mod06_off`），点号、边、内容种子不动；关稀有点时同时摘掉稀有种类。
2. **落点**：宿主照常放敌人 / 事件 / 宝箱 / 付费撤离；`Mod06Run.settle` 去掉关掉项写进点里的 fee、event、合并种类（不掷随机数），再把开着但缺内容的点改成过路点（原因 `no_content`）。
3. **交互**：`Mod06RulesView` 给节点事件换规则副本（随机权重去掉关掉的类型、遭遇曲线归零、精英稀有度 -1），共用资源不动。
4. **耗时**：倒计时 / 猎手 / 侵蚀写回宿主既有开关；负重关了章节副本不带负重规则；预算关了 carry_value 按 0。
5. **拒绝**：预设图上关掉的类型若有必经点（拿掉它所有出生点到不了任何撤离 / 核心），开局前拒绝并给点号与键；生成图的过路点算合法替代。slice_ruins 关搜索会被拒（点 2）。

### 卡上 A2 逐行实测（种子 7、11、23，表见证据）

| 卡上要求 | 结果 |
|---|---|
| 固定图和生成图各跑一份 | slice_ruins（预设）+ free_mode（环形生成），17 个场景 × 2 图 × 3 种子，「预期外改动」全部为无 |
| 关箱不抽箱池 | 箱点在 `ChestPlacer.roll` 前已是过路点；图上无 chest 内容，随机权重无 chest；实例号、局内随机流一致 |
| 关付费撤离仍能从免费点走 | A0 free_mode 原版 1 个付费点 → 候选 0；撤离点数不变（slice 本来就没有付费点） |
| 关资源合并保留原资源 | 资源点数不变，每点只剩自己的种类（free_mode 5 点） |
| 关猎手仍有侵蚀，反向也跑 | A10 下 hunters_off：猎手 否、侵蚀 是；erosion_off：反之；两图都跑 |
| 只关预算保留倒计时 | 构造章节副本预算 100、超带 300：原版 56 / 16 步 → 候选 60 / 20 步，倒计时仍在 |
| 关倒计时停扣步、超时、关点，时钟照走 | 上限 0、无超时失败、无关点；实局走一步行动时钟 +1，相位仍 ON_MAP |
| 关负重同路耗时和战斗修正回基础值 | 角色副本负重上限 1：原版 2 倍 / 3 级 → 候选 1 倍 / 0 级，`encumbrance == null` |
| 缺内容不生成死按钮 | 每个场景逐点查：有类型就有命令，过路点没有命令 |
| 默认对照 / 全关 / 逐个关 / 缺服务 | default 两图逐点与原版一致；all_off 与 all_off_keep_search；逐键各一场景；缺服务见 `sweep_dead` 与手搭图 |
| 旧档跨两次存退 | 候选实局 to_dict → from_dict → restore 两次：快照、图逐点一致，规则副本重新套上，倒计时仍不装 |
| 关闭不额外抽取、收费、扣时、写进度 | 每场景比实例号计数、局内随机流计数、钱、棋盘道具号：全部一致；踩过路点不出事件、不收钱、不动随机流 |
| 可见内容池本应变化 | 关事件 / 关搜索时事件点减少（23→0 / 23→8），单列断言，其余流不变 |

### 命令与退出码（Godot 4.7.1 stable a13da4feb，Linux）

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_06` | 2 套件 594 项断言通过 | 0 |
| `godot --headless --path . --script res://tools/mod_06_map.gd -- --seed=7 --out=…/table.md`（11、23 同） | 3 张表 | 0 |
| 告警（`tools/warnings.sh` 同步骤，收集器先等 25 s 再连） | 12 条，全是基线（11 条 `tools/field_kit/*` INTEGER_DIVISION + `core/run/run_module.gd:46`），本卡新增 0 | — |
| 快速层 `bash tools/test.sh`（分离 worktree，`7b52a928e`） | 441 套件 60865 项断言全部通过，SCRIPT ERROR 0、非预期 ERROR 0；脚本末尾的告警收集器在云容器里没连上（同上），判 1 | 1（仅告警收集未连上） |

### 证据

- `MOD-06-evidence/table.md`（种子 7，含 07 点位、命令、代价两张表：全开 / 全关）、`table-seed11.md`、`table-seed23.md`。

### 构造 / 真实 / 未接

- 真实：两张正式章节、A10 难度、马库斯、真实节点事件与旅程、真实存读。
- 构造：预算场景用章节副本（预算 100，正式章节目前都不设预算）；负重场景用角色副本（上限 1）；必经点拒绝另用手搭三点直线图。
- 未接：都没接进 GameFlow / 开局屏；宿主接线点列在 `Mod06Run.HOST_POINTS`，由一线 MOD-07 接。**未在 main 生效。**

### 观察（交检验区，不在本卡修）

1. 关倒计时会改变 A5 起「只留一个撤离点」留下的是哪一个：宿主先由倒计时模块标「过半关闭」，再 `DifficultyMap.keep_one_extract`，所以关倒计时（含旧键 `countdown: false`）后留下的撤离点不同（种子 11：原版留 35、关后留 32）。这是宿主既有耦合，本卡按预期改动计入。
2. A10 等难度自带精英稀有度（`DifficultyDef.elite_rarity = 3`）会盖过掉落规则，候选的掉落规则副本挡不住；需要宿主在 `NodeEvents._gets_elite_chest` 查 `map.elite_chest`。
3. 候选里关稀有点时宿主的 `RareNodes.roll` 仍按种类各自的独立种子掷名额（没有候选点，结果丢弃，不影响别的流）；接线后应在调用前跳过。关付费撤离、关事件、关资源合并同理是「宿主放完再去掉」，不掷新随机数。
4. 测试 `t.uncovered` 会让单套件退出 1，本卡不用它，改写进这里。

### 请 Codex 定

1. 过路点用 `type = junction` + `content.mod06_off` 表示（地图上画成路口，浮窗说「几条路在这里交汇」）。可以吗，还是要单独的「空点」样式 / 文案（那就要一线改界面）？
2. 「预置必经点无合法替代」按「预设图上拿掉它所有出生点都到不了终点」判定、生成图不拒绝。这个口径对吗？slice_ruins 关搜索会被拒。
3. 独立键写非布尔值：本卡按「错误配置不启用新候选」沿用开；旧键沿用宿主旧含义（非布尔即关）。两者不一致，要统一吗？
4. 关事件时连带清掉其他类型点上挂的事件（搜索点的开场事件、撤离点的 `extract_default`），撤离仍可用。是否要保留撤离点 / 搜索点自带的那类事件，只关「事件玩法」？

### 余量

- 下一张 MOD-09（`collab/mod-09-progress-r1`）。
