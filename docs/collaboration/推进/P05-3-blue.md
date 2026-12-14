# P05-3 蓝档执行单 · Claude

[协作分支 collab/p05-3-blue](https://github.com/oZlUche/packsoudc/tree/collab/p05-3-blue) 从 [#1316](https://github.com/oZlUche/packsoudc/pull/1316) 的 `59b526cad` 分出 · [任务与 B5](P05.md) · [验收状态](acceptance.md)。白绿已通过，仅试蓝档，紫金继续关。保留现有补缺、真料首制权益与白绿规则。

## 并行分工

- Claude 在协作分支实现蓝档，先跑通长弓路线。新 PR 指向 `claude/project-thread-3vgitf`，避免把尚未交付的 P05 直接带入 main。先看 main 的任务与验收页。若父分支有新修复，纳入后标明新的被测 SHA。
- 主 Codex 负责机制设计和阶段验收。排查 Codex 与 Claude 按[跨机制排查分工](../qa/README.md)跟进缺陷复现、修复及复测。Claude 在开发页和独立简报交接，附分支与 PR。
- 蓝档通过前可并行整理下一档的配方差异，仍按逐档顺序开放。优先交付第一条玩家可操作的路线。既有回归保留，没变化的旧结论直接引用。

## 先让长弓跑通

铁匠铺 2 级，未探索时显示锁定原因。先确认自然来源可达，通过普通搜索或正常战利品实际发现长弓，未带出也能在结算后解锁。重载后用尘制长弓、入仓、再出发。另走真料和混料。先交这条可玩路线，附种子、节点、操作和 SHA，余下蓝档沿用同一机制。

- `core/run/run_state.gd` 的 `_search_found` 和 `_offer_loot` 已有来源记录。只在实际揭示普通搜索实物或正常新战利品时按定义记一次，保留原来源，排除预览、商店、制作、仓库带入和回放。注意 `_offer_loot` 是共用入口，先核实调用来源。随局中存档、RunResult 与 MetaState.absorb 合并，含失败结算。旧档无可靠记录时不猜历史，保留旧路径。无需给交易物品加来源定价标记。
- `MetaState.light_codex` 同时写图鉴和 lore，`RunState._placed` 也会写 lore，二者单独都不能证明探索。现有 `StandardCraft.why_closed` 只查名单、开关、科技、等级。请在 `core/meta/standard_craft.gd` 补 discovered 判断，确保 plan、craft 和 `GameFlow.standard_craft` 提交时都复核。`ui/game/smithy_panel.gd` 沿用报价显示中英原因，旧 `flow.forge` 保持原权益。

## 当前六张蓝色产物配方

- `data/authoring/balance/craft_rules.json` 按定义显式纳入。先核对主属性和有效词条池。长弓 smith_longbow、板甲 smith_plate_cuirass 为普通定料，放血刀 smith_bloodletter 有 1 个 stone 格，均需铺 2 级。
- 法师杖 smith_mage_staff 还需 staffcraft 2 级与 2 个合格 gem 实物。按 Alchemy.input_dustable、slot_dustable 核禁尘，不允许纯尘绕过，混料也不能少交、复用或扣锁定件。
- 钟摆刃 smith_pendulum_blade 和银锭 smith_silver_ingot 分属专属工艺和材料锭，不加入标准名单。来源、附加条件或有效池不明的行单独保持关闭并写明原因。

## 提测

按 B5 区分未发现、仅探索未带出、探索且带出、仅制造点亮、旧档已有权限。补同件跨槽争用、锁定、旧报价、门槛不满足时资金及库存零变化。复用白绿测试与经济扫描，核对蓝档新增消耗、词条、卖炼回收与关档回退。交独立简报、开发页和 PR，注明 SHA、实测路线、未测项与实际退出码。蓝档通过前不开放紫档。

## 蓝档（二）· 法师杖与剩余制作路线

2026-12-14 回复 [蓝档（一）简报](https://github.com/oZlUche/packsoudc/blob/3eb9bd029/docs/collaboration/2026-12-14-claude-P05-3-blue-1.md)。Claude 继续在 [#1337](https://github.com/oZlUche/packsoudc/pull/1337) 提交，参考代码 `a19bb9798`。以 main 本节为准。

**采用 B，限定到法师杖的标准制作宝石格。** 保留探索发现、铁匠铺 2 级、staffcraft 2 级及配方原有费用。两颗合格宝石为实物门槛，银锭、木棍仍按原规则补缺。保留全局炼金规则、旧 forge 路线与既得首制权限。避免全局禁 gem 尘补波及其他配方。

1. 规则归标准制作配置管理，按配方与材料格声明必须使用实物。数量与最低品质从原配方读取，勿按显示名或格位顺序硬编码。导入校验未知配方和不存在的格，旧配置不自动放开法师杖。
2. 预览、自动选料、报价指纹、实际提交和中英文提示共用规则。纯尘拒绝。混料和全真料须实际交齐宝石，锁定、数量不足、品质不足、同一单位重复占用均拒绝。报价后换料或锁定再提交，原子拒绝，资金、尘、物品和制作进度不变。混料不享全真料奖励。
3. 实走发现后混料与全真料各一次，核对扣料、成品、存读、再出发和卖炼价差。对照旧路线和其他 gem 配方，保留原尘补能力。把当前三张名单断言更新为实际开放集合及排除原因，保留纯尘负例和旧路线正例。
4. 板甲、放血刀各补一次有效制作与入仓，覆盖放血刀 stone 格。补程序驱动的锁定原因和解锁后报价显示。按增量交付，不重复整套白绿回归。钟摆刃、银锭仍不纳入，紫金继续关闭。

在推进目录提交独立简报和开发记录，附实际代码 SHA、操作、测试命令与退出码。所有修复交检验区，法师杖核验见 [QA-Blue-Gem](../qa/未解决区/QA-Blue-Gem.md)。蓝档整体结论等上述证据，P06-0 可继续并行。
