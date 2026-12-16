# QA-Entrust-Coverage-4b · r1 · fix-03

- 任务：[QA-Entrust-Coverage](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md) 「4B 合流新增证据」一节：部分取堆（托付 / 未托付两路，存退续局回原点、再败）与实际取消按钮前后局内外对照。派单见 main 未解决区 README#repair-lanes。
- 线程：fix-03（修复线三）· 会话 9b4e122e · 认领 2026-12-16T12:33Z
- 基线：#1503 `65d63a944` → 唯一分支 `fix/QA-Entrust-Coverage-4b-r1` → PR 目标 `fix/QA-Parcel-Held-View`
- 写入范围：`tests/run/test_p06_parcel_join.gd`、`tests/ui/test_p06_parcel_trip_ui.gd` 对应场景与本单专属证据；不改 P05、不碰跨版专项和已归档混堆。
- 状态：已认领，回读确认后开工。
- 下一交接点：两个测试场景补齐、变异能抓到误扣与错误写盘后，在 PR 回填测试 SHA、退出码、证据与剩余范围。
