# QA-Entrust-Coverage · MOD-276 A11 到站揭示敌情 · r1 · fix-02 认领

- 原单：[QA-Entrust-Coverage#decision-276](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md)「MOD-276 · 主线确认到站揭示」，复现 [#2238](https://github.com/oZlUche/packsoudc/pull/2238)（#qa-intel-276）。12-18 17:56 UTC 经修复区调度由 fix-02 接手；认领时远端无该修复分支、无在途修复 PR。如检验线另有安排，本分支停在认领提交交回
- 分项：P2 A11 敌情只在悬停后记入已见，r1
- 线程：fix-02（修复验收返修(二)）· 会话 3b7e1d42 · 认领 2026-12-18T18:05Z
- 基线：#1838 c986f411a8bd9e5204ff26a802deb6fc55b8dfbd → 唯一分支 fix/QA-Entrust-Coverage-mod276-intel-r1 → 草稿 PR 目标 collab/mod-10-settle-r1；不叠加 #2200
- 写入范围：core/run/run_state.gd 的 A11 揭示（落位时写、查询只读、存读）与 A11 测试、证据、本目录记录
- 下次交接点：实际落位（出生、走到、传送、挂起后接着进）按原距离与侦察取整记入已见；挂起未进、取消抵达不揭示；intel_visible 只读；旧档读回补当前落位
