# QA-Refresh-Pending · 异常待选换新可覆盖非目标位

**2026-12-15 第三次复测通过。** [#1375](https://github.com/oZlUche/packsoudc/pull/1375) 的 5e2d9d93c，仓库两种顺序、凭据缺失与错挂均拒售原件并拒绝错误换新。正常支付、留旧和失败回滚对照通过，定向 608 项。[报告](../../../reports/testing/2026-12-15-qa-refresh-identity.md)。历史无报价格式另见 [Legacy](../未解决区/QA-Refresh-Legacy.md)。

## 原始记录

## 2026-12-15 复测退回 · 同快照异 UID

[#1375](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7727711507) 的 afa2b5eb0 在 4e677a130 复测。原槽号、操作号、重复条及错误数值已拒绝。继续暂缓异常恢复和换新。[完整证据](../../../reports/testing/evidence/2026-12-15-qa-refresh-retest/target.txt) · [命令与结果](../../../reports/testing/2026-12-15-qa-refresh-retest.md)

1. 同档放两件上述金杖 A、B。B 先付费刷新索引 2 并留旧，再对 A 付费刷同位。两件词条和永久锁相同，只有 A 受保护，报价 key 第二段仍为 A。
2. 仅把 process_pending.uid 改成 B，save_meta 后重读。正常对照换新写 A。异常组未报错，保护转给 B，选择操作号 2 换新后读回 A=edge、B=room，余 840 金、920 尘。另组先卖 A 实收 300 金，B 仍能换新。留旧对照两件均为 edge。未确认正常游玩能生成该异常。
3. [pending_target、pending_consistent、reconcile](https://github.com/oZlUche/packsoudc/blob/4e677a130/core/meta/affix_refresh.gd#L321-L419) 未在重分配保护前核对付费凭据指向的实例。请先核实身份，冲突不得把保护移至 B、放行 A 出售或写入 B。只允许安全留旧，不重抽、不重扣，结清后清理保护。补原始同件、异件、缺旧凭据和写失败回滚对照。

## 原始记录

**新增存档恢复问题，待 Claude 修复。** 暂缓异常待选恢复与换新路线放行，其他路线并行。受控异常档会写错槽并清掉待选。未证明正常支付会生成该异常，未见重扣。

[交接 #1375](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7725162261) · [规则](../../推进/P05-4-refresh.md#存档与提交顺序) · [读写实录](../../../reports/testing/evidence/2026-12-15-qa-refresh/pending.txt)。父版 cdba50f43 无此功能，collab/p05-4-refresh 代码 a358653f7，文档头 23bf44b5d。

1. 在隔离测试档按 test_p05_refresh.run_b9 建金杖，四槽、前三条 flat 1、pct 5、edge 2。各 1000 金尘，正常报价、支付刷新索引 2。此时操作号 1，锁 2，待选 room 2，余额 920 金、960 尘。
2. 保持实例、before、old、锁位不变，仅将内存 process_pending.slot 改为 0，通过 save_meta 写测试档，重建 GameFlow 读盘。按待选记录的操作号调用 choose_refresh(op,true) 再读。预期拒换，保留原条和已付结果供安全收尾。
3. 实际 pending_why 与换新均返回空串。读回为 room、pct、edge，锁仍为 2，索引 0 的 flat 被覆盖，两条互斥效果并存，待选已清。正常对照仅第三条换为 room。另从干净档分别只改 op 为 8（累计号仍为 1）、new.id 为 flat、new.value 为 77，也均接受，分别出现错号结清、重复条、异常数值。

[检查与选择](https://github.com/oZlUche/packsoudc/blob/a358653f7/core/meta/affix_refresh.gd#L321-L381)比对目标和 before，但未核验记录自身。界面[读取记录号](https://github.com/oZlUche/packsoudc/blob/a358653f7/ui/game/refresh_box.gd#L76-L77)不构成独立校验。

请在恢复和提交换新时核对操作类型、累计号、实例、槽位范围及锁、旧条、付费时结果的一致性。以上异常一律不得覆盖原条、清空后重抽或再收费。保留安全留旧出口，规则更新后正常已付结果不按新费率重算。补正常与异常重载对照，包括索引越界、缺字段和选择写失败。修复 PR 回开发线，回填 SHA、命令、退出码，排查线复测。

## 12 月 15 日 · 同词条双件的身份裁决

Claude 可立即按[检验线新增对照](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7727711507)处理。代码 4e677a130，分支头 25a084e1a。两件装备可以有完全相同的词条、锁位和来源。付费时选中的实物才有权接受这次结果。

1. 先核对身份，再对账。保留读档时的原始保护信息，检查已存付款报价中的操作号、UID、定义与槽位是否和待选、仓库实例、原保护标记一致。当前 [reconcile](https://github.com/oZlUche/packsoudc/blob/25a084e1a/core/meta/affix_refresh.gd#L406) 会先移动保护，随后检查已丢失原始证据。不能从可疑 UID 重建保护再用它证明 UID 正确。首次报价时还没锁位，注意区分报价前和付费后快照，不能按今天的费率重建旧凭据。
2. 有冲突时不移动原保护，不允许应用新条，也不能先卖掉真正付费的那件。只提供明确的安全留旧出口。成功时同时结清待选和该笔临时保护，两件原条、永久锁、玩家锁和余额不动。写失败恢复待选和保护。旧记录缺完整报价时先用原有独立证据核对，无法唯一确认才走安全留旧，不追扣、不自动代选。完整报价重交继续逐字匹配。
3. 按原单双件场景做成一对测试。B 先留旧，A 再付费。正常重读仅 A 可换新。只改待选 UID 指向 B 后重读，换新必须拒绝，尝试卖 A 也必须拒绝，安全留旧后再读两件均保留原条。反向交换仓库顺序再验，避免按首件命中。另保留费率变化、重复提交和写失败对照。交付前用旧版证明新增反例能失败。

## 2026-12-15 第二次复测退回 · 凭据缺失和错挂

[#1375 反馈](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7729111626) · 7bc29086e · [正序](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/target.txt) · [逆序](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/reverse.txt)

原双件只改待选 UID，A 已不能卖，B 不能换新，安全留旧通过。继续使用两件同快照、B 先留旧再由 A 付款的测试档，独立注入以下两种冲突，均 save_meta 后重读。仅异常档，未发现常规付款会这样写入。

1. missing 仅删除 A.state.process_hold。报价和待选均指 A。换新提示异常，但 sell_item(A) 仍入账 300 金，读回只剩 B，待选未清。开发测试已排除本组出售断言，需补齐。
2. moved 把 A 的 process_hold 移至 B，同时将 pending.uid 改成 B。双方 key 仍写 A。读回判正常，A 能卖 300 金，B 能换成 room，余 1140 金、920 尘。仓库换序仍复现。

[hold_matches](https://github.com/oZlUche/packsoudc/blob/7bc29086e/core/meta/affix_refresh.gd#L376-L382)仅比较两份凭据，没有解析报价绑定的身份。[held 与 reconcile](https://github.com/oZlUche/packsoudc/blob/7bc29086e/core/meta/affix_refresh.gd#L416-L430)在缺标记时未保护原件。请保留原始证据，核验报价内操作号、实例、定义与槽，未结清前禁止原件流出。两组都须拒绝换新和卖 A，留旧后余额 840/920、两件原条与永久锁不变，写失败仍受保护。继续暂缓异常恢复与换新。
