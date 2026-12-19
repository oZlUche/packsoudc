# MOD-500 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 加边 | `MapGraph.add_edge` | 自环、缺端点拒绝（不动 version）；通过就追加、作废索引、version +1 |
| 删边 | `MapGraph.remove_edge` | `edges.erase(edge)`，**不看删没删到**，都作废索引、version +1 |
| 删点 | `MapGraph.remove_node` | 不存在返回 false（不动 version）；删关联边 → 删点 → 出生点、终点里 `erase` → 每个区的成员与门点各 `erase` 一次，成员空了删区；路线不动 |
| 空号 | `MapGraph.next_free_id` | 从 1 起最小的没被占的 id，删过的号会被复用 |
| 索引 | `MapGraph.edges_of / neighbors / _ensure_index` | 懒建点 → 关联边表；邻居按 `passable_from`（单向只算起点那头），升序去重 |
| 存读 | `MapGraph.to_dict / from_dict` | 点按 id 升序、边按加入顺序、区按 id 升序；version 不存，读回时按加点加边重新数 |
| 本卡 | `core/run/mod_500/` `Mod500GraphEdit` | 自己记边表（键、两端、单向）、区域表、出生点与终点，每步同步改；每步后逐点比关联边、邻居与登记，核没碰到的点不变，单列路线里指向已删点和复用编号的引用 |
