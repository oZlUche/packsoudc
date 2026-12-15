# QA-Loss-Conflict · r2 混合冲突待核实

2026-12-15，主线交检验 Codex 与修复线程。[#1454](https://github.com/oZlUche/packsoudc/pull/1454) `d0d26b5ef`，本次仅静态确认分支顺序，未在自然局复现。旧版复测结论保留。

[分配](https://github.com/oZlUche/packsoudc/blob/d0d26b5ef/core/run/p06/map_parcels.gd#L80-L103)时同一 UID 首条可入 entries，后条入 held，routes 又按 UID 改写。[提交](https://github.com/oZlUche/packsoudc/blob/d0d26b5ef/core/run/p06/map_parcels.gd#L124-L143)先看 entries 非空就替换，只有空表才进入暂缓分支。正常损失混入未知去向也有这个风险。[现有用例](https://github.com/oZlUche/packsoudc/blob/d0d26b5ef/tests/run/test_p06_map_parcels.gd#L251-L254) 检查计划，没覆盖该混合提交。影响旧包、原件占用及明细一致性。

请在 A、B 均有旧包时，给 A 一件合法损失，分别混入重复 UID、独有冲突和未知去向，走提交、重启与同事件重试。对照纯空、纯不明及合法非空。混合未核清前保留证据和原包，不能清除、覆盖或出现两处可领取的同一原件。B 不变，明细与实际去向一致。核清后至多提交一次。仅此路线待核，不挡正常接入。

## r1 已复测

[历史记录与结论](../已复测/QA-Loss-Conflict.md) · [复测报告](../../../reports/testing/2026-12-15-qa-recovery-fix.md)
