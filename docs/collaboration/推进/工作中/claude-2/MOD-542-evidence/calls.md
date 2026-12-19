# MOD-542 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 预算 | `_lay_skeleton` 每条路线 `_schedule_extra_steps(outer, max(1, stop + 1))` | 总步数 `roundi(环数 × (route_length_factor - 1))`；每一步在 [min(最低环, 最外环), 最外环] 里随机抽一环（每步一次随机数）。去撤离点的路线最低环 = 撤离环 + 1（停下那一环走出口弧） |
| 最外环 | `_lay_skeleton`：`_walk_extra(outer, 全部路线, …)` | 最外环上先横走 |
| 每环 | `_advance_ring(r)`：`_approach`（正对空白区时沿本环横挪到能向内的地方，不算预算）→ 挑落点 `_link`（交叉时可能借道多一个点）→ `_walk_extra(r)` → `_try_adjacent_pivots` | |
| 横走 | `_walk_extra(r, active, paths, exclusive)` | r < 1 不走；按 active 顺序，每条有预算且路线头在这一环的：先算别的路线在这一环占的槽（**此时**的，先走的路线刚走出来的也算），抽一次随机数定先试方向；每步先试当前方向、不通试反向：要有下一个点（跨空上限内）、没被占、不在高危区、合流前离别的路线 ≥ 按环长缩小的出生点间隔（合流后 ≥ 1）、r > 1 时挪过去还得有向内落点；走通就保护边、改当前方向；两边都不通就停，**余下的步数作废** |
| 后续 | `_lay_pivots`、`_lay_zones`（高危区这时才铺）、断边等 | 认 `_protected_edges`，横走边不会被断 |
| 本卡 | `core/run/mod_542/`：`Mod542WalkGen`（继承生成器：预算自核、横走前用同状态随机流副本把每一步推一遍再比实际、被迫横挪与借道单列、`audit` 对最终图、`ledger` 步数账）、`Mod542WalkSurvey`（照生成器重试法逐次 build、计数、明细） | 钩子里不改决定；本卡推算用的随机流是副本 |
