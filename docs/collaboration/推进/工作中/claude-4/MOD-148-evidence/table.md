# MOD-148 读档安置（free_mode；本层预演 / 实收 vs 原 from_dict）

## 调用点

- preview：load screen / RunSave.read before RunState.from_dict: Mod148Rehome.preview(save_dict, items, report != null) (per-UID home/storage/refund, value, pending: missing_def/conflict/ground_overflow/no_report/no_wallet)
- load：RunSave.read: Mod148Run.restore(save_dict, ticket, ...) instead of calling RunState.from_dict directly; pending -> keep the save file untouched and ask
- save：profile-level ledger: to_dict under key mod148 (cfg + per-save-stamp receipts); never written into the run save itself

## 情形

| 情形 | 预演（UID 定义 从→去 价值） | 未决 | 折钱 | 实收 | 钱包增量 | 报告挪位 / 折钱 | 流水份数 |
|---|---|---|---|---|---|---|---|
| 正常档 | — | [] | 0 | 成 | 0 | 0 / 0 | 0 |
| 旧布局冲突（同名两件压一格） | 3 ration board→home 5 | [] | 0 | 成 | 0 | 1 / 0 | 1 |
| 地面已满 | 1 bag_leather board→refund 45；2 ration board→refund 5；3 ration board→refund 5 | [] | 55 | 成 | 55 | 0 / 3 | 2 |
| 重读同档（地面已满） | 1 bag_leather board→refund 45；2 ration board→refund 5；3 ration board→refund 5 | [] | 55 | 成 | 55 | 0 / 3 | 2 |
| 没有流水报告 | 1 bag_leather board→refund 45；2 ration board→refund 5；3 ration board→refund 5 | ["no_report"] | 55 | pending | — | 无报告 | 0 |
| 无钱袋 | 1 bag_leather board→refund 45；2 ration board→refund 5；3 ration board→refund 5 | ["no_wallet"] | 55 | pending | — | 0 / 0 | 2 |
| 无钱袋（明说接受） | 1 bag_leather board→refund 45；2 ration board→refund 5；3 ration board→refund 5 | ["no_wallet"] | 55 | 成 | 55 | 0 / 3 | 3 |
| 缺定义 | — | ["missing_def"] | 0 | pending | — | 0 / 0 | 3 |
| 关附属记录 + 旧布局冲突 | 3 ration board→home 5 | [] | 0 | 成 | 0 | 1 / 0 | 0 |
