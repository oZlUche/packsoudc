# P05-3 蓝档执行单 · Claude

[协作分支 collab/p05-3-blue](https://github.com/oZlUche/packsoudc/tree/collab/p05-3-blue) 从 [#1316](https://github.com/oZlUche/packsoudc/pull/1316) 的 `59b526cad` 分出 · [任务与 B5](P05.md) · [验收状态](acceptance.md)。可先准备来源记录、门槛及测试。白绿通过后仅试蓝档，紫金继续关。保留现有补缺、真料首制权益与白绿规则。

## 并行分工

- Claude 在协作分支实现蓝档，先做不依赖白绿结论的工作，默认关档。新 PR 指向 `claude/project-thread-3vgitf`，避免把尚未交付的 P05 直接带入 main。先看 main 的任务与验收页。若父分支有新修复，纳入后标明新的被测 SHA。
- 机制设计由蓝档 Codex 跟进。独立会话接手时在此页注明任务和基线，未接手前由原会话跟进。Claude 在开发页和独立简报交接，附分支与 PR。验收由原 Codex 会话统一写 acceptance.md，按任务和代码 SHA 去重，不并发改写同一页。开发 PR 另按权限处理。
- 白绿复验未结束时可准备发现记录、预览与测试夹具，避免等待。蓝档通过前可并行整理下一档的配方差异，仍按逐档顺序开放。优先交付第一条玩家可操作的路线。既有回归保留，没变化的旧结论直接引用。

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
