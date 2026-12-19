# MOD-548 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 安排 | `build` → `_schedule_pivots()` | 每条相邻路线对安排换乘环 `_pivot_rings`；窗口 = 安排环 ± `pivot_window` |
| 相邻直连 / 合流 | `_advance_ring(r)` 末尾 `_try_adjacent_pivots` | 两条路线刚落的点在这一环上挨着、且在窗口里：`_protect_edge(a, b)`，记进 `layout_meta.pivot_links`；落在同一个点（合流）也算换过，不记边 |
| 出口弧 | 去撤离点的路线停下那一环（`_exit_tails`） | 出口弧碰上相邻路线就记进 `pivot_arcs`，同环的换乘算换过 |
| 兜底弧 | `_lay_pivots()` | 窗口里没碰上的：在安排环上保护两条路线之间较短的弧（短的挡住走长的），记 `pivot_arcs`；两头都不通或某条路线不在那一环（缺槽位）就什么都不记 |
| 之后的工序 | `_lay_zones` → `_link_zone_trees` → `_link_candidates` → `_isolate_zones` → `_repair_inward` → `_rescue_stranded` → `_reconnect_islands` → `_break_tangentials` → `_fix_crossings` | 只有断边按概率删 tangential 边，跳过 `_protected_edges`，删了不可达才放回（只查 from → to 单向可达，不看窗口） |
| 传送 | `RingTypeAssigner` 之后 `_add_portals` | 传送边在最后；本卡把它单列为「只能借传送」 |
| 走一步 | `MapNavigator.resolve_step(graph, from, to)` | 本卡对判定路径的每一步都问它认不认 |
| 本卡 | `core/run/mod_548/`：`Mod548PivotTrace`（继承生成器：每次换乘的种类与两端、各道工序后的边表快照；`reach` 判窗口内 / 绕出窗口 / 借传送 / 不可达，只顺着能从这头走的路）、`Mod548Unprotected`（对照：换道完成后摘掉直连与弧的保护键）、`Mod548PivotSurvey`（照生成器重试法逐次 build、计数、明细、构造破坏、单向反例） | 钩子里不改决定；对照只在本卡的子类里 |
