# MOD-630 选牌窗两层标题逐批表

## 真实开局（开局质变收起，自然走路到窗再弹）样例：{ "seed": 1, "path": [1, 8, 21] }

### 真实开局 · 宿主

| 当前等级 | 本批类型 | 本批级别 | 面板文案键 | 外层实际 | 面板实际 | 判定 |
|---|---|---|---|---|---|---|
| 2 | opening_qual | 1 | level.qual_opening | 升到 2 级 | 进入对局：选一张质变牌 | **外层 2 不等于 本批 1** |
| 2 | normal | 2 | level.pick_of | 升到 2 级 | （藏） | 对 |

### 真实开局 · 副本

| 当前等级 | 本批类型 | 本批级别 | 面板文案键 | 外层实际 | 面板实际 | 判定 |
|---|---|---|---|---|---|---|
| 2 | opening_qual | 1 | level.qual_opening | 进入对局 | 进入对局：选一张质变牌 | 对 |
| 2 | normal | 2 | level.pick_of | 升到 2 级 | （藏） | 对 |

### 【直接置位】收起开局质变后直接 3 级 · zh · 宿主（截图 set3_zh_host_N.jpg）

| 当前等级 | 本批类型 | 本批级别 | 面板文案键 | 外层实际 | 面板实际 | 判定 |
|---|---|---|---|---|---|---|
| 3 | opening_qual | 1 | level.qual_opening | 升到 3 级 | 进入对局：选一张质变牌 | **外层 3 不等于 本批 1** |
| 3 | normal | 2 | level.pick_of | 升到 3 级 | 这一张是第 2 级的 | **外层 3 不等于 本批 2** |
| 3 | normal | 3 | level.pick_of | 升到 3 级 | （藏） | 对 |

### 【直接置位】收起开局质变后直接 3 级 · zh · 副本（截图 set3_zh_copy_N.jpg）

| 当前等级 | 本批类型 | 本批级别 | 面板文案键 | 外层实际 | 面板实际 | 判定 |
|---|---|---|---|---|---|---|
| 3 | opening_qual | 1 | level.qual_opening | 进入对局 | 进入对局：选一张质变牌 | 对 |
| 3 | normal | 2 | level.pick_of | 升到 2 级 | （藏） | 对 |
| 3 | normal | 3 | level.pick_of | 升到 3 级 | （藏） | 对 |

### 【直接置位】收起开局质变后直接 3 级 · en · 宿主（截图 set3_en_host_N.jpg）

| 当前等级 | 本批类型 | 本批级别 | 面板文案键 | 外层实际 | 面板实际 | 判定 |
|---|---|---|---|---|---|---|
| 3 | opening_qual | 1 | level.qual_opening | Level 3 | Run start: pick a Transformation | **外层 3 不等于 本批 1** |
| 3 | normal | 2 | level.pick_of | Level 3 | This pick is for level 2 | **外层 3 不等于 本批 2** |
| 3 | normal | 3 | level.pick_of | Level 3 | （藏） | 对 |

### 【直接置位】收起开局质变后直接 3 级 · en · 副本（截图 set3_en_copy_N.jpg）

| 当前等级 | 本批类型 | 本批级别 | 面板文案键 | 外层实际 | 面板实际 | 判定 |
|---|---|---|---|---|---|---|
| 3 | opening_qual | 1 | level.qual_opening | Run start | Run start: pick a Transformation | 对 |
| 3 | normal | 2 | level.pick_of | Level 2 | （藏） | 对 |
| 3 | normal | 3 | level.pick_of | Level 3 | （藏） | 对 |

