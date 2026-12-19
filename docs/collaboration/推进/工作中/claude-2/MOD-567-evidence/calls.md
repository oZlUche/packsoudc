# MOD-567 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 配额来源 | `RingMapConfig.spec_for_ring(r)`（`rings[环数 - r]`）→ `RingSpec.quota` | {类型: [下限, 上限]}；没配的类型 = [0, 很大]（`_quota`） |
| 配额之前的固定占位 | `assign`：终点、出生点固定；`_assign_zone_content`（高危区里凑数的精英、搜索点，固定）；`_fix_route_ends`；`_place_exit_shops`（出口商店，固定）；`_place_route_havens`（路线上的休息区、商店，固定）；`_assign_route_mix`、`_assign_by_weights`（不固定） | 这些都用 `_can_become` 按**原配置**的上限放 |
| 补配额 | `_enforce_quota`：从外环到内环；先超了上限的随机挑非固定的改成权重次高的可替换类型；再缺下限的：每轮在本环挑 `_can_become` 的点随机改一个，直到够或候选为空 | 候选判断里的「新类型没到上限、旧类型没到下限、禁邻、路线保底占比」都随每一步变化 |
| 能不能改 | `_can_become(id, t)` | 固定的不改；同类型直接算行（MOD-537：下限够不着时这里让循环原地打转）；必须型不改走；出口规矩；配额两头；高危里不放喘气处；被吸收的路线点不当必须型；路线保底占比；禁邻 |
| 之后 | `_enforce_coverage`、`_enforce_adjacency`、`_place_extracts`、`_calibrate_routes` | 还会改类型；校验 `validate` 里 `quota` 一条在最后查 |
| 本卡 | `core/run/mod_567/`：`Mod567QuotaCapacity`（纯函数：静态可改、逐类还缺几个与单独最多补几个、最大流不重复分配、样例 / 不足集合、全部列举对照；`on = false` 单关）、`Mod567Freeze`（继承分配器：补配额前冻结每环，可当场检查并核随机流与图不变，变体配额只冻结送检查）、`Mod567CaptureGen`（填类型前记图与随机流）、`Mod567QuotaSurvey`（照重试法 build、重放、计数、手搭小环、随机小环） | 分配器照原配额走，不改决定 |
