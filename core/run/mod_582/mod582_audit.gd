## MOD-582 混合危险区：同一张图逐点对照四处「危险」——
##   实际：节点 danger（敌人强度 + danger、宝箱 / 搜索稀有度、进阶搜索提示、喘气处门槛都按它）；
##   区表：节点 zone 字段与 graph.zones 成员；
##   绘图：地图区块分组给的等级（有区表 = 区表每片都按 2 级画；没区表 = danger 同级相连成片，min(danger, 2)）；
##   校验：区形规矩（规模、出入口、连通）与区内内容只看区表成员列表第一个点的 danger，≥ 2 才查整片。
## 只读原图；手改都在副本上做（同几何同连边换编号、降一点、移出区、清区号、区外孤立高危点），不改宿主。
## 绘图只拿参数（区块分组、等级、多边形大小与颜色），不渲染；绘图脚本与屏幕坐标由测试 / 工具传进来（逻辑层不认界面）。
## 与 MOD-563（区块缓存按图版本刷新）分开：这里每次现算，不经缓存。
class_name Mod582Audit
extends RefCounted

const RING_CHAPTER := "res://data/chapters/free_mode.tres"
const GRID_MAP := "res://data/authoring/maps/chapter01_v0.1.txt"
const LINE_MAP := "res://data/maps/prologue.json"


static func look(c: Mod582Config) -> Dictionary:
	return {"why": c.why()}


#region 样本
## 生成原图：free_mode 环图原配置 + 种子
static func ring(sd: int) -> MapGraph:
	var cfg: RingMapConfig = (load(RING_CHAPTER) as Resource).get("map_source").generator_config
	var gen := RingMapGenerator.new()
	return gen.generate(cfg, sd)


## 手绘网格脚本（第一章 v0.1）：区表由 danger 同级相连自动分
static func grid() -> MapGraph:
	return MapGridText.parse(FileAccess.get_file_as_string(GRID_MAP))


## 预设（序章）：没有区表
static func line() -> MapGraph:
	return MapPreset.load_graph(LINE_MAP)


static func copy(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(g.to_dict())
#endregion


#region 逐点
## 节点所在的区表区号（按区号升序；正常只有一个）
static func zones_of(g: MapGraph, id: int) -> Array[int]:
	var out: Array[int] = []
	var zids: Array = g.zones.keys()
	zids.sort()
	for zid in zids:
		for m in (g.zones[zid] as Dictionary).get("node_ids", []):
			if int(m) == id:
				out.append(int(zid))
				break
	return out


## 区形校验看哪一档：区表成员列表第一个点的 danger（与 ZoneRules.validate / RingTypeAssigner.validate 同一取法）
static func check_level_of_zone(g: MapGraph, zid: int) -> int:
	var ids: Array = (g.zones[zid] as Dictionary).get("node_ids", [])
	if ids.is_empty() or g.get_node(int(ids[0])) == null:
		return -1
	return g.get_node(int(ids[0])).danger


## 绘图分组（原分组函数）：节点 id → {group, level}
static func draw_of(g: MapGraph, dz: Script) -> Dictionary:
	var out := {}
	var groups: Array = dz.call("groups", g)
	for i in groups.size():
		var gr: Dictionary = groups[i]
		for id in gr["ids"]:
			if not out.has(int(id)):
				out[int(id)] = {"group": i, "level": int(gr["level"])}
	return out


## 每点一行：实际 danger、区表、绘图等级、校验档位、进阶搜索提示；consistent = 绘图等级、校验档位都等于 min(实际, 2)
static func rows(g: MapGraph, dz: Script) -> Array[Dictionary]:
	var draw := draw_of(g, dz)
	var out: Array[Dictionary] = []
	for id in g.node_ids():
		var n := g.get_node(id)
		var zs := zones_of(g, id)
		var chk := -1     # 不在区表里 = 区形校验不看它
		var chk_from := -1
		if not zs.is_empty():
			chk = check_level_of_zone(g, zs[0])
			chk_from = int((g.zones[zs[0]] as Dictionary)["node_ids"][0])
		var dl := int((draw[id] as Dictionary)["level"]) if draw.has(id) else 0
		var want := mini(n.danger, 2)
		var bad: Array[String] = []
		if dl != want:
			bad.append("draw")
		if chk >= 0 and mini(chk, 2) != want:
			bad.append("check")
		if chk < 0 and want >= 2 and not g.zones.is_empty():
			bad.append("unchecked")
		if n.zone != (zs[0] if not zs.is_empty() else 0):
			bad.append("zone_field")
		out.append({"id": id, "type": String(n.type), "danger": n.danger, "zone": n.zone, "table": zs,
			"draw": dl, "group": int((draw[id] as Dictionary)["group"]) if draw.has(id) else -1,
			"check": chk, "check_from": chk_from, "advanced": SearchSession.is_advanced(n), "bad": bad})
	return out


## 第一处不一致（按点 id）；都一致返回 {}
static func first_bad(rs: Array[Dictionary]) -> Dictionary:
	for r in rs:
		if not (r["bad"] as Array).is_empty():
			return r
	return {}
#endregion


#region 区
## 每片区一行：成员、各档点数、首点与它的档、查不查、区形失败（原校验原文）
static func zone_rows(g: MapGraph) -> Array[Dictionary]:
	var v := MapValidation.new()
	ZoneRules.validate(g, v)
	var out: Array[Dictionary] = []
	var zids: Array = g.zones.keys()
	zids.sort()
	for zid in zids:
		var ids: Array = (g.zones[zid] as Dictionary).get("node_ids", [])
		var by := {}
		for m in ids:
			var d := g.get_node(int(m)).danger
			by[d] = int(by.get(d, 0)) + 1
		var fails: Array[String] = []
		for f in v.failures:
			var msg := String(f["message"])
			if msg.begins_with("高危区 %s " % zid) or msg.begins_with("高危区 %s（" % zid):
				fails.append(String(f["rule"]))
		var lv := check_level_of_zone(g, int(zid))
		out.append({"zone": int(zid), "ids": ids.duplicate(), "levels": by, "mixed": by.size() > 1,
			"first": int(ids[0]) if not ids.is_empty() else -1, "first_danger": lv, "checked": lv >= 2,
			"gates": ZoneRules.gate_ids(g, ids).size(), "fails": fails})
	return out


## 挨着的同级绘图分组（区块会并成一块）：[[组 a, 组 b, 等级], …]
static func touching_groups(g: MapGraph, dz: Script) -> Array:
	var draw := draw_of(g, dz)
	var seen := {}
	var out: Array = []
	for e in g.edges:
		if not draw.has(e.from_id) or not draw.has(e.to_id):
			continue
		var a: Dictionary = draw[e.from_id]
		var b: Dictionary = draw[e.to_id]
		if int(a["group"]) == int(b["group"]) or int(a["level"]) != int(b["level"]):
			continue
		var k := "%d-%d" % [mini(int(a["group"]), int(b["group"])), maxi(int(a["group"]), int(b["group"]))]
		if not seen.has(k):
			seen[k] = true
			out.append([mini(int(a["group"]), int(b["group"])), maxi(int(a["group"]), int(b["group"])), int(a["level"])])
	return out
#endregion


#region 校验
## 编辑器同一分法：公共阻断（MapGenerator.validate_common）与形态建议（按 layout_kind 找到的生成器多查出来的）
static func check(g: MapGraph) -> Dictionary:
	var blocking := MapValidation.new()
	MapGenerator.validate_common(g, blocking)
	var advisory: Array[Dictionary] = []
	var has_checker := MapGeneratorRegistry.has(g.layout_kind)
	if has_checker:
		var full := MapValidation.new()
		MapGeneratorRegistry.create(g.layout_kind).validate(g, full)
		var known := {}
		for f in blocking.failures:
			known["%s|%s" % [f["rule"], f["message"]]] = true
		for f in full.failures:
			if not known.has("%s|%s" % [f["rule"], f["message"]]):
				advisory.append(f)
	return {"blocking": blocking.failures.duplicate(true), "advisory": advisory, "checker": String(g.layout_kind) if has_checker else ""}


## 只留与危险区有关的规则（区形、区内内容、喘气处进区）
const ZONE_RULES := [&"zone_size", &"zone_gate", &"zone_connected", &"zone_content", &"haven", &"zone_missing"]


static func zone_fails(fails: Array) -> Array[String]:
	var out: Array[String] = []
	for f in fails:
		if ZONE_RULES.has(StringName(f["rule"])):
			out.append("%s：%s" % [f["rule"], f["message"]])
	return out
#endregion


#region 绘图参数（不渲染）
## [param screen] = 点 id → 屏幕坐标；→ 每块 {level, ids, points, area, box, fill, edge, fillable}（浅色底图、不淡入时的颜色）
static func draw_params(g: MapGraph, dz: Script, screen: Dictionary, node_r: float) -> Array[Dictionary]:
	var k: Dictionary = dz.get_script_constant_map()
	var out: Array[Dictionary] = []
	for shp in (dz.call("shapes", g, screen, node_r) as Array):
		var lv := int(shp["level"])
		var mid := lv < 2
		var a := (float(k["MID_FACTOR"]) if mid else 1.0)
		var tint: Color = k["TINT_MID"] if mid else k["TINT_HIGH"]
		var edge: Color = k["EDGE_MID"] if mid else k["EDGE_HIGH"]
		var poly: PackedVector2Array = shp["poly"]
		var box := Rect2(poly[0], Vector2.ZERO) if not poly.is_empty() else Rect2()
		for p in poly:
			box = box.expand(p)
		out.append({"level": lv, "ids": (shp["ids"] as Array).duplicate(), "points": poly.size(), "area": absf(_area(poly)), "box": box,
			"fill": Color(tint, float(k["FILL_ALPHA"]) * a), "edge": Color(edge, float(k["EDGE_ALPHA"]) * a), "fillable": bool(dz.call("fillable", poly))})
	return out


static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		s += p.x * q.y - q.x * p.y
	return s / 2.0
#endregion


#region 手改（只在副本上）
## 改一个点的 danger（编辑器同一夹法 0～2）
static func set_danger(g: MapGraph, id: int, lv: int) -> void:
	g.get_node(id).danger = clampi(lv, 0, 2)
	g.version += 1


## 改一个点的区号，再按编辑器的做法从节点 zone 字段重建区表（出入口重算）
static func set_zone(g: MapGraph, id: int, zone: int) -> void:
	g.get_node(id).zone = maxi(0, zone)
	rebuild_zones(g)


static func rebuild_zones(g: MapGraph) -> void:
	var members := {}
	for id in g.node_ids():
		var z := g.get_node(id).zone
		if z != 0:
			(members.get_or_add(z, [] as Array[int]) as Array[int]).append(id)
	var zs := {}
	for z in members:
		zs[z] = {"node_ids": members[z], "gate_ids": ZoneRules.gate_ids(g, members[z])}
	g.zones = zs
	g.version += 1


## 清区号：每点 zone = 0，区表空（路线里记的区号也清）
static func clear_zones(g: MapGraph) -> void:
	for id in g.node_ids():
		g.get_node(id).zone = 0
	g.zones = {}
	for r in g.routes:
		if r.has("zone_ids"):
			r["zone_ids"] = []
	g.version += 1


## 同几何同连边换编号：点 a、b 互换 id（各自的类型、danger、区号、布局跟着点走），边、出生点、终点、区表成员与出入口、
## 路线（入口、节点、撤离段）、布局附注（枢纽弧的节点、枢纽连接的两端）里的 a、b 一并互换。返回新图
static func swap_ids(g: MapGraph, a: int, b: int) -> MapGraph:
	var m := {a: b, b: a}
	var d: Dictionary = g.to_dict()
	for nd in d["nodes"]:
		nd["id"] = _map(m, int(nd["id"]))
	for ed in d["edges"]:
		ed["from"] = _map(m, int(ed["from"]))
		ed["to"] = _map(m, int(ed["to"]))
	d["entry_ids"] = _map_all(m, d["entry_ids"])
	d["goal_ids"] = _map_all(m, d["goal_ids"])
	for zd in d["zones"]:
		var ids := _map_all(m, zd.get("node_ids", []))
		ids.sort()
		zd["node_ids"] = ids
		var gs := _map_all(m, zd.get("gate_ids", []))
		gs.sort()
		zd["gate_ids"] = gs
	for rd in d["routes"]:
		if rd.has("entry_id"):
			rd["entry_id"] = _map(m, int(rd["entry_id"]))
		for key in ["node_ids", "exit_ids"]:
			if rd.has(key):
				rd[key] = _map_all(m, rd[key])
	var meta: Dictionary = d["layout_meta"]
	for arc in meta.get("pivot_arcs", []):
		arc["node_ids"] = _map_all(m, arc.get("node_ids", []))
	for link in meta.get("pivot_links", []):
		link[0] = _map(m, int(link[0]))
		link[1] = _map(m, int(link[1]))
	return MapGraph.from_dict(d)


static func _map(m: Dictionary, id: int) -> int:
	return int(m.get(id, id))


static func _map_all(m: Dictionary, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append(_map(m, int(id)))
	return out
#endregion


#region 前后对照
## 改前改后逐点映射：[param back] = 改后 id → 改前 id（换编号时用；缺省同号）。→ {changed: [{after, before, fields: {字段: [前, 后]}}], first_bad_before, first_bad_after}
static func diff(before: Array[Dictionary], after: Array[Dictionary], back: Dictionary = {}) -> Dictionary:
	var by := {}
	for r in before:
		by[int(r["id"])] = r
	var changed: Array = []
	for r in after:
		var was: int = int(back.get(int(r["id"]), int(r["id"])))
		if not by.has(was):
			changed.append({"after": int(r["id"]), "before": -1, "fields": {"new": [null, true]}})
			continue
		var o: Dictionary = by[was]
		var f := {}
		for key in ["type", "danger", "zone", "table", "draw", "check", "check_from", "advanced", "bad"]:
			if str(o[key]) != str(r[key]):
				f[key] = [o[key], r[key]]
		if not f.is_empty():
			changed.append({"after": int(r["id"]), "before": was, "fields": f})
	return {"changed": changed, "first_bad_before": first_bad(before), "first_bad_after": first_bad(after)}
#endregion
