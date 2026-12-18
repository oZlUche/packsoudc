# QA-Entrust-Coverage · MOD-07 跨过门槛关门提醒 · r1（fix-06）

- 来源：[QA-Entrust-Coverage#map-ruling-2007](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#map-ruling-2007) 第 2 项 P2，[检验报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-18-qa-map-spawn-clock.md)。
- 分支：`15489e4e1`（`collab/mod-07-run-r1`，P1 #2016 合回后）→ `fix/QA-Entrust-Coverage-MOD07-Close-Notice-r1`，认领 `83d5f1f23`，代码 `e6b26ede4`。

## 原因

`CountdownModule._on_stepped` 只在「剩余步数 == 关门线」时发提醒。门槛 30 时 32→30 正好落线会提醒，32→28 一次扣 4 跨过了 30，门照关、提醒漏掉。移动和原地耗时都走 `stepped`，表现一致。

## 改动

`core/run/modules/countdown_module.gd`：
- 新增 `_seen_left`（上一次看到的剩余步数，只在内存，不进存档）。
- `pause_changed()`（开局、读档 install 时与开关倒计时时都会调）把它重设为当前剩余，所以读档时已关、关闭或暂停期间的变化都不补播。
- `_on_stepped`：`was > at and rest <= at` 时提醒一次（首次由开转关），随后更新 `_seen_left`。

时限、扣步、`extract_closed` 关门判断、`time_out` 次数与存档格式不变。

## 测试

新套件 `tests/run/test_qa_mod07_close_notice.gd` 94 项（free_mode、MOD-06 候选开局、首入口，原地耗到剩 32、门槛 30）：移动 / 原地 × 2 / 4 各提醒一次、关后再走不重播、两轮读档已关不补播、读档前未关读档后跨过照样提醒、暂停期间不提醒且恢复后下一步跨过提醒一次、已关后暂停恢复不补播、一步跨到零提醒一次超时一次、关倒计时无模块。撤回改动 11/94 失败；不重设基线 2/94 失败。检验线原探针 32→28 由 0 次变 1 次，其余不变。相关 32 套件 3721 项通过，警告 0。日志见 [evidence](../../reports/testing/evidence/2026-12-18-qa-mod07-close-notice/tests.txt)。

## 未测与交接

- 仅无头定向；未跑图形走查、阶段全量回归、自然负重组合。
- 地图屏的提醒显示沿用原信号，未改界面。
- #2000 现有「仅相等提醒」断言不在本分支，按裁定由一线接线时同步更新；#1790、#1999、#2000 不并开同源修复。
