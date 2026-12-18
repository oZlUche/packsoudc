# QA-Entrust-Coverage · MOD-07 旧食堂面板关后仍写档（P2）· r1 · fix-04

- 原单：[QA-Entrust-Coverage #qa-1839 / #mod10-a2](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#mod10-a2)；复现 reports/testing/2026-12-17-qa-canteen-route.md、2026-12-17-mod10-a2.md
- 线程：fix-04（修复线四）· 会话随机标识 f04-7c2e · 认领 2026-12-17T18:05Z · 修复区统筹分派
- 基线：MOD-07 #1825 `486daccb7` → 唯一分支 `fix/QA-Entrust-Coverage-MOD07-Canteen-r1` → 草稿 PR 目标 `collab/mod-07-run-r1`（勿合并）
- 写入范围：食堂面板（锅 / 仓双向拖放、卖出、转存、烤制等食材转换）提交点重查 `camp.canteen_cook`；对应测试与本单证据。不动开关表、生食旧测缺口与开局取消缺口；MOD-10 #1838 的 commission.arrive 规则表不在本单。
- 状态：已交付待复测。简报 推进/2026-12-17-claude-QA-Entrust-Coverage-MOD07-Canteen-r1.md，证据 docs/reports/testing/evidence/2026-12-17-qa-mod07-canteen-gate/。
- 下一交接点：关前拿起、关后释放或直调都拒绝，原物归位，钱 / 锅 / 仓 / 磁盘不变；重开后只执行一次；只关出发用餐或局内烤制时营地备餐照常。
