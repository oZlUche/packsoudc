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
