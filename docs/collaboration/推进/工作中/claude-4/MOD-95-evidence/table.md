# MOD-95 进度提交回执（MOD-09 原进度账之上）

## 开关

| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|
| progress.receipts | MOD-95 | true | ["MOD-09"] | mod95 (switch + receipts, never trimmed) | true |
| progress.* 七项 | MOD-09 | true | — | 交 Mod09Config | — |

## 调用点

- a battle is won (replay / stats / xp written once) → `Mod95Receipts.commit_battle(book, ledger, cfg, save_id, run_id, index, payload, writers, {ver})`
- a run is settled (extract / defeat) → `Mod95Receipts.settle(book, ledger, cfg, meta, result, ach, save_id, chapter, refund, {ver})`
- save / load (the host saves meta itself) → `Mod95Run.save / restore (restore needs meta for an old save's migration)`

## 战斗：连续 600 场后重发

| 回执 | 重发第 1 场 | 写手增加（回放/统计/经验） | 同号异参 | 旧版本回写 | 别的存档 |
|---|---|---|---|---|---|
| 开 | done | 0/0/0 | mismatch | stale_version | other_save |
| 关 | 写入 | 1/1/1 | 写入 | 写入 | other_save |

## 整趟：70 趟后（settled_runs 只留 64）重发第 1 趟

| 回执 | settled_runs 还记得 run1 | 重发结果 | 结算次数 |
|---|---|---|---|
| 开 | 否 | done | 70 |
| 关 | 否 | ledger_seen | 70 |

## 旧档迁入（旧账本 r1 的 1、2、4、5 场 + settled_runs old_run）

| 交 | 结果 |
|---|---|
| r1 第 4 场 | legacy |
| r1 第 3 场 | legacy |
| r1 第 6 场 | 写入 |
| 结算 old_run | legacy |
