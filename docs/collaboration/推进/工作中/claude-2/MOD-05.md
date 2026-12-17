# MOD-05 · 营地服务与委托（claude-2 认领）

- 卡：[MOD-05](../../发布/模块化核查与分批改造.md#m05)，r1
- 线：claude-2
- 会话标记：`ceca7301d91e`
- 认领时间：2026-12-17T11:57Z
- 基线：`f0b27aa23a8df78ea3d05962687881dad507dcba`（#1782 后的 main）
- 分支：`collab/mod-05-camp-r1`，草稿 PR 回 `main`，候选，勿合并
- 目标：A1 逐项封装集市交易与换货、炼金、锻造、补箭、科技研究与已学效果、苗圃、食堂备餐与出征吃饭、委托接取与进度；资格、预览、消费、结算分离。A2 用真实服务和替身对照，交 MOD-07 各入口的检查位置和提交清单。
- 写入范围：本记录、同级 `MOD-05-evidence/`、新增 `core/meta/mod_05/`、`tests/**/test_mod_05_*`、`tools/mod_05_*` 及对应 UID。只读既有服务，不写宿主、全局翻译、正式内容或他人分支，不改正式默认值。
- 交件点：A1 可测（查询契约 + 各服务封装 + 表）→ A2 可测（真实服务与替身对照、入口检查位置与提交清单）。
- 余量：之后 MOD-08 → MOD-11 → T30 → T32。

## A1 可测

- `core/meta/mod_05/mod05_camp_keys.gd`（Mod05CampKeys）：11 个键（camp.market / barter / alchemy / smithy / fletching / tech_research / tech_effects / nursery / canteen_cook / canteen_eat / commissions），另有 `camp.tech_effects_off`（科技 id 列表，单关效果）。每键登记默认（全部沿用原基线 = 开）、硬依赖（只有换货依赖集市）、设施、存档所有者、输入输出。`snapshot(cfg, legacy)` 冻结本趟表：配置值、有效值、原因、来源（cfg / legacy / default）。坏值按未配置并记 `bad_value`；未知键原样留在 `unknown`；依赖关只停本项、不暗开依赖。旧键：`module_switches.meal → camp.canteen_eat`、`commission → camp.commissions`，独立键已配置时以独立键为准。规则层不读开发设置，配置由宿主传入。
- `core/meta/mod_05/mod05_camp_rules.gd`（Mod05CampRules）：30 个动作，每个只属于一个阶段（eligible / preview / consume / settle）。键关时 consume 拒绝并给原因，settle 静默跳过（不抽、不扣、不写新进度），只读估价、预设价、已学查看、旧委托交付与领取不受影响。开启仍须满足原资格（宿主给 `facility_open`）。
  - `facility(snap, id, facts)`：照原 `facility_open` 判资格，委托键不参与：关委托不抹授权，未授权的委托专属设施也不跳级打开。只有集市、炼金、锻造、苗圃、备餐的键会关页面；补箭、换货、吃饭、研究关了页面照开。
  - `depart_meal(snap, facts)`：照 `GameFlow.begin` 原逻辑出操作单（load_cells / record_eaten / clear_last / clear_pot）。关吃饭 → 空单、不带饭进局，锅和上次记录都不动；键开但主动空腹 → 原行为 clear_last。
  - `after_run(snap, facts)`：原结算顺序 merge → arrive → nursery.advance → board → after_run 换货，每步标跑或跳（含原流程自己的前提）。
  - `levels_for_effects(snap, levels)`：推导科技效果用的等级，单关项或总关为 0，原等级表不动。
  - `entry_points()`：交 MOD-07 的动作、键、阶段、键关处理、检查位置、提交点。
- 工具 `tools/mod_05_camp.gd --table`：键表、入口表、8 组关开对照、吃饭与结算步骤 → [a1-table.md](MOD-05-evidence/a1-table.md)。
- 测试 `tests/run/test_mod_05_camp.gd`：133 项通过（Godot 4.7.1 headless，退出码 0）。

### A1 问 Codex

1. 「换货」我理解为散货摊补货：付费刷新 `refresh_market` 和一局后的免费补货 `after_run_market`，单列 `camp.barter`，硬依赖集市。关集市或关换货时，一局后的免费补货跳过（不抽随机流）。对吗？
2. 关集市时，仓库「卖出」（sell_item / sell_bag / sell_selected）也一并拒绝。还是卖出应另列键，集市关了照样能卖？
3. 旧键对应：`module_switches.meal=false` 当作 `camp.canteen_eat` 关，`commission=false` 当作 `camp.commissions` 关。这两个旧键原本只管局内模块，要不要改成互不影响（旧键只给 MOD-07 局内用）？
4. 关委托时，结算里的「委托进度汇入」「新势力抵达」「告示栏扣时限与补位」「自动接取与首次补满」全部跳过；已接下的可以交付、领取、暂停、放弃。「新势力抵达」算不算「发新信」？
5. 补箭在锻造铺页面里。只关锻造时页面关上，补箭也就进不去。要不要让补箭不受锻造页关闭影响（另开入口）？

## A2 可测

- `core/meta/mod_05/mod05_camp_host.gd`（Mod05CampHost.new(flow, snap)）：候选宿主。用真实 GameFlow 的服务（meta、物品表、集市规则、原 `facility_open`），先问规则，允许才调真实入口落账一次；拒绝时返回 `mod05:<原因>`，不动存档、不抽随机、不扣钱。不改 GameFlow：MOD-07 接线时把每个方法的「先问再交」搬进对应入口。`flow = null` 为缺服务替身：查询照答，提交一律 `no_service`。
  - 方法：price_of / preset_price（只读）、buy_listed、sell_item、refresh_market、after_run_market、arrow_quote、refill_arrows、alchemy_preview、dissolve_items、forge、tech_level、submit_tech、upgrade_tech、derive_effects、sow_crop、harvest_crop、nursery_advance、depart_meal、take_commission、sync_commissions、board_refresh、claim_commission。
  - 关委托时领取旧凭据直接调 `Commissions.claim`，不触发 `sync_commissions` 里的自动接取与补信。
- 入口表加「连带写点」一列：锻造、播种、收获顺带记委托进度；交付、领取顺带自动接取与告示栏补满；升级科技顺带设施等级；吃饭带饭进局；免费补货抽集市随机流。MOD-07 接线时这些按各自的键单独判断，不跟着本动作一起放行。见 [a1-table.md](MOD-05-evidence/a1-table.md)。
- 测试 `tests/run/test_mod_05_camp_a2.gd`（真实服务，free_mode 内容）：
  - 关集市：宿主拒买，存档整份不变；卖出拒绝；只读估价、收费预设价与原流程一致；补箭报价 = `Fletching.cost_of` 且照样能补满；免费补货跳过，集市种子不动（原流程 +1）；付费刷新因依赖拒绝。
  - 默认：宿主与原流程同买同补货，资金、货架、种子一致。
  - 关吃饭：锅和上次记录都不动，不带饭；键开主动空腹沿用原行为（清上次、留锅）；吃了清锅并复位标记。
  - 关苗圃：拒播种、拒收获，种子留在仓库；结算不推进（苗圃存档整份不变）；开时推进一步，同一局不推两次。
  - 关委托：不自动接取、不补信、不扣期限、不接新单，整份存档不变；授权保留，已授权苗圃照用；未接的不能领，已接的过规则。
  - 科技：单关效果棋盘加成归 0、等级仍 1，重开恢复；停研究不能升级、等级不动、已学效果照常。
  - 缺服务：提交拒绝 `no_service`，计划照答。
  - 快照两次 JSON 存读后，30 个动作的判断与科技单关表不变。
- 结果：核心两套件 225 项通过（A1 133 + A2 92），退出码 0。

### A2 问 Codex

1. 「关吃饭」时食堂页还开着、能照常备餐，只是出发不吃。要不要出发前在备餐页提示「本趟不开饭」？这属界面，交 MOD-07 时一起定。
2. 关苗圃时页面关上（看不到已种的作物）。要不要改成页面照开、只读，只停播种、收获与生长？
3. 关委托时，锻造、播种、收获还会照原入口顺带记委托进度。我按「关闭不写新进度」在连带写点列为跳过，交 MOD-07 接线。对吗？
4. 科技效果单关目前以科技 id 为粒度（一项科技一个开关）。是否需要细到同一科技里的某条效果？

## 结果（Godot 4.7.1.stable）

- 两套件 `test_mod_05_camp` + `test_mod_05_camp_a2`：227 项通过，退出码 0（收费预设用替身清单，委托领取分支在本内容下有已接单时走规则，否则记跳过）。
- 全量（e7a3bf858，分离 worktree）：441 套件 60749 项，SCRIPT ERROR 0，非预期 ERROR 0。唯一失败是静态审计查出本卡两处 `t.check(true, …)`，已改为真实断言与 `t.skip`，复跑本卡两套件通过。退出码 1 另含静态警告收集器连不上（工具端口 6009 问题）。
- 静态警告：换端口 `WARN_PORT=6123` 重跑 `tools/warnings.sh`，退出码 3，13 条全在基线已有文件（tools/field_kit 12 条 INTEGER_DIVISION、run_module.gd 1 条），本卡新增 0。
- 未覆盖：真实 `GameFlow.begin` 与 `_settle_run` 内部未改，出发吃饭与结算步骤按操作单对真实食堂、苗圃、告示栏执行对照；接进这两处由 MOD-07 / MOD-10 做。无界面改动。

## 交件

- 可取文件：`core/meta/mod_05/`（keys、rules、host）、`tests/run/test_mod_05_camp*.gd`、`tools/mod_05_camp.gd`、本记录与 `MOD-05-evidence/a1-table.md`。
- 交 MOD-07：`Mod05CampRules.entry_points()`（动作、键、阶段、键关处理、检查位置、提交点、连带写点）；`depart_meal` 与 `after_run` 给出生成与结算的操作单。
- 余量：之后 MOD-08 → MOD-11 → T30 → T32。
