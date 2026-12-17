
## 四列矩阵（同种子 20261728；池里另有禁物小包、制式券；持眼力、暗记 1）

| 池 | 眼力键 | 预告键 | 预告 | 理由 | 候选 | 收费 | 选 | 已取 | 剩余 |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 开 | 开 | — | unseen | — | 0 | — | — | — |
| 0 | 开 | 关 | — | mod28:mark_off | — | 0 | — | — | — |
| 0 | 关 | 开 | — | unseen | — | 0 | — | — | — |
| 0 | 关 | 关 | — | mod28:mark_off | — | 0 | — | — | — |
| 1 | 开 | 开 | small | 通过 | shortsword#41 | 1 | shortsword#41 | shortsword#41 | — |
| 1 | 开 | 关 | — | mod28:mark_off | shortsword#41 | 1 | shortsword#41 | shortsword#41 | — |
| 1 | 关 | 开 | small | 通过 | shortsword#41 | 1 | shortsword#41 | shortsword#41 | — |
| 1 | 关 | 关 | — | mod28:mark_off | shortsword#41 | 1 | shortsword#41 | shortsword#41 | — |
| 2 | 开 | 开 | small | 通过 | shortsword#41, shortsword#42 | 1 | shortsword#42 | shortsword#42 | shortsword#41 |
| 2 | 开 | 关 | — | mod28:mark_off | shortsword#41, shortsword#42 | 1 | shortsword#42 | shortsword#42 | shortsword#41 |
| 2 | 关 | 开 | small | 通过 | shortsword#41 | 1 | shortsword#41 | shortsword#41 | shortsword#42 |
| 2 | 关 | 关 | — | mod28:mark_off | shortsword#41 | 1 | shortsword#41 | shortsword#41 | shortsword#42 |
| 3 | 开 | 开 | small | 通过 | shortsword#41, salve#43 | 1 | salve#43 | salve#43 | shortsword#41, shortsword#42 |
| 3 | 开 | 关 | — | mod28:mark_off | shortsword#41, salve#43 | 1 | salve#43 | salve#43 | shortsword#41, shortsword#42 |
| 3 | 关 | 开 | small | 通过 | shortsword#41 | 1 | shortsword#41 | shortsword#41 | shortsword#42, salve#43 |
| 3 | 关 | 关 | — | mod28:mark_off | shortsword#41 | 1 | shortsword#41 | shortsword#41 | shortsword#42, salve#43 |

## 缺键与坏值

| 配置 | 开发覆盖 | 眼力键 | 预告键 |
|---|---|---|---|
| {} | {} | 开 | 开 |
| {"theft.eye_choice":"yes"} | {} | 关（bad_value） | 开 |
| {"theft.mark_preview":0} | {} | 开 | 关（bad_value） |
| {} | {"theft.mark_preview":false} | 开 | 关（dev_off） |
| {"theft.eye_choice":false} | {"theft.eye_choice":true} | 关（cfg_off） | 开 |

## 首手预告 A、眼力选 B、A 留池；关后重发与两次读回

| 步 | 结果 | 候选 / 选 | 收费 | 手序 | 版本 | 剩余 |
|---|---|---|---|---|---|---|
| 预告 | 通过 | 首件档位 small | 0 | 0 | 0 | shortsword#41, shortsword#42, salve#43 |
| 眼力关后交旧单 | mod28:stale | — | 0 | 0 | 0 | shortsword#41, shortsword#42, salve#43 |
| 开着交单 | 通过 | shortsword#41, salve#43 | 1 | 1 | 1 | shortsword#41, shortsword#42, salve#43 |
| 两键关后原封重发 | 通过 | shortsword#41, salve#43 | 0 | 1 | 1 | shortsword#41, shortsword#42, salve#43 |
| 两次读回后选 B | 通过 | salve#43 | 0 | 1 | 2 | shortsword#41, shortsword#42 |
| 再选 A | picked | — | 0 | 1 | 2 | shortsword#41, shortsword#42 |
| 丢掉 B | 通过 | 已取原始格 1 | 0 | 1 | 2 | shortsword#41, shortsword#42 |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
