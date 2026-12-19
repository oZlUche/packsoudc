# MOD-521 独立进程对照

每例：逐步（路线:类型 首选格→挪后格 查找顺序 → 结果），各路线可用的休息 / 商店，锁定，宿主整段 = 逐步，逐步 = 独立账。

| 参数 | 退出 | 逐步 | 可用（休息 / 商店） | 锁定 | 整段 | 独立账 |
|---|---|---|---|---|---|---|
| `--case=basic` | 0 | 0:rest 1→1 [3] → put 3；0:shop 3→3 [5] → put 5 | [3] / [5] | [1, 3, 5, 7] | True | true |
| `--case=single` | 0 | 0:rest 0→0 [2] → put 2；0:shop 0→0 [] → none | [2] / [] | [1, 2, 7] | True | true |
| `--case=overlap` | 0 | 0:rest 2→2 [4] → put 4；0:shop 2→3 [5] → put 5 | [4] / [5] | [1, 4, 5, 7] | True | true |
| `--case=adjacent` | 0 | 0:rest 2→2 [4] → put 4；0:shop 2→3 [5, 6] → put 6 | [4] / [6] | [1, 4, 6, 7] | True | true |
| `--case=exit_shop` | 0 | 0:exit_shop → put 8；0:rest 1→1 [3] → put 3；0:shop → exit_has_shop | [3] / [8] | [1, 3, 7, 8] | True | true |
| `--case=exit_has` | 0 | 0:exit_shop → same 8；0:rest 1→1 [3] → put 3；0:shop → exit_has_shop | [3] / [8] | [1, 3, 7, 8] | True | true |
| `--case=exit_full` | 0 | 0:exit_shop → refused 8；0:rest 1→1 [3] → put 3；0:shop 3→3 [5] → put 5 | [3] / [5] | [1, 3, 5, 7] | True | true |
| `--case=quota` | 0 | 0:rest 1→1 [3, 4] → put 4；0:shop 3→3 [5, 6, 3] → reuse 3 | [4] / [3] | [1, 3, 4, 7] | True | true |
| `--case=reuse_free` | 0 | 0:rest 1→1 [3] → put 3；0:shop 3→3 [5] → reuse 5 | [3] / [5] | [1, 3, 7] | True | true |
| `--case=shared` | 0 | 0:rest 1→1 [3] → put 3；0:shop 3→3 [5] → put 5；1:rest 1→1 [4] → put 4；1:shop 2→2 [5] → reuse 5 | [3, 4] / [5]；[4] / [5] | [1, 3, 4, 5, 7, 9] | True | true |
| `--case=blocked` | 0 | 0:rest 1→1 [3, 4, 2, 5, 6] → none；0:shop 3→3 [5, 6, 4, 3, 2] → none | [] / [] | [1, 5, 6, 7] | True | true |
| `--case=no_shop` | 0 | 0:rest 1→1 [3] → put 3；0:shop → not_haven | [3] / [] | [1, 3, 7] | True | true |
| `--case=basic --off` | 0 | 0:rest 1→1 [3] → put 3；0:shop 3→3 [5] → put 5 | [3] / [5] | [1, 3, 5, 7] | True | off |
| `nope` | 2 | bad_arg | | | | |
| `(空)` | 2 | bad_arg | | | | |
