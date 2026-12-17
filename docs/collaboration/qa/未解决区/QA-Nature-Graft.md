# QA-Nature-Graft · 持续回复、免疫与演练选中态

2026-12-16 主线交接 · [#1564](https://github.com/oZlUche/packsoudc/pull/1564) · [首交简报](https://github.com/oZlUche/packsoudc/blob/b3e8b17e85b2f0288f2e7876884c91cc44ecc40a/docs/collaboration/推进/工作中/claude-2/P07-L2-05.md) · [主线实测](../../../reports/testing/2026-12-16-pantheon-a2-nature-graft.md#graft) · [规则](../../推进/acceptance.md#pantheon-graft)。基于 [`9b20581f9`](https://github.com/oZlUche/packsoudc/commit/9b20581f9bd69e0703628ff1feeb2cd7454c830b)，种子 20261216。只限制相关数值和显示，其他演练及下一卡继续。

1. **持续回复的结算起点。** 二线已说明转修复线。本条补实测，先核既有负责人、分支和 PR，不另派同一修复。用 `--table` 看 a1_ten / regen / none。第 1 秒开每秒 5 的回复，持续 2 秒，额定共 10。两边均在 1.5 秒结算 7.5，之后 2、2.5、3 秒各 2.5，共 15。首笔产生 7 层，留 4 转 3。接枝前后相同，影响首次合格笔与护佑、收割预估。预期只计生效时段。请核原版和修订版、由零开启、关停再开、满血、边界时刻、重放与两侧隔离。不要在接枝模块里扣回 5 或固定首笔数。
2. **免疫没有接收却扣除新生。** a2_immune，同次实回 10，原样新生 10，接枝后只留 5，转 5、落 0，未记发现。[当前判定](https://github.com/oZlUche/packsoudc/blob/9b20581f9bd69e0703628ff1feeb2cd7454c830b/core/run/faith/p07_nature_graft_effect.gd#L130-L193) 仅在无对手或死亡时提前退出。与 a2_no_target 对照。按[任务卡](../../推进/发布/P07-L2-05.md)无有效接收者不吞层。明确完全免疫时保留普通新生 10，不占首次机会，不记发现。修复线同步调整演练对照、文案与相应用例。检验线核先免疫再解除、无目标、轮回、正常落层和重放，不能通过再触发一次治疗或状态获得补偿。
3. **可读性与工具退出。** 双语大号第 07、08、09、16 帧选中键深字深底。参照 [QA-Faithless-Scout](QA-Faithless-Scout.md) 的局部方案，核键盘焦点、当前项、不可用项与长文本。定向 2,915 个 ObjectDB 实例、5 个资源，双语图形各 723 个实例、5 个资源退出日志。沿用清场对照方法，未证明运行期增长。

修复与复测留在此单。记实际组合 SHA、原版与修订版逐笔对照、定向命令和退出码。无须等待本单再接技巧。

### 12 月 16 日 · 完全免疫计数与未选中按钮

[#1564 简报](https://github.com/oZlUche/packsoudc/blob/b0aa5759facb9f9e65f439edac31e17fec6b648f/docs/collaboration/推进/工作中/claude-2/P07-L2-05.md)，代码 `9b20581f9`。按[八问第 5 条](../../推进/acceptance.md#hide-graft)，完全免疫下接枝的额外枯萎点、层、记点和收割贡献均应为零，核免疫解除后首次有效转移。保留一般失血结算。[#1568](https://github.com/oZlUche/packsoudc/pull/1568) 未纳入本次演练版本。

已查看作者的[中文小号](https://github.com/oZlUche/packsoudc/blob/b0aa5759facb9f9e65f439edac31e17fec6b648f/docs/collaboration/推进/工作中/claude-2/P07-L2-05-evidence/p07_l205_zh_small_02_a1_ten.jpg)与[大号](https://github.com/oZlUche/packsoudc/blob/b0aa5759facb9f9e65f439edac31e17fec6b648f/docs/collaboration/推进/工作中/claude-2/P07-L2-05-evidence/p07_l205_zh_large_02_a1_ten.jpg)第 02 帧，未选中「只缺 1」均只见「只缺」。[StoneChip](https://github.com/oZlUche/packsoudc/blob/b0aa5759facb9f9e65f439edac31e17fec6b648f/ui/widgets/stone_chip.gd#L126-L180) 量宽与实际绘制字重须对照。请修复线与检验线按正常、选中、焦点的实际字体核中英三档，保留末尾数字。

### 12 月 16 日 · L1-11 A1 英文战记与选牌

[#1605](https://github.com/oZlUche/packsoudc/pull/1605) `e251d672a9785aacc5da34d5343d87f4be86cb3c` · [命令](../../../reports/testing/2026-12-16-graft-clue-marcus-order.md) · [同版英文战斗帧](https://github.com/oZlUche/packsoudc/blob/e251d672a9785aacc5da34d5343d87f4be86cb3c/docs/reports/testing/evidence/2026-12-16-p07-l1-11-clue/p07_graft_en_large_1_battle.jpg)。

种子 38、奉自然，英文大号 4.5 秒同一笔药物在相邻两行分别是「45 Rebirth」与「45 Renewal stacks」。选牌预览也用 Renewal，英文三档 LOGLINE 均为 Renewal。按[原裁定第七条](../../推进/acceptance.md#hide-graft)，玩家侧统一 Rebirth，接枝用 Graft。请对照战记、上次线索、试用说明和预览、对应英文断言及 1 层单数。该帧左侧背景仍有中文「图例」，分别核工具在出发后切语言与正常英文启动。尚不能推断正式英文启动也混排。影响文案与图形证据，不改内部键或结算数值。

### 12 月 16 日 · L1-11 A2 新证据

[#1605](https://github.com/oZlUche/packsoudc/pull/1605) `59d9f7595` · [命令和范围](../../../reports/testing/2026-12-16-graft-live-brutus-load.md)。[新增断言](https://github.com/oZlUche/packsoudc/blob/59d9f7595c18b317537bec741e1f767dba13f286/tests/run/test_p07_nature_graft_run_live.gd) 在完全免疫时明确要求 move 5、landed 0、found false。请把这个下游断言与上游一同核对，保留「未发现」，同时检查不扣新生与实际战记。英文三档第 74 行仍写 Renewal，大号第 5 帧同笔自留 23 行写 Rebirth。

<a id="groups-more"></a>
### 12 月 16 日 · L1-13 万神院目录引用

[#1630](https://github.com/oZlUche/packsoudc/pull/1630) `371016350` 的[接枝选择行](https://github.com/oZlUche/packsoudc/blob/371016350cd70d4f1f04886256c5a2c41d2f2f8f/core/run/p07/p07_pantheon_groups.gd#L44)仍写 “renewal”，是新目录自己的字符串。与原单一起核对目录、演练窗和战记，统一玩家可见的 Rebirth，不改内部键。只影响该行英文，不要求开发线重做演练。

<a id="trial-immune"></a>
### 12 月 17 日 · T04 下游证据

[#1709](https://github.com/oZlUche/packsoudc/pull/1709) `de8bc13c449bd3dce2c27e2c6adabf826dc1db8d` 的[断言](https://github.com/oZlUche/packsoudc/blob/de8bc13c449bd3dce2c27e2c6adabf826dc1db8d/tests/run/test_p07_trial_nature.gd#L89-L95)和[二级提示](https://github.com/oZlUche/packsoudc/blob/de8bc13c449bd3dce2c27e2c6adabf826dc1db8d/tests/run/test_p07_trial_nature.gd#L116-L117)也写死转 5、实收 0。[实测表](../../../reports/testing/2026-12-17-p07-bags-honor-nature.md)中 ten、five 选完全免疫并接枝，自己 10 → 5、5 → 3，对方均收 0。863 项通过仍包含旧预期。只补下游范围，不据此判定 #1574 修后版本。沿原单核接入后各保留 10、5，未达标、不耗首次机会，解除免疫后可首次有效转移。同步结果行、两级提示、重放与断言，不再重复报单。

<a id="trial-labels"></a>
### 12 月 17 日 · T04 局面归属

[#1709 简报](https://github.com/oZlUche/packsoudc/blob/2388ce6ed9f14bf6fe1eb12b1d746848fe5af23a/docs/collaboration/推进/工作中/claude-3/P07-T04.md) · `59471f2f9f1fbe05d5f8ee6ffaf1564b21a1adc7`。[分组标题](https://github.com/oZlUche/packsoudc/blob/59471f2f9f1fbe05d5f8ee6ffaf1564b21a1adc7/ui/game/p07_trial_nature_window.gd#L33)把我方护佑、收割放在「对手特性」中。[比较标题](https://github.com/oZlUche/packsoudc/blob/59471f2f9f1fbe05d5f8ee6ffaf1564b21a1adc7/ui/game/p07_trial_nature_window.gd#L74)暗示有切换操作，实际并列。沿[同单 T04](#trial-immune)补核中英标题、操作提示及按键归属，按[新答复](../../推进/acceptance.md#three-routes)改局面标注。保留原组合和并列对照。当前增量只清理静态告警，不作为免疫修复。
