# QA-Entrust-Coverage · MOD-244 回放生命上限单降滞后 · r1 · fix-06

- 任务：[QA-Entrust-Coverage](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md) P2 MOD-244（线索 #2156，[检验报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-18-qa-replay-244-armor-240.md)）：生命上限单独降低、当前值不变时，回放面板要等下次掉血才更新上限；暂停、回跳、读回也是旧值。
- 承载分支：#1838 `collab/mod-10-settle-r1`，头 `c986f411a8bd9e5204ff26a802deb6fc55b8dfbd`（检验线在此复现）。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-18T19:05Z
- 基线：`c986f411a` → 唯一分支 `fix/QA-Entrust-Coverage-MOD244-Replay-MaxHP-r1` → PR 目标 `collab/mod-10-settle-r1`
- 写入范围：`ResourcePool.set_max` 上限单变的通知、`CombatantRuntime` 转成仅回放用的事件、`BattleView` 面板刷新、新测试与本单证据。不发额外的 resource_changed，不触发 OnResourceBelow 等资源规则，不改伤害、胜负。
- 状态：已交付，代码 `efd9fbf3c`，[简报](../../../推进/2026-12-18-claude-QA-Entrust-Coverage-MOD244-Replay-MaxHP.md)，待检验线复测；勿合并。
- 下一交接点：上限单降的同一时刻面板分母更新；播放、暂停、跳转、回跳、BattleResult 存读一致；阈值反击次数、受击、实伤与胜负与修前一致。
