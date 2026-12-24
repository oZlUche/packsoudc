# 02 · 现有系统改造清单

[01 总体设计](./2026-12-13-game-design-roadmap.md) · [02 改造清单](./2026-12-13-system-changes.md) · [03 依赖与规则](./2026-12-13-dependencies.md) · [04 开发路线](./2026-12-13-delivery-plan.md) · [05 回归与风险](./2026-12-13-regression-plan.md)

基线为 main 的 3505d2a66。下表来自源码、作者数据和测试入口的静态核对。左列是现有落点，右列是计划工作，P 编号对应路线与同号回归组。新增能力先找唯一负责规则的模块，UI、管家、预览与测试都调用同一规则。每个改动先找反例，再决定是否保留旧路径。

## 从存档到地图

| 已有入口与能力 | 保留、改造及边界 | 阶段 |
|---|---|---|
| [作者数据](../../data/authoring/) 与 [批量生成](../../tools/import_content.gd) | 作者 JSON 维护定义和引用，生成对应资源。增加字段需同步校验、旧默认、编辑器和中英文帮助。实例词条、计数、价格历史不写入共享定义。 | P00 起 |
| [GameFlow](../../core/run/game_flow.gd)、[RunResult](../../core/run/run_result.gd)、[MetaState](../../core/meta/meta_state.gd) | 保留出发确认、局内档与局外档协调、run_id 结算防重。先为首杀加独立记录，后续引入分区记录。换图禁止调用完整结算。 | P01、P12 |
| [存档协调](../../core/save/save_reconcile.gd)、[局外迁移](../../core/meta/meta_migrations.gd)、[局内迁移](../../core/run/run_migrations.gd) | 样本覆盖旧档、已出发、已托付、待结算、未收完战利品。各阶段就地扩展已有版本迁移。保留迁移前副本，不新增第二套存档根目录。 | P00，全程 |
| [魔法废墟](../../data/authoring/chapters/free_mode.json)、[机关沙漏](../../data/authoring/chapters/clockwork_hourglass.json)、[章节定义](../../core/run/chapter_def.gd) | 两图目前均要求 prologue2_done，另有 slice_ruins。新增正式主图后继关系和独立通过记录。旧 next_chapter 的教程顺序不承载主线开图。序章、切片和跳过路径分测。 | P01、P13 |
| [节点事件](../../core/run/node_events.gd)、[本局状态](../../core/run/run_state.gd)、[开局界面](../../ui/game/setup_screen.gd) | 复用 boss_defeated → boss_cleared。当前 boss_kills 是全局累计，chapter_extractions 是按章撤离，两者都不能还原哪张图打过核心。加按章首通与一次性提示。原核心券仍按击败事件进券夹。 | P01 |
| [地图行走](../../core/run/map_travel.gd)、[时钟](../../core/run/action_clock.gd)、[行动预览](../../core/run/action_preview.gd)、[倒计时](../../core/run/modules/countdown_module.gd) | 拆清耗时、距离、首次到访和有效行为。核对费用预览与实扣。沿用按章节／规模的带入预算，0 表示不限，免费与收费预设各走原有估价。 | P02、P09 |
| [负重](../../core/run/encumbrance_rules.gd)、[侵蚀](../../core/run/erosion/)、[猎手](../../core/run/mechanics/hunter_mechanic.gd) | 保留体力与倒计时分工。压缩负重惩罚，撤掉随机永久损毁。把猎手争夺、侵蚀与时限作为地图配置。影响道具耐久的其他规则不连带删除。 | P09 |
| [敌人池](../../data/enemy_pools/)、[地图生成](../../core/map/generators/)、[掉落](../../core/loot/drop_resolver.gd) | 同图选择多个候选核心之一，线索、专属掉落、危险区、隐藏路径与商路使用相同地图结果。旧图保留独有资源。搜索逐件揭示可加速，不能改变随机结果。 | P09、P11、P13 |

## 从一件物品到整个构筑

| 已有入口与能力 | 保留、改造及边界 | 阶段 |
|---|---|---|
| [物品定义](../../core/inventory/item_def.gd)、[实例](../../core/inventory/item_instance.gd)、[独有判定](../../core/run/unique_items.gd) | 沿用实例身份与状态。补来源、所有权、加工位和暂态边界。独有扫描纳入每图未开包、本局已开容器、待领取与借用冲突。雕像与蓝图不作为实物。 | P02、P06、P14 |
| [棋盘](../../core/inventory/grid_inventory.gd)、[拖动](../../ui/inventory/drag_layer.gd)、[提示](../../ui/inventory/item_tooltip.gd) | 复用占格、包归属、旋转、跨包失加成和整包移动。新增无副作用试摆、撤销、差值、蓝图缺位。撤销到交易或战斗等已提交行为前即止。 | P03、P08 |
| [编译](../../core/battle/compiler.gd)、[耐力估算](../../core/battle/stamina_estimate.gd)、[低生命测试](../../core/run/calibration/execution_phase.gd) | 两个合法布局使用相同编译条件。耐力平均估算未覆盖全部触发，不能充当真实战力。取消装备评分和相关权重表，保留调试木桩、回放、远征结算分。 | P03、P04 |
| [战斗模拟](../../core/battle/battle_sim.gd)、[规则运行](../../core/battle/rule_runtime.gd)、[连击](../../core/battle/faith/skill_momentum.gd) | 补来源、调用约束、资源消费和异常诊断。保留既有额外行动特例。战后引用回放事实，不另算一场战斗。 | P04、P08 |
| [套装跟踪](../../core/sets/set_tracker.gd)、[生长](../../core/run/modules/growth_module.gd)、[角色定义](../../core/run/character_def.gd) | 复用棋盘变化通知，区分全盘套装与包内线路。初始包当前是首次见面礼，随身物每局重发。新增可移动专属包独立标来源，勿重复发放。 | P04、P08 |
| [铸炉](../../core/forge/forge.gd)、[合成解析](../../core/run/fusion_resolve.gd)、[赐福派生](../../core/run/faith/blessings.gd) | 保留铸牌时机、效果、数值和覆盖语义。当前赐福会派生定义并改价、稀有度及部分食材。迁移成临时层时同步检查合成、食堂、图鉴、售值、魔晶石与改信。固有信仰道具独立保留。 | P04、P07 |
| [等级数据](../../data/authoring/base_rules/level.json)、[选牌](../../core/run/modules/level_module.gd)、[万神院](../../core/meta/pantheon.gd)、[界面](../../ui/game/pantheon_panel.gd) | 万神院现给重选，科技给单局禁用。新增出征前候选配置，复用 eligible、抽取、改信、互斥与保底。保留无信者通用回退，另做独立分支。 | P07 |

**牌量核对**　基线 level.json 按 god 和 qual 分组，普通／质变原始条目为蛮力 24/10、大地 31/10、自然 25/11、技巧 25/11、太阳 26/14，另有 17 个未标神的条目。文件中未见 hunt 组，[狩猎](../../data/help_pages/god_hunt.tres)仍有拆解玩法。原始条目含隐藏、升级和互斥项，不能按文件数量直接强制每神凑够 20 张。先导出实际可抽池和前置关系。

## 从基地服务到长期扩展

| 已有入口与能力 | 保留、改造及边界 | 阶段 |
|---|---|---|
| [铁匠铺](../../core/meta/smithy.gd)、[炼金](../../core/meta/alchemy.gd)、[科技](../../core/meta/tech_service.gd) | 现有补料要求真材料首制，回收有封顶。新增低阶常规非消耗品通用制作分支，特殊配方保留限制。品质战斗倍率退役后再放开单位置刷新、附加、转移。取消独立重建，尘制作沿用原有限制。 | P05、P06 |
| [托付](../../core/run/modules/safe_module.gd)、[仓库](../../core/meta/warehouse.gd)、[结算界面](../../ui/game/result_screen.gd) | 复用现有托付区容量及不可逆交出规则。扩展多种保护去向、追踪与恢复，区分发现和认证。仓满保留待领，不静默丢弃。 | P06 |
| [基地市场](../../core/meta/market.gd)、[苗圃](../../core/meta/nursery.gd)、[食堂](../../core/meta/canteen.gd) | 保留 can_buy / buy、固定摊购买、harvest 和菜单。随机摊与临时事件只在有效报价出现后处理。管家复用手动服务，不复制价格、产出或抽词条逻辑。 | P10 |
| [委托](../../core/meta/commissions/commissions.gd)、[对话](../../core/meta/npcs/npc_chatter.gd)、[仓库面板](../../ui/game/warehouse_panel.gd) | 关系按事件推进，复用专属对话、阵营阶段和待办。加管家招募、外观背景、预设、规则、心愿单、任务预算与合并摘要。剧情选择留给玩家。 | P10、P13 |
| [局内商店](../../core/run/shop_session.gd)、[地图事件](../../core/run/node_events.gd) | 同店回购已有成交价，讨价只改买价。区域需求、成本和订单扩展局内账本。防止用基地市场规则覆盖局内交易。增加行商非战斗选择。 | P11 |
| [进阶](../../core/run/difficulty_def.gd)、[成就](../../core/meta/achievements.gd)、[局外存档](../../core/meta/meta_save.gd) | 保留单图进阶。补整次远征边界、角色替代目标、共同终局、历史快照与助战标记。联网交换展示数据是后续独立决策，先离线。 | P12～P15 |

## 旧入口处理原则

首次改某系统时在 PR 标出读写入口、继承字段、调用者、旧档样本与退役条件。过渡期只允许一个规则产生实际结果。新旧计算可在测试中并排对比，禁止同时发物、扣费或累加。旧字段读取保留至迁移样本通过，已发布存档不能靠删档解决。每阶段同步快捷键、文本、百科、编辑器、测试夹具和对应文档，确认中英文及大字号界面没有旧说明。
