# MOD-98 出发失败后保留食堂备饭

| 场景 | 操作单 | 执行 | 锅件数 | 开过饭 | 上次吃饭 |
|---|---|---|---|---|---|
| 有饭 | record_eaten,clear_pot | 执行 | 2→0 | false | free |
| 空饭 | clear_last | 执行 | 0→0 | false | — |
| 照格摆 | load_cells,record_eaten,clear_pot | 执行 | 0→0 | false | free |
| 出发失败 | record_eaten,clear_pot | failed | 2→2 | true | — |
| 换趟回执 | record_eaten,clear_pot | trip | 2→2 | true | — |
| 报价后换格 | record_eaten,clear_pot | stale | 2→2 | true | — |
| 关项 | — | 执行 | 2→2 | true | — |
| 设施未开 | — | 执行 | 2→2 | true | — |
| 同趟重试 | record_eaten,clear_pot | done | 1→1 | false | free |
