# MOD-07 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m07) · [接续范围](../../发布/模块化核查与分批改造.md#switch-follow) · [05/06 交 07 的裁决](../../acceptance.md#camp-map-progress) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-07 局内规则与地图接入 · r1（一线，MOD-04 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `0ac92a7f`
- 认领时间：2026-12-17T15:22:58Z
- 基线 SHA：`df2d6ca138275d45968c9062003f9a6664679746`（接续范围「当前基线」）
- 远端分支：`collab/mod-07-run-r1`，草稿 PR 目标 `main`，候选勿合并
- 目标：A1 接入按点暂存、拖拽合成、地图增益、腰带、主动技能、进食和烤制的单关（关暂存仅可取回、不静默丢弃；关合成正常摆放；禁腰带不冻固有技能；关营地餐食仍可吃口粮；关烤制不改生食）；A2 取 05、06 接线，营地与局内开关分离、出生点与 A10 精英箱、抽取前判定，交 10 局内经验写点
- 允许写入范围：本文件与同级 `MOD-07-evidence/`（含 `.gdignore`）；RunState、GameFlow 出征与营地调用、RunContext、地图建图与旅行、NodeEvents、局内模块、交互组件与相关服务提交点；按取件清单导入 04（module_manifest）、05（`core/meta/mod_05/`）、06（`core/run/mod_06/`）文件；新增 `tests/**/test_mod_07_*`、`tools/mod_07_*` 及 UID。不改正式默认值、其他线文件
- 交件点：A1 局内七项单关 + 测试；A2 05/06 接线实跑 + 交 10 写点

## 交件 A1（r1）

- 提交：代码与测试 `a70e980a0`、`1ba9257d4`；吸收 main [#1816](https://github.com/oZlUche/packsoudc/pull/1816) 的 `542e0f3ce`（cherry-pick 为 `8cf0c693f`，修基线既有的字集「餐」、「行动点」、棘轮三红，同 MOD-04）
- 键表 `core/run/mod_07/mod07_keys.gd`（`Mod07Keys` v1）：七项能力里暂存 `node_storage`、合成 `crafting`、地图增益 `buff`、腰带 `belt`、进食 `food`、营地餐食 `meal` 沿用 main 已有模块键，不另造同名开关；原来没有开关的主动技能 `run.skills`、烤制 `run.roast` 新增独立键
- `Mod07Config`（`core/run/mod_07/mod07_config.gd`）：读法同 MOD-06，未写 = 开，写 false = 关（disabled），非布尔 = invalid 回默认开；开局冻结在 `RunState.mod07`，存档写原值快照 `mod07`；正式续玩按当前共享设置，回放按快照
- 逐项
  - **暂存**：`NodeStorageModule` 暂停时到点仍取回原有暂存（只可取回，不再存新的）；暂存未装或暂停时，离点遗留的实物由 `RunState._keep_ground` 按原整理流程留在该点（`RunState.ground_kept`，存档键 `ground_kept`），回到该点先还回地上。不丢、不带走、不复制；地图上的离点提醒照旧
  - **合成**：关了照常摆放（棋盘与地面）
  - **地图增益 / 腰带**：沿用模块暂停，hook 不可达；禁腰带时角色固有主动技能照常可用
  - **主动技能**：`RunSkills.can_use` 关了返回「主动技能未启用」，直调 `use_skill` 拒绝、不扣次数与冷却；已立旗的照常结算；不影响腰带
  - **进食 / 营地餐食**：关 meal 仍可吃口粮（FoodModule 照常）
  - **烤制**：`Roast.enabled(run)` / `can_roast(run)`；关了单件烤、全部烤都拒绝，背包菜单不出【烤】；`is_raw_meat` 与生食可吃判定不变；局外食堂烤肉不归这个键（营地与局内分离）
- 测试 `tests/run/test_mod_07_run.gd` 4 组（键、暂存、合成 / 增益 / 腰带 / 技能、口粮 / 烤制）；改 `tests/run/test_run_modules.gd` `run_follow_config` 两处旧预期：暂停的暂存收到「到点」现在会取回（原断言「暂停期间信号不改模块状态」排除 node_storage 并新增「暂停的暂存到点仍取回」，「节点物品保留」改为「取回的节点物品跟存档」），原场景保留
- 相关套件（技能、进食、地面、暂存、掉落、P04 可靠性、局内布局、字集、分层、存档等）1516 项只红基线既有字集项；cherry-pick 后全过；静态警告 0
- 全量（`1ba9257d4`）：441 套件 60748 项，只红静态审计一条（本卡测试一处 `or true`），已改为真实断言（下一提交），复跑本卡、审计与取入的 05/06 四套件全过；静态警告 0

### 待 Codex 确认

1. 关暂存时「离点遗留的实物」我按「原整理流程留在该点」实现（不丢、不带走，回来能取），因此关与开在玩家眼里差别只在「新的不算暂存」这层语义上。若想让关暂存更有感（例如离点必须先收拾、或允许明确丢弃），请指定；我没有选「拒绝离点」是怕背包满时卡死
2. 主动技能关闭时，界面按钮仍显示、点了提示「主动技能未启用」；是否改为整块隐藏

## 交件 A2（r1）

- 提交：取件 `692e78e80`（MOD-05 `5232721fd` 的 `core/meta/mod_05/`、两套测试、制表工具；MOD-06 `b858c92e9` 的 `core/run/mod_06/`、两套测试、工具，原样）；地图接线 `855061e5c`；营地接线 `2bd06c5dc`；A10 精英箱与记录见本节后续提交
- 取入的两版在本基线原样全过（888 项）；`mod06_matrix.gd` 第 109 行注释里「耦」不在字集（全量字集项红），改为「连带关系」，仅此一处改动

### 06 · 地图开关接进正式开局与续玩

- `GameFlow.mod06_config()`：共享设置里写了 `map.*` 键才建本趟配置；没写（含只写旧 countdown / hunters / erosion）走原路，同种子地图与原版逐字一致
- `GameFlow.begin`：章节副本（建图前换类型、关负重去规则）→ `Mod06Check.refuse` 先查所有出生点与必经点，拒绝时 `mod06_refusal` 列点号与键，**不扣钱、不出发**；通过后旧键按 06 规则合并、预算关则带入价值按 0；开局后 `Mod06Run.settle`；特殊试炼改调 `Mod06Run.plant_trial`（关了不种、不掷）
- 存档：`RunState` 写 `mod06` 快照；`GameFlow.continue_run` 用快照 `Mod06Run.restore` 重套规则副本；负重关了读档后也去掉负重规则（06 候选在读档后会因章节按 id 重载而回到有负重，这里补上）
- **A10 精英箱**：难度自带的精英箱稀有度（A9 起 `elite_rarity = 3`）走 `LootContext`，会绕过 06 对掉落规则副本的 `elite_rarity = -1`。宿主在 `NodeEvents._gets_elite_chest` 抽箱前判 `no_elite_chest`（开局与读档按快照设），难度自带的同样不留
- 测试 `tests/run/test_mod_07_map.gd`：默认原路、关商店 / 付费撤离 / 箱（类型、费、规则副本、两次读档仍按快照、清空设置下一趟才采新配置）、关负重（开局与读档）、必经点拒绝不扣钱、A10 精英箱（开 / 关 × 开局 / 读档）

### 05 · 营地开关接进 GameFlow 入口（先问再交）

- `GameFlow.camp_snapshot()` 现读共享设置的 `camp.*`；`camp_why(action)` 拒绝返回「这项服务没有开启」，入口在查别的条件之前先问，拒绝不扣、不抽、不写；界面、快捷键、直调走同一入口
- 落实 [acceptance#camp-map-progress](../../acceptance.md#camp-map-progress) 五条（改取入的 05 表与对应旧预期，原场景保留）
  1. 换货（付费刷新 / 局后免费补货）依赖集市，任一关闭不扣费、不抽补货随机
  2. 新键 `camp.sell`：单件、整包、批量三处同判；关集市仍可卖，关卖出仍可估价与购买
  3. `Mod05CampKeys.LEGACY` 清空：旧 meal、commission 只管局内
  4. 委托关：不接新信、不自动接、不补满告示栏，锻造 / 播种 / 收获不写旁路进度；已有凭据的报告、领取、暂停、放弃照旧；不抹已开设施
  5. 锻造关、补箭开：铁匠铺照进，只显示补箭；两项都关不留入口
- MOD-05 A2 四项：备餐可用而出发吃饭关时备餐页常驻「本趟不自动用餐，已备餐食会保留」，出发不弹窗、不清锅、不抹上次方案；苗圃停用仍可查看，不能播种、拖入、收获；科技效果按 ID 关停，走原 `derive_techs` 入口，等级不动、恢复无叠加，研究关保留已学
- 测试 `tests/run/test_mod_07_camp.gd`：集市 / 卖出 / 换货、锻造 / 补箭、苗圃 / 委托 / 旧键、出发吃饭（真实 `begin`）、科技效果

### 交 10

- **局内经验唯一写点**：`LevelModule.gain(raw, source)`（`core/run/modules/level_module.gd`），来源 event（`_event_gain`，hook `level_gain`）、prayer（`pray`）、offering、battle、depth；09 的 `progress.xp` 判定放在 `gain` 入口前即可覆盖五处
- **营地结算判断**：`Mod05CampRules.AFTER_RUN`（commission.merge / arrive / board、nursery.advance、barter.after_run）。本卡只接了 `after_run_market` 的补货判断（`camp_why("barter.after_run")`）；`_settle_run` 里其余几步由 10 用同一个 `camp_why` 判，不要再提交一次
- **地图快照**：`RunState.module_inputs[Mod06Run.INPUT]`（存档键 `mod06`）

### 未覆盖与待 Codex 确认

1. 卡上「实跑备餐取消与出发、走图存退、搜取、战斗、撤离，比较库存和行动数」：本卡实跑覆盖了出发吃饭（真实 `begin`）、地图开关两次存读、暂存往返两节点（A1）；整趟搜取 + 战斗 + 撤离的两版库存与行动数对照没有做成一条用例（事件关掉后路线上的事件选择会改库存，同路径对照需要先定比较口径）。请确认是否要补，以及以什么口径
2. 食堂编辑（锅 / 菜单）只靠设施关页拦住，未在每个 `canteen_*` 直调入口逐个判

### 自测

- 全量（`2bd06c5dc`）：447 套件 61653 项，只红字集一项（取入的 `mod06_matrix.gd` 注释「耦」），已改；之后加了 A10 精英箱判定与用例，复跑 MOD-07 三套件、06 两套件、字集、静态审计、精英箱与难度掉落相关、GameFlow 共 2000+ 项全过；静态警告 0
