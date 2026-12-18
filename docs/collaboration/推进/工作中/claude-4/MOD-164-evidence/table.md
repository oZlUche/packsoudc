# MOD-164 出征委托快照与任务物品发放（free_mode；原入口 GameFlow.commission_snapshot / _issue_commission_items）

## 调用点

- snapshot：GameFlow.begin module inputs: CommissionModule tracked = Mod164Start.snapshot(flow, chapter).tracked (same list as commission_snapshot, with per-commission reasons for the departure screen)
- issue：GameFlow.begin after _adopt: Mod164Run.issue(flow, run) instead of _issue_commission_items; unplaced rows get a notice instead of vanishing
- save：run save: to_dict under key mod164 (issued receipts per run_id); continue_run never issues again

## 情形

| 情形 | 委托 | 步 | 物品 | 落点 | 原因 | 核对 | 发出 | 提示 |
|---|---|---|---|---|---|---|---|---|
| 正常 | greylamp_unsigned_letter | 0 | commission_letter | ground | — | 通过 | 1 | 1 |
| 同名两份 + 缺定义 + 越界 | greylamp_unsigned_letter | 0 | commission_letter | ground | — | 通过 | 2 | 2 |
| 同名两份 + 缺定义 + 越界 | greylamp_unsigned_letter | 0 | commission_letter | ground | — | 通过 | 2 | 2 |
| 同名两份 + 缺定义 + 越界 | mod164_no_such | 0 |  | unplaced | no_def | 通过 | 2 | 2 |
| 同名两份 + 缺定义 + 越界 | greylamp_unsigned_letter | 99 |  | unplaced | stage_range | 通过 | 2 | 2 |
| 背包满 | greylamp_unsigned_letter | 0 | commission_letter | ground | — | 通过 | 1 | 1 |
| 两处都满 | greylamp_unsigned_letter | 0 | commission_letter | unplaced | — | 通过 | 0 | 0 |
| 预演后背包变了 | greylamp_unsigned_letter | 0 | commission_letter | ground | — | stale | 0 | 0 |
| 同一局再进来 | — | — | — | — | — | 回放 | 1 | — |
| 关委托模块 | — | — | — | — | no_module |  | 0 | 0 |
