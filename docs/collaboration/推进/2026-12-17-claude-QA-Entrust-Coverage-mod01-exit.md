# QA-Entrust-Coverage · MOD-01 临时局收尾 r1 修复简报（fix-05）

2026-12-17 · [原单 #qa-1799](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1799) · [检验报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-17-qa-module-input.md) · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-mod01-exit-r1.md) · 分支 `fix/QA-Entrust-Coverage-mod01-exit-r1` → PR 目标 `collab/mod-01-protection-r1`（勿合并）

## 1. 原因

一局 `RunState` 与模块、hook 表、`_wire_events` 接的信号 lambda 互相抓着成环，引用计数放不掉，要 `RunState.dispose()` 解环。正式游戏换局时 `GameFlow._drop_run` 下一帧会放；`test_mod01_protection.gd` 里用例自己开的局（`_go` → `flow.begin`、`RunState.from_dict` 读回）用完没人放，每轮留 44 个（检验线：第 30、86、244 行 27、1、16 个）。

## 2. 修法（只改测试）

- 文件内新增 `_drop(runs)`：传局或流程（取 `flow.run`），同一局只放一次。
- `run_snapshot`、`run_singles`（每个循环轮次 + 末尾）、`_batch` 提前返回、`run_defeat` 三段、`run_freeze`、`run_matrix`（每轮）在 `Support.cleanup` 前放掉本段开的局、读回的 `back`、流程手上的局；各提前返回、`continue` 处同样放。`_batch` 结果多带 `run`。
- 原断言、写档失败与重复提交负例都没动。代码 `3bfbfb146`。

## 3. 自测

见 [results.txt](../../reports/testing/evidence/2026-12-17-qa-entrust-mod01-exit/results.txt)（三轮运行器由 [mkloop.py](../../reports/testing/evidence/2026-12-17-qa-entrust-mod01-exit/mkloop.py.txt) 生成，同检验线 repeat.py）。

| 筛选 | 修前 fc04b16e4 | 修后 |
|---|---|---|
| `/test_mod01_protection.gd` 三轮对象数 | 40263 → 73982 → 107701；退出 ObjectDB 105359、资源 4200 | 2545 稳定；退出无残留行；114 项通过 |
| 原运行器单轮同文件 | — | 38 项通过，退出无残留行 |
| 宽筛选 `test_mod01`（含 `test_p06_parcel_trip.gd`，不在本单） | 125 项，退出 ObjectDB 75857 | 125 项，退出 ObjectDB 42138、资源 4201 |

## 4. 未覆盖与交接

- 宽筛选余下残留来自 `test_p06_parcel_trip.gd`（不在本文件、不在本单范围）和界面静态缓存（见 main 分支简报 `2026-12-17-claude-QA-Entrust-Coverage-main-exit.md`）。
- 接收人：检验线按原 repeat.py / observe.py 复测。
