# QA-Hunt-Split · 狩猎拆解战记与分标边界

2026-12-16 主线交检验线，待修订与补验。影响战记表达与边界证据，实战开发继续。[设计裁决](../../推进/acceptance.md#hunt-split) · [定向结果](../../../reports/testing/2026-12-16-hunt-split-interface.md)。

## 已核实的显示问题

[#1531](https://github.com/oZlUche/packsoudc/pull/1531) `19a278d8db88b9abaa691199c69d957d00062605`。运行 `bash tools/test.sh --focus /test_p07_hunt_run`。[套件](https://github.com/oZlUche/packsoudc/blob/19a278d8db88b9abaa691199c69d957d00062605/tests/run/test_p07_hunt_run.gd) 的护甲、恢复、攻击节奏对手在第一档时护甲已空，断言明确要求「拆解第一档：护甲 −0。对手还有恢复、攻击节奏可拆」，本轮通过。数值为零符合实际，负零易误读为有削弱。

请修复线把这类战记改成「护甲已空，本档未削减」等直白中英文，同步原文案断言。保留零值事实、其余可选目标与第一档线索。对照还有少量甲、足额甲、空甲，检查不把已吸收的伤害计入拆解。

## 同路径待核，未判为已发生的游戏缺陷

- [到档代码](https://github.com/oZlUche/packsoudc/blob/19a278d8db88b9abaa691199c69d957d00062605/core/battle/faith/hunt_dismantle.gd) 的恢复与攻速当前按请求量记。排查线核对封顶、部分有效和无变化时的实际前后值、单位及战记。待实战交件再核副标零变化不补主标、不记发现，确实削弱才记一次。无需另开重复条目。
- [#1532 的 plan](https://github.com/oZlUche/packsoudc/blob/6ae733e47f742c25cc729d34b32aa778a40aa7d2/core/run/faith/p07_hunt_split.gd#L130-L146) 在主标空且副标非空时，返回的主标可为推荐，分标却按空入参拒绝。核对空值防误触、显式传入推荐 ID、手选不同主标和换敌旧确认，避免已确认却静默走原路。未见已开放的实战提交。
- 本轮 #1531 UI 与图形工具退出有资源清理日志，详见报告。请与同基线已有清理日志比对，只追踪新增影响。

由检验线记录修订 SHA 与复核结论。发现共因时沿用既有条目。

## 2026-12-16 · #1531 第二段新证据与 #1536 规则答复

基线 [`4075f86cc33560e815e595c681c5a5890ee997de`](https://github.com/oZlUche/packsoudc/commit/4075f86cc33560e815e595c681c5a5890ee997de)。[定向报告](../../../reports/testing/2026-12-16-hunt-combat-and-practice.md)。原空甲问题已有 [#1536](https://github.com/oZlUche/packsoudc/pull/1536) `28b94f6f4`，归检验线复核，不另开单。

- 空甲不改计点，英文用 “Armor depleted. No armor removed this stage.”。请核对非空小数和旧载荷，不以显示取整为 0 断言已空。无可靠空甲标记时可写「本档未削减护甲」／“No armor removed this stage.”，有真实小额削减时按精度表示。检查第一档和分标回顾两处。
- [神坛说明](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/core/text/ui_text.gd#L1474-L1477) 按档位标称比例显示，基础说明仍写「一半第一档」。[实战换算](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/core/battle/faith/hunt_dismantle.gd#L200-L205) 按层取整，实测首档及分标副攻速均为 3 层即 9%。请统一中英文说明，标清按层取整及实际效果，复核原第二档总量和层差，勿修改战斗参数。恢复与减速触顶时将变化前后值和发现事实一起核对。
- [当前提交](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/core/run/p07/p07_hunt_run.gd#L212-L231) 在副标不在选项时会回填首项，提交复用预览逻辑。请核实空值、伪造或过期副标能否静默改选。确认应绑定所见主副标和本场，变化时拒绝并刷新，不自动确认替代项。二线 `5e1957b67` 已调整空主标的推荐解析，注意区别空副标。
- [处刑者战记图](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/docs/reports/testing/evidence/2026-12-16-p07-l1-03/p07_hunt_zh_large_7_split_log.jpg) 对应步骤 7。主线中文大字复跑时，在战斗上方看到含「双方自动补差价」的交易提示，左侧伤害统计盖到一部分战记。请区分工具残留与玩家可见界面，验证离开交易后战斗不留提示、战记可读。未确认发生于普通游玩。

## 2026-12-16 · 分标与专拆的事件边界

[规则决定](../../推进/acceptance.md#hunt-events)。以下为交接源码差异，尚无实战多发掉落的证据。与 #1536 的空甲显示修订分开核对，沿用本单。

- [实战 `4075f86cc`](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/core/run/p07/p07_hunt_run_split.gd#L44-L70) 改拆只发 `hunt_split`。回退走原第二档并附解释。[掉落判断](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/core/run/faith/perks/hunt_dismantle_perk.gd#L51-L55) 当前只判断计数和是否为正。[演练 `5e1957b67`](https://github.com/oZlUche/packsoudc/blob/5e1957b670730b794365c282b87ef1e2bd15bba5/core/run/faith/p07_hunt_split_effect.gd#L68-L109) 每档都有同名明细，改拆还发 `hunt_stage2`。直接共用会把副目标第一档说成第二档，也可能将演练第一档误计为已到第二档。
- 请检验线与修复线统一演练事件。用独立演练明细或隔离读取，保留原对照表的目标、前后值与原因。改拆不再报副目标到第二档，回退解释不另算一次。核对同场重复收件、回放、非本方、仅第一档、开战前无效、中途失效、空甲和真实削弱的差异。
- 对比胜利后的专拆、分标与回退，按原条件核一次类别权重，件数不增，未到档与战败不因本机制增加权重。演练不写真实掉落、发现或进度。实战零削弱不记发现，真实副标削弱即使战败也保留。修订与复核 SHA 由检验线补入。

### 12 月 16 日 · 第三段偏好与改标的新增覆盖

[#1531](https://github.com/oZlUche/packsoudc/pull/1531) [`c4c228ab0`](https://github.com/oZlUche/packsoudc/commit/c4c228ab046c0f589f59fb4247b4832f7a0902e5)。本段[核心用例](https://github.com/oZlUche/packsoudc/blob/c4c228ab046c0f589f59fb4247b4832f7a0902e5/tests/run/test_p07_hunt_run_main.gd)预置发现标志后调用提交，[界面用例](https://github.com/oZlUche/packsoudc/blob/c4c228ab046c0f589f59fb4247b4832f7a0902e5/tests/ui/test_p07_hunt_run_main_ui.gd)预置已发现再验证偏好落盘。现有测试未证明战败结算一路到下趟选用，也没有实际使写盘失败。仅登记覆盖差集。

检验线拿最终组合版核同档实际分标有效后战败留存、重收一次、换档与改信隔离、写失败回退后重试，下一趟只提议，不自动接受或沿用选件。主恢复副空甲无实扣不记发现。确认恢复仍沿用 [QA-Hunt-Pending-Key](QA-Hunt-Pending-Key.md)。先核后续开发证据，已覆盖部分不重做。

本次定向退出有 1214 个 ObjectDB 实例、784 个资源及分配器与 RID 日志。按原清场检查方式随本单核对，尚无运行期持续增长结论。见[实测](../../../reports/testing/2026-12-16-hunt-main-brute-delay.md)。

### 12 月 16 日 · L1-06 合流后的覆盖差集

[#1551](https://github.com/oZlUche/packsoudc/pull/1551) [`bfc7766d3`](https://github.com/oZlUche/packsoudc/commit/bfc7766d305cf56225942414d4597ff5a90b0cb7) · [主线实测](../../../reports/testing/2026-12-16-pantheon-a2-nature-graft.md#hunt)。已验拜访、关开关续接、读回、结算、再出征。入口测试走一步强制撤离，截图预置发现。此前种子 5 的分标实战预置试用。两段还不能合算成同档自然完成。

排查线核对后续简报后只补差集。由合法拜访出征，真实战斗获得线索，在普通选牌分别跳过与接受，主副标兑现后结算、读回、再出发。补旧确认在实际确认前关开关、显式关神、胜败与重复结算对照。核对偏好只建议，跳过保留原三张。沿用本单的败局与写失败范围，未答确认由 [QA-Hunt-Pending-Key](QA-Hunt-Pending-Key.md) 跟进。未证明这段有功能故障，不挡 L1-07。

### 12 月 16 日 · L1-06 出发拦截原因

[#1551 简报](https://github.com/oZlUche/packsoudc/blob/e73da6b9357a22201af27c51505c68ef7c54e5d8/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-06-pantheon-play-a2.md) · 代码 `bfc7766d3`。静查 [begin](https://github.com/oZlUche/packsoudc/blob/e73da6b9357a22201af27c51505c68ef7c54e5d8/core/run/game_flow.gd#L1713-L1715) 会在正式出征遇拜访不可兑现时告警并返回空。[出发按钮](https://github.com/oZlUche/packsoudc/blob/e73da6b9357a22201af27c51505c68ef7c54e5d8/ui/game/setup_screen.gd#L2454-L2487) 先记携带和交餐，再把空结果报为 setup.no_map。已有测试经 begin_direct，未实际点此按钮，未证明已损失餐食。

按[裁定](../../推进/acceptance.md#hide-graft)在信仰条说明。页面显示及实际出发时均核当前档，含简报确认后到交餐前。保留 begin 兜底、返回和恢复重试。核缺定义、显式禁用时无错误地图提示，不改携带、餐食或拜访次数。仅关候选且本档先前合法确认须可出发。正常无地图错误、教程不变。

**12 月 16 日 · 合流待验**　[#1547 预约恢复](../已复测/QA-Hunt-Pending-Key.md)单支通过。合入 #1536、#1544 后复核旧标识失效可重选、同场读回锁定和战记实际入档。
