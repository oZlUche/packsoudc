## MOD-582 样本：先原图（环图生成两根、手绘网格、预设序章），再在环图副本上手改。
## 每例 {name, kind（原图 / 副本）, graph, base（从哪例改来）, remap（改后 id → 改前 id）, did（改了什么）, focus（关注的区 / 点）}
class_name Mod582Cases
extends RefCounted

const SEEDS := [7, 11]


static func originals() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sd in SEEDS:
		out.append({"name": "ring_%d" % sd, "kind": "原图", "graph": Mod582Audit.ring(sd), "base": "", "remap": {}, "did": "free_mode 环图原配置、种子 %d" % sd, "focus": {}})
	out.append({"name": "grid", "kind": "原图", "graph": Mod582Audit.grid(), "base": "", "remap": {}, "did": "手绘网格脚本 chapter01_v0.1（区表由同级相连自动分）", "focus": {}})
	out.append({"name": "line", "kind": "原图", "graph": Mod582Audit.line(), "base": "", "remap": {}, "did": "预设序章 prologue（没有区表）", "focus": {}})
	return out


## 区表里第一片区（区号最小、至少 3 个点）：{zone, first, other}；other = 列表里第二个点
static func pick(g: MapGraph) -> Dictionary:
	var zids: Array = g.zones.keys()
	zids.sort()
	for zid in zids:
		var ids: Array = (g.zones[zid] as Dictionary)["node_ids"]
		if ids.size() >= 3:
			return {"zone": int(zid), "first": int(ids[0]), "other": int(ids[1])}
	return {}


## 区外、danger 0、不是出生点 / 终点 / 喘气处的点里 id 最小的
static func lone(g: MapGraph) -> int:
	for id in g.node_ids():
		var n := g.get_node(id)
		if n.zone == 0 and n.danger == 0 and not g.entry_ids.has(id) and not g.goal_ids.has(id) \
				and not ["rest", "shop", "extract", "spawn"].has(String(n.type)):
			return id
	return -1


## 一根环图原图上的手改副本
static func edits(base_name: String, g0: MapGraph) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var p := pick(g0)
	if p.is_empty():
		return out
	var z := int(p["zone"])
	var a := int(p["first"])
	var b := int(p["other"])
	var c1 := Mod582Audit.copy(g0)
	Mod582Audit.set_danger(c1, a, 1)
	out.append({"name": base_name + "/mix_first", "kind": "副本", "graph": c1, "base": base_name, "remap": {}, "did": "区 %d 首点 %d 降到 1（混合区，低档在列表首）" % [z, a], "focus": {"zone": z, "ids": [a, b]}})
	var c2 := Mod582Audit.copy(g0)
	Mod582Audit.set_danger(c2, b, 1)
	out.append({"name": base_name + "/mix_other", "kind": "副本", "graph": c2, "base": base_name, "remap": {}, "did": "区 %d 第二点 %d 降到 1（混合区，首点仍 2）" % [z, b], "focus": {"zone": z, "ids": [a, b]}})
	var c3 := Mod582Audit.swap_ids(c2, a, b)
	out.append({"name": base_name + "/swap", "kind": "副本", "graph": c3, "base": base_name + "/mix_other", "remap": {a: b, b: a}, "did": "在 mix_other 上同几何同连边互换 %d、%d 的编号（低档那点改叫 %d，排到列表首）" % [a, b, a], "focus": {"zone": z, "ids": [a, b]}})
	var c4 := Mod582Audit.copy(c2)
	Mod582Audit.set_zone(c4, b, 0)
	out.append({"name": base_name + "/drop_low", "kind": "副本", "graph": c4, "base": base_name + "/mix_other", "remap": {}, "did": "在 mix_other 上把低档点 %d 移出区 %d（区号清 0，按编辑器做法从节点区号重建区表）" % [b, z], "focus": {"zone": z, "ids": [b]}})
	var c7 := Mod582Audit.copy(c4)
	Mod582Audit.set_danger(c7, a, 1)
	out.append({"name": base_name + "/drop_then_first_low", "kind": "副本", "graph": c7, "base": base_name + "/drop_low", "remap": {}, "did": "在 drop_low 上再把区 %d 首点 %d 降到 1（区形本该失败的那片改由低档首点代表）" % [z, a], "focus": {"zone": z, "ids": [a]}})
	var lid := lone(g0)
	if lid >= 0:
		var c5 := Mod582Audit.copy(g0)
		Mod582Audit.set_danger(c5, lid, 2)
		out.append({"name": base_name + "/lone_high", "kind": "副本", "graph": c5, "base": base_name, "remap": {}, "did": "区外点 %d（%s）danger 改 2（区外孤立高危点，有区表）" % [lid, g0.get_node(lid).type], "focus": {"ids": [lid]}})
		var c6 := Mod582Audit.copy(c5)
		Mod582Audit.set_danger(c6, b, 1)
		Mod582Audit.clear_zones(c6)
		out.append({"name": base_name + "/clear", "kind": "副本", "graph": c6, "base": base_name, "remap": {}, "did": "区外点 %d 改 2、区 %d 第二点 %d 降 1，再清全部区号（无区表）" % [lid, z, b], "focus": {"zone": z, "ids": [b, lid]}})
	return out


## 网格原图副本：清区号（同一份 danger，没区表时按同级相连分组）
static func grid_edits(g0: MapGraph) -> Array[Dictionary]:
	var c := Mod582Audit.copy(g0)
	Mod582Audit.clear_zones(c)
	return [{"name": "grid/clear", "kind": "副本", "graph": c, "base": "grid", "remap": {}, "did": "清全部区号（danger 不动）", "focus": {}}] as Array[Dictionary]


static func all() -> Array[Dictionary]:
	var out := originals()
	var more: Array[Dictionary] = []
	for c in out:
		if String(c["name"]).begins_with("ring_"):
			more.append_array(edits(String(c["name"]), c["graph"]))
		elif String(c["name"]) == "grid":
			more.append_array(grid_edits(c["graph"]))
	out.append_array(more)
	return out
