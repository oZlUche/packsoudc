# MOD-578 调用链（只读）

| 环节 | 位置 | 遍历了什么 |
|---|---|---|
| 重试 | `MapGenerator.generate` → 每次 `RingMapGenerator.build`（断交叉 `_fix_crossings` 之后 `typer.assign`）→ `validate`，不合格换下一个种子 | 填完类型才校验：覆盖不达标时整次 assign（含路线校准）白做 |
| 开头 | `assign`：按节点建 `_by_ring` / `_counts`，出生点 `_put_type` | 全图一遍 |
| 路线索引 | `_index_routes` | 每条路线的节点 |
| 喘气处 / 出口商店 / 高危区 | `_place_route_havens`、`_place_exit_shops`、`_assign_zone_content` | `_can_become`（邻居 + 可能整条路线的 `_share_allows_leaving`） |
| 按权重抽 | `_assign_by_weights`：路线外的点先 `_nearest_style(id)` 写 `layout.near_style`，再 `_weights_for(id)` 里又 `_nearest_style(id)` | 两次都是 4 步内的广度搜索，中间没改图 |
| 配额 | `_enforce_quota`：缺下限时每补一个重扫一环的 `_can_become` | 每次补完图变了，必须重算 |
| 覆盖 | `_enforce_coverage`：每补一个点重算 `MapNavigator.distances_to_type`（全图）与每个超标点的 `within_steps` | 静态函数，挂不上；补完图变了 |
| 禁邻 | `_enforce_adjacency`：每条边 `pair_forbidden`，撞上的 `_replacement_type` | 全部边一遍 |
| 撤离点 | `_place_extracts`：每对路线 `_pair_has_extract` 与 `_shared_band_candidates` 各调一次 `_shared_pool(i, j)`；`_farthest_from_extracts` 对每个候选调 `_distance_to_extracts`（每次一遍全图距离） | 同一对路线的共用点算两遍 |
| 材料 | `_assign_material_kinds` → `_place_materials`：`_material_spot`、`_can_become` | 每环一遍 |
| 路线校准 | `_calibrate_routes`：每轮对每个候选 × 每个目标类型 `_can_become`；`_can_become` 里 `_share_allows_leaving(id, old)` 对同一候选、同一原类型每个目标各走一遍整条路线 | 一轮最多改一个点：下一轮大多数答案不变 |
| 打分 | `_write_route_scores` → 静态 `route_scores` | 每条路线一遍 |
| 本卡 | `core/run/mod_578/`：`Mod578CaptureGen`（填类型前记占位图与随机流）、`Mod578StageTimer`（各阶段包一层互斥计时）、`Mod578WorkCounter`（会遍历的小工具记参数、图状态与结果）、`Mod578Survey`（照重试法 build、分组、预热核对、两轮计时） | 只包一层 super，不改决定、不缓存 |
