# MOD-506 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 生成 | `MapGenerator.generate` → `validate` → `validate_common` | 每次尝试一份新的 MapValidation，按规则名 `tally` 跨尝试累计（本卡不核重试） |
| 预设 | `MapSource._resolve_preset` → `validate_common` | 只问公共几条，不过就整张拒绝 |
| 公共校验 | `MapGenerator.validate_common` | null → build 返回；没点 → nodes 返回；悬空边 edge_ends（逐条）；无类型 typed（逐点）；出生点空 / 不在图上 entries；终点空 / 不在图上 goals；孤点 isolated（逐点）；出生点为空到此返回；否则可达：漏点合成一条 reachable（样例前 5），每个走不到的终点一条 goal_reachable |
| 可达 | `MapGenerator.reachable_from` → `MapGraph.spread` → `neighbors` | 只从存在的出发点走，单向只顺着走；邻居不查对面点在不在 |
| 构造 | `MapGraph.add_edge` | 自环、缺端点拒绝；`edges` 是公开数组，直接 append 不经过它 |
| 诊断 | `MapValidation.fail / rules / tally / to_text` | 规则名按首次出现去重；条数按规则数 |
| 本卡 | `core/run/mod_506/` `Mod506CommonCheck` | 直接读原始点表、边表、起终点，自己按方向取有效出生点可达并集，自己列规则、条数与漏点样例，与上面逐条比 |
