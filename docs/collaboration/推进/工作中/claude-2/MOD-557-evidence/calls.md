# MOD-557 调用链（只读）

| 动作 | 编辑器方法 | 之后做什么 |
|---|---|---|
| 改区 | `set_node_zone(id, zone)` | 写 `n.zone`，`_sync_zones()`，`_touch()`（重画、属性栏、重新校验） |
| 连边 / 拆边 | `toggle_edge(a, b)` | 两点间有路（`edge_between` 先查 a 再查 b，**传送也算路**）就拆第一条；没有就连：传送模式连 `PORTAL`（代价 `portal_cost`），否则按布局 `edge_kind` 定种类；`_sync_zones()`、`_touch()`；返回之后是否相连 |
| 移除边 | `remove_edge(edge)` | 拆这一条，`_sync_zones()`、`_touch()` |
| 删点 | `delete_node(id)` | `MapGraph.remove_node`（连同路、出生点、终点、区登记），`_sync_zones()`、`_touch()` |
| 不碰区表的 | `set_node_danger`、`set_node_type`、`toggle_entry`、`toggle_goal`、`add_node_at`（新点区号 0） | 只 `_touch()`；区表不存危险，所以危险改了区表不用变 |
| 区表 | `_sync_zones()` | 按 `node_ids()`（升序）收每个非 0 区号的成员；`gate_ids = ZoneRules.gate_ids`：区内一头连着区外的**任何**路（含传送），按点去重 |
| 校验 | `validation()` | 拦着的：`MapGenerator.validate_common`（出生点可达等，**传送算路**）；只提醒的：形态自己的 `validate`，环图先 `run_without_portals` 再查，其中 `ZoneRules.validate`：只看 `node_ids[0]` 的危险是否 ≥ 2，规模、口数（重算，不读 `gate_ids`，此时已无传送）、区内连通 |
| 载图 | `_set_graph(g)`（读预设、生成、读章节都走它） | 不重算区表：用图里存的 `gate_ids` |
| 本卡 | `core/run/mod_557/`：`Mod557ZoneMirror`（从节点区号与路独立重建成员、口（普通路 / 传送分开）、危险档；自己按三条区规矩算提示；整图快照与差）、`Mod557EditorWalk`（在自由模式真实配置里挑图，按步驱动编辑器，记每步区表、提示增减、口的迁移，反向做等价撤回；删点另起一份） | 只动交给编辑器的那份新 build 的图 |
