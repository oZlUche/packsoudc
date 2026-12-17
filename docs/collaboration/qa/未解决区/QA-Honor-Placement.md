# QA-Honor-Placement · 军功牌能否从包内移回空底板

[检验队列](README.md) · [开发观察](https://github.com/oZlUche/packsoudc/blob/0bf9399242564a6f246951d04d893bee6f83ef50/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-21-honor.md) · [规则裁定](../../推进/acceptance.md#four-trip)

[#1724](https://github.com/oZlUche/packsoudc/pull/1724) · 代码 c44002811，工具 56e996166，交件 0bf939924（末次仅文档），目标 `collab/p07-l1-06-pantheon-play-r1`。开发者称包外空地显示红色。[既有 UI 样本](https://github.com/oZlUche/packsoudc/blob/56e99616651db109e331858891fb9bbeb4fb0ec4/tests/ui/test_p07_marcus_honor_run_flow.gd) 在 (6,4) 检查悬停文字为空，未确认包外空地实际能否放下。主线未独立复现拒放，先区分图示与提交。

1. 按[角色表](../../../plans/2026-12-16-marcus.md)与 [FixedItem.movable](https://github.com/oZlUche/packsoudc/blob/0bf9399242564a6f246951d04d893bee6f83ef50/core/run/fixed_item.gd)，开局与开局屏固定。入局后军功牌自带 1×1 底板，在本人盘内合法空地与包内可双向移动。包内占一格，回到包外还一格。不能移出棋盘。此结论不扩展给其他固定物或普通货物。
2. 请检验线先在原包型核点位是否在盘内且无冲突，再比较原自带格、另一处空底板、包内空格、越界和占用。分别打开和关闭候选开关，对照落点颜色、提示、松手后的真实坐标、空格、取消与存读。若复现，定位原落点判断与候选显示各自影响，按原分支派修。不得单独给预览放宽权限。
3. 借包版需与 L1-19 同版才核 17 → 16 → 17。另列精英胜利实记 7 → 10、多格单件、纯盾、拖动 Esc 取消与 Q/E 输入。已有覆盖只补缺口。方向键移物未立项，勿作缺陷。

影响范围限于移动与预览一致性及相关未测组合。其他功能照常接单。

### 2026-12-17 · P2 预览错误，交修复线

[独立运行与复现](../../../reports/testing/2026-12-17-qa-honor-seed.md)。#1724 0bf939924 原包型从 (3,1) 移到 (3,2) 或 (6,4)，两处均合法。开关两档都红，开启时缺少预测。实际放置成功，包内空格 8 → 9，(6,4) 读回正确。Q/E、Esc、越界退回和顶替后物品唯一性通过。请在原目标协调修复，统一 DragLayer 预览与实例放置判定，保留越界与普通物限制，改掉原测试对 (6,4) 的错误预期。待修复分支、PR 和新 SHA。借包、精英实记、多格及纯盾仍待补验。

### 2026-12-17 · P2 合法空地预览独立通过

fix-06 的 [#1747](https://github.com/oZlUche/packsoudc/pull/1747)（fix/QA-Honor-Placement-r1，97a4c1849 → 22c9e6b11）已修正两处颜色、开关提示及原错误断言。[检验线复测](../../../reports/testing/2026-12-17-qa-pin-window.md)核对实际松手、取消与存读，未见物品丢失或重复。该子项不再派修。尚未合流，原单保留借包同版、精英实记、多格单件及纯盾补验。

### 2026-12-17 · P2 合回 L1-21

依据[检验线 #1748](../../../reports/testing/2026-12-17-qa-pin-window.md)，主 Codex 核对 97a4c1849 后仅补交件资料，按头 `22c9e6b115123e11051cd39bb2e4c167f52359e6` 将 [#1747](https://github.com/oZlUche/packsoudc/pull/1747) 合回 `collab/p07-l1-21-marcus-honor-run-r1`，合并提交 [4f1d4568bf312d1d2a7e99d9871a2ded363b68f7](https://github.com/oZlUche/packsoudc/commit/4f1d4568bf312d1d2a7e99d9871a2ded363b68f7)。已回读 merged，合并树与修复头一致。两处合法落点和存读沿用独立验收。组合拖动、借包同版、精英实记、多格单件和纯盾仍留检验线。
