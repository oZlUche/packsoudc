# QA-Entrust-Coverage-4b · r1 · fix-03

- 任务：[QA-Entrust-Coverage](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md) 「4B 合流新增证据」一节：部分取堆（托付 / 未托付两路，存退续局回原点、再败）与实际取消按钮前后局内外对照。派单见 main 未解决区 README#repair-lanes。
- 线程：fix-03（修复线三）· 会话 9b4e122e · 认领 2026-12-16T12:33Z
- 基线：#1503 `65d63a944` → 唯一分支 `fix/QA-Entrust-Coverage-4b-r1` → PR 目标 `fix/QA-Parcel-Held-View`
- 写入范围：`tests/run/test_p06_parcel_join.gd`、`tests/ui/test_p06_parcel_trip_ui.gd` 对应场景与本单专属证据；不改 P05、不碰跨版专项和已归档混堆。
- 状态：**已交待复测**（2026-12-16），测试提交 `35c2e0e55`，PR [#1600](https://github.com/oZlUche/packsoudc/pull/1600)。
- 下一交接点：两个测试场景补齐、变异能抓到误扣与错误写盘后，在 PR 回填测试 SHA、退出码、证据与剩余范围。

## 交付 · 2026-12-16

只改 `tests/run/test_p06_parcel_join.gd`，`tests/ui/test_p06_parcel_trip_ui.gd` 现有 frame_ask 已在真按「暂不开启」前后对照局内外内存与两份存档，本轮用变异证明它抓得到误扣与错误写盘，未再改。

1. **`run_route_partial` 部分取件（新）**。同一开包前存档分两路：开包后只把容器里不叠的那件拿进背包（棋盘），叠着的一摞和其余件留在容器。托付路用信使背囊远程托付（预览从背包来），不托付路留在背包。存档、换持有方从盘上继续：仍站原点，容器余量逐 uid 等于没拿的那几件，托付路那件封存在托付格、不托付路仍在背包；站原点判 RESTORE 给看余量。再败：那件去向分别为 entrusted / lost，只在不托付路进新包，托付路入仓一次；新包每条都来自本趟实际损失，容器余物一件不进新包，没拿的种类仓库数不变。
2. **`run_slot_switch` 真切存档位（新）**。第 1 位站落点存档并记弹窗原请求；把第 1 位整份复制到第 2 位，`use_slot(2)` 真切并继续同一局（此刻请求除槽号外与原请求逐键相同）。交原请求：`WHY_STALE`，拦在 `slot`，没有容器；两位四份档逐字不变，第 2 位内存不变。对照：第 2 位自己的请求能开；切回第 1 位继续，原请求照常 OPEN。
3. **手动拆堆：不适用**。现版只有合堆（`ItemStack.merge`，`inventory_panel` 拖叠），没有把一摞拆开的玩家入口；`set_stack` 只在合堆和大地之神消耗里减数。未为补测新增玩法。部分取件按「多件容器只取一件」覆盖。
4. **变异**：去槽号核对、余物算损失、托付当损失、暂不开启误扣、暂不开启写盘，五个都失败（见证据）。

证据：[docs/reports/testing/evidence/2026-12-16-qa-entrust-coverage-4b/](../../../../reports/testing/evidence/2026-12-16-qa-entrust-coverage-4b/README.md)。相关套件 parcel_join 167、parcel_trip 87、parcel_trip_ui 48、entrust 79、qa_parcel_held_view 71 全过；警告本单 0 条（基线已有 3 条在 field_kit/bake.gd）。未跑全量（按派单只补两文件，最终候选由检验线全量）。

剩余：跨章（同一远征跨章节）与合流全量不在本单，按原单由检验线另核。下一交接点：检验 Codex 复测。
