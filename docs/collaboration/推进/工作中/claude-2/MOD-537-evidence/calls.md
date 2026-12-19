# MOD-537 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 入口 | `RingMapGenerator.build` 断交叉之后 `RingTypeAssigner.new().assign(graph, cfg, rng)`；`MapGenerator.generate` 校验不过就换种子重来（至多 32 次） | 类型分配本身总是返回 true，好坏全交给校验 |
| 前置 | `_assign_zone_content` / `_fix_route_ends` / `_place_exit_shops` / `_place_route_havens` / `_assign_route_mix` | 本卡快照 `pre` 拍在这些之后 |
| 初抽 | `_assign_by_weights` | 按环权重抽，不看邻居与配额 |
| 配额 | `_enforce_quota` | 按环、按类型名排序：先把超额的挑一个换成 `_replacement_type`（权重次高、`_can_become(…, true)`），拿不到就停；再补不足：从 `_can_become(id, t)` 的点里随机挑一个改成 t —— **本来就是 t 的点也算能改成** |
| 覆盖 | `_enforce_coverage` | 贪心集合覆盖，只挑 `_can_become` 的点 |
| 禁邻 | `_enforce_adjacency` | 按 `_g.edges` 顺序走一遍：违规就先试 to 端、再试 from 端，固定的跳过，`_replacement_type` 拿到就改、拿不到就留 |
| `_can_become` | 固定、必须型、撤离点限制、新类型到上限、旧类型到下限、高危区不放喘气处、被吸收的路线点不当必须型、路线保底 `_share_allows_leaving`、新类型与任一邻居成禁邻 | 本卡 `why_not` 按这些逐条重列落空原因 |
| 之后 | `_place_extracts`（撤离点固定）、`_assign_material_kinds`、`_calibrate_routes` | 都经 `_can_become`，不会再造禁邻或顶出配额 |
| 校验 | `RingTypeAssigner.validate`（quota / coverage / haven / spawn / adjacent / zone_content / extract_spacing / extract_band / node_count）+ 生成器自己的规则（zone_missing 等内部计数） | 本卡重放只比类型那几条 |
| 本卡 | `core/run/mod_537/`：`Mod537CaptureGen`（断交叉后记占位图与随机流）、`Mod537TypeSteps`（继承分配器，逐步快照、改型与找替换记账、本卡自己重数配额与禁邻）、`Mod537TypeSurvey`（照生成器重试法逐次 build 不走 generate、重放、倒序重放、计数、明细、子进程 `child`）；子进程 `tools/mod_537_probe.gd` | 钩子里不抽随机、不改决定 |
