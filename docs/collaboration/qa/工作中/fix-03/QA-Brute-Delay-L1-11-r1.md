# QA-Brute-Delay · L1-11 接枝选牌回调 · r1 · fix-03

- 任务：[QA-Brute-Delay](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Brute-Delay.md)「同一选牌回调的 L1-11 样本」与「L1-11 A2 新证据」。同一缺陷，L1-11 不含 L1-10 的修复（两者都从 L1-06 分出），在本分支补同一改法。
- 线程：fix-03（修复线三）· 会话 fb0e2c2a · 认领 2026-12-16T15:32Z
- 基线：L1-11 `9d66f44ea` → 唯一分支 `fix/QA-Brute-Delay-L1-11-r1` → PR 目标 `collab/p07-l1-11-nature-graft-run-r1`
- 写入范围：`ui/game/map_screen.gd` 选牌附加块的收起连接（试摆、分标、借明、接枝四处）、对应测试与本单证据。不动接枝规则、结算和玩家文字。
- 状态：已交付待复验。代码 `ac5aaad3d`，简报 推进/2026-12-16-claude-QA-Brute-Delay-L1-11.md，证据 docs/reports/testing/evidence/2026-12-16-qa-brute-delay-l1-11/。
- 下一交接点：重开、接受后选牌都不再报 Lambda capture；旧窗口不响应、每次只结算一张。
