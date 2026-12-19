# MOD-524 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 安排 | `RingMapGenerator._schedule_pivots` | 次数取规模模板 `pivots` 的随机值；第 k 次在 `clampi(roundi(outer - (k+1)·outer/(count+1)), 1, outer)` 环，同环去重 |
| 骨架 | `_lay_skeleton` → 每环 `_advance_ring`（落子、`_walk_extra`、`_try_adjacent_pivots`）→ 停在撤离环的路线 `_lay_exit_arc` | 最外环只 `_walk_extra`，不试相邻换道；核心 0 环核心路线全落在同一点 |
| 相邻换道 | `_try_adjacent_pivots(r, active, paths)` | 路线对 `RingSpec.route_pairs`；每对按 k 取第一个「没完成且在安排环 ± `pivot_window` 里」：两头同点 = 合流（标完成、不连边）；`_ring_next` ±1 恰好是对方 = 直连（`_protect_edge`，追加 `pivot_links`）；都不是就看下一个 k |
| 出口弧 | `_lay_exit_arc` | 撤离路线碰上相邻路线时整段保护，追加 `pivot_arcs`，并把这一环上的换道两个方向都标完成（本卡不计入换道对照） |
| 兜底弧 | `_lay_pivots` | 没完成的（对，k）：两条路线在安排环上的第一个槽（`_route_slot_on_ring`），缺一个或同槽就跳过；否则 `_protect_arc` 先短弧、不通再长弧（空白超过 `tangential_span_max` 或高危区就断），追加 `pivot_arcs` |
| 后处理 | `_isolate_zones`、`_break_tangentials` 等 | 认 `_protected_edges`，不断受保护的边 |
| 本卡 | `core/run/mod_524/` `Mod524PivotGen`（继承生成器，三处钩子前后记账、自算期望、生成后 `audit` 对最终图）+ `Mod524PivotSurvey`（批量种子计数、复跑明细、与原生成器出图对比） | 钩子里不抽随机、不改决定 |
