# QA-Nature-Graft · 持续回复、免疫与演练选中态

2026-12-16 主线交接 · [#1564](https://github.com/oZlUche/packsoudc/pull/1564) · [首交简报](https://github.com/oZlUche/packsoudc/blob/b3e8b17e85b2f0288f2e7876884c91cc44ecc40a/docs/collaboration/推进/工作中/claude-2/P07-L2-05.md) · [主线实测](../../../reports/testing/2026-12-16-pantheon-a2-nature-graft.md#graft) · [规则](../../推进/acceptance.md#pantheon-graft)。基于 [`9b20581f9`](https://github.com/oZlUche/packsoudc/commit/9b20581f9bd69e0703628ff1feeb2cd7454c830b)，种子 20261216。只限制相关数值和显示，其他演练及下一卡继续。

1. **持续回复的结算起点。** 二线已说明转修复线。本条补实测，先核既有负责人、分支和 PR，不另派同一修复。用 `--table` 看 a1_ten / regen / none。第 1 秒开每秒 5 的回复，持续 2 秒，额定共 10。两边均在 1.5 秒结算 7.5，之后 2、2.5、3 秒各 2.5，共 15。首笔产生 7 层，留 4 转 3。接枝前后相同，影响首次合格笔与护佑、收割预估。预期只计生效时段。请核原版和修订版、由零开启、关停再开、满血、边界时刻、重放与两侧隔离。不要在接枝模块里扣回 5 或固定首笔数。
2. **免疫没有接收却扣除新生。** a2_immune，同次实回 10，原样新生 10，接枝后只留 5，转 5、落 0，未记发现。[当前判定](https://github.com/oZlUche/packsoudc/blob/9b20581f9bd69e0703628ff1feeb2cd7454c830b/core/run/faith/p07_nature_graft_effect.gd#L130-L193) 仅在无对手或死亡时提前退出。与 a2_no_target 对照。按[任务卡](../../推进/发布/P07-L2-05.md)无有效接收者不吞层。明确完全免疫时保留普通新生 10，不占首次机会，不记发现。修复线同步调整演练对照、文案与相应用例。检验线核先免疫再解除、无目标、轮回、正常落层和重放，不能通过再触发一次治疗或状态获得补偿。
3. **可读性与工具退出。** 双语大号第 07、08、09、16 帧选中键深字深底。参照 [QA-Faithless-Scout](QA-Faithless-Scout.md) 的局部方案，核键盘焦点、当前项、不可用项与长文本。定向 2,915 个 ObjectDB 实例、5 个资源，双语图形各 723 个实例、5 个资源退出日志。沿用清场对照方法，未证明运行期增长。

修复与复测留在此单。记实际组合 SHA、原版与修订版逐笔对照、定向命令和退出码。无须等待本单再接技巧。
