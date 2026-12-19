# MOD-379 调用点

| 位置 | 用法 | 本卡核对 |
|---|---|---|
| `ui/game/tech_tree_view.gd:180` `_place()` | `TechService.layout(defs)` 取（列, 层），同格的按 order、id 并排，列宽 = 那列最多并排几个 | 同格并排列出；环与下游的 −1 层被 `maxi(0, …)` 画到第 0 层 |
| `TechService.layout` | `Vector2i(def.column, maxi(0, row_of(def, defs)))`，同 id 后一份覆盖前一份 | 位置偏差、同 id 覆盖 |
| `TechService.row_of` | 根 0；其余 = 查得到的前置最高层 + 1；再 + `maxi(0, lift)`；路径上碰到自己返回 −1 | 负 lift 当 0；lift 跟着下游走 |
| `TechService.depth_of` | 最长前置链；查不到的前置跳过（全缺 = 根）；路径上碰到自己返回 −1 | 与独立最长链一致 |
| `TechService.cycle_members` | depth_of < 0 的全部 id | 环上的与被牵连的下游混在一起 |
| `TechService.find` | 取第一份同 id 定义 | 同 id 时与 layout 取的不是同一份 |
| `TechService.prereqs_met` | 每个前置 ≥ 1 级；查不到的前置等级为 0 | 缺前置的节点画成根但永远不满足 |
