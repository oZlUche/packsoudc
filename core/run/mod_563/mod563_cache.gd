## MOD-563：已显示地图的区块（_zones）与岔路口（_junctions）缓存，在连续校验、改边、改区、换图与镜头变化后是否跟着刷新。
## 视图与编辑器由测试 / 工具建好传进来，这里只按方法名驱动、读字段；每步之后用一个新建视图（同尺寸、同镜头、同一张图）独立重算作参照。
## 只读宿主，不改显示。
class_name Mod563Cache
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const EPS := 0.01

## () -> 视图（已挂进场景树）。参照视图每步新建一个，用完 queue_free
var factory: Callable
## 编辑器实例（含 _view）；只跑独立视图的情形可以为 null
var editor: Object = null
## 本轮见过的图对象，按出现先后编号（输出里不写实例 id）
var _graphs: Array = []


static func look(cfg: Mod563Config) -> Dictionary:
	return {"why": cfg.why()}


## 章节原图：free_mode 的 map_source 按根种子解析（与开局同一入口）
static func original(sd: int) -> MapGraph:
	return (load(CHAPTER) as Resource).get("map_source").resolve(sd)


static func copy(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(g.to_dict())


## 去掉全部高危区（节点 zone 归零、graph.zones 清空）：区块改按节点 danger 分组
static func without_zones(g: MapGraph) -> MapGraph:
	var c := copy(g)
	for id in c.node_ids():
		c.get_node(id).zone = 0
	c.zones = {}
	return c


#region 读视图
static func _gr(view: Object) -> MapGraph:
	return view.get("graph") as MapGraph


## 调用前：两份缓存的键是否还对得上（对得上 = 这次画会直接用旧结果）
static func key_hit(view: Object) -> Dictionary:
	var g := _gr(view)
	var key := [g, g.version, view.get("zoom"), view.get("pan"), view.call("canvas_rect"), view.get("size")]
	return {
		"zone": key == (view.get("_zone_key") as Array),
		"junction": view.get("_junction_graph") == g and int(view.get("_junction_version")) == g.version,
	}


## 照 _draw 的取法拿区块与路口（会在键变了时刷新缓存，和画一帧一样）
static func capture(view: Object) -> Dictionary:
	var g := _gr(view)
	var hit := key_hit(view)
	var before_z: Variant = view.get("_zone_cache")
	var before_j: Variant = view.get("_junction_cache")
	var pos: Dictionary = view.call("positions")
	var rect: Rect2 = view.call("canvas_rect")
	var z: Array = view.call("_zones", pos, rect)
	var j: Dictionary = view.call("_junctions")
	var screen := {}
	for id in pos:
		screen[id] = view.call("to_screen", pos[id])
	return {
		"graph": g, "ver": g.version, "zoom": float(view.get("zoom")), "pan": view.get("pan") as Vector2, "size": view.get("size") as Vector2,
		"hit": hit, "zone_new": not is_same(z, before_z), "junction_new": not is_same(j, before_j),
		"zones": norm_zones(z, screen), "junc": norm_junc(j, screen),
	}


## 区块：成员排序、外缘点、成员屏幕落点在不在自己这块里
static func norm_zones(z: Array, screen: Dictionary) -> Array:
	var out: Array = []
	for s: Dictionary in z:
		var ids: Array = Array(s["ids"]).map(func(x: Variant) -> int: return int(x))
		ids.sort()
		var poly: PackedVector2Array = s["poly"]
		var inside := 0
		var gone := 0
		for id in ids:
			if not screen.has(id):
				gone += 1
			elif Geometry2D.is_point_in_polygon(screen[id], poly):
				inside += 1
		out.append({"ids": ids, "level": int(s["level"]), "poly": poly, "inside": inside, "gone": gone})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["ids"]) < str(b["ids"]))
	return out


## 路口：四岔、三岔成员与中心的屏幕落点（中心按当前位置现算）
static func norm_junc(j: Dictionary, screen: Dictionary) -> Dictionary:
	var out := {"quads": [], "tris": [], "centers": []}
	for k in ["quads", "tris"]:
		for clique: Array in j[k]:
			var ids: Array = clique.map(func(x: Variant) -> int: return int(x))
			ids.sort()
			(out[k] as Array).append(ids)
			var c := Vector2.ZERO
			var n := 0
			for id in ids:
				if screen.has(id):
					c += screen[id]
					n += 1
			(out["centers"] as Array).append(c / maxi(n, 1))
		(out[k] as Array).sort_custom(func(a: Array, b: Array) -> bool: return str(a) < str(b))
	return out


static func members(zn: Array) -> Array:
	return zn.map(func(s: Dictionary) -> String: return "L%d:%s" % [int(s["level"]), str(s["ids"])])


static func junc_sets(jn: Dictionary) -> Array:
	return [jn["quads"], jn["tris"]]


## 外缘点逐点最大差；块数或点数不同 = -1
static func geom_gap(a: Array, b: Array) -> float:
	if a.size() != b.size():
		return -1.0
	var worst := 0.0
	for i in a.size():
		var pa: PackedVector2Array = a[i]["poly"]
		var pb: PackedVector2Array = b[i]["poly"]
		if pa.size() != pb.size():
			return -1.0
		for k in pa.size():
			worst = maxf(worst, pa[k].distance_to(pb[k]))
	return worst


static func compare(cap: Dictionary, ref: Dictionary) -> Dictionary:
	var ma := members(cap["zones"])
	var mb := members(ref["zones"])
	var gap := geom_gap(cap["zones"], ref["zones"])
	var in_a := 0
	var in_b := 0
	for s: Dictionary in cap["zones"]:
		in_a += int(s["inside"])
	for s: Dictionary in ref["zones"]:
		in_b += int(s["inside"])
	return {
		"zone_same": ma == mb and gap >= 0.0 and gap <= EPS,
		"members_same": ma == mb, "gap": gap,
		"only_cache": ma.filter(func(x: String) -> bool: return not mb.has(x)),
		"only_fresh": mb.filter(func(x: String) -> bool: return not ma.has(x)),
		"inside": [in_a, in_b],
		"junction_same": junc_sets(cap["junc"]) == junc_sets(ref["junc"]),
		"centers_same": cap["junc"]["centers"] == ref["junc"]["centers"],
	}
#endregion


#region 参照
## 新建视图：同尺寸、同内边距、同一张图，再把缩放与平移拨成一样，独立算一遍
func fresh(view: Object) -> Dictionary:
	var ref: Object = factory.call()
	ref.set("size", view.get("size"))
	ref.set("content_inset", view.get("content_inset"))
	ref.set("graph", view.get("graph"))
	ref.set("zoom", view.get("zoom"))
	ref.set("pan", view.get("pan"))
	var c := capture(ref)
	ref.call("queue_free")
	return c


func gid(g: MapGraph) -> int:
	var i := _graphs.find(g)
	if i < 0:
		_graphs.append(g)
		i = _graphs.size() - 1
	return i + 1
#endregion


#region 操作
## 执行一步，返回说明。edit 系列走编辑器的真实动作（改完自带重画与校验）
func apply(op: Array, view: Object) -> String:
	var g := _gr(view)
	match String(op[0]):
		"show":
			return "显示"
		"warm":
			for i in int(op[1]):
				view.call("_zones", view.call("positions"), view.call("canvas_rect"))
				view.call("_junctions")
			return "重复画 %d 次" % int(op[1])
		"validate_common":
			var v := MapValidation.new()
			MapGenerator.validate_common(g, v)
			return "通用校验（%s）" % ("过" if v.ok() else "不过")
		"validate_layout":
			var v := MapValidation.new()
			var checker: MapGenerator = MapGeneratorRegistry.create(g.layout_kind)
			checker.validate(g, v)
			return "形态校验 %s（%s）" % [g.layout_kind, "过" if v.ok() else "不过"]
		"validate_editor":
			var r: Dictionary = editor.call("validation")
			return "编辑器校验（阻断 %d、建议 %d）" % [(r["blocking"] as MapValidation).failures.size(), (r["advisory"] as Array).size()]
		"zoom":
			view.call("zoom_at", (view.get("size") as Vector2) / 2.0, float(op[1]))
			return "缩放 ×%s" % str(op[1])
		"pan":
			view.set("pan", (view.get("pan") as Vector2) + (op[1] as Vector2))
			return "平移 %s" % str(op[1])
		"resize":
			view.set("size", op[1])
			return "改尺寸 %s" % str(op[1])
		"edge":
			var on: bool = editor.call("toggle_edge", int(op[1]), int(op[2]))
			return "%s %d-%d" % ["连边" if on else "断边", int(op[1]), int(op[2])]
		"portal":
			editor.set("portal_mode", true)
			editor.call("toggle_edge", int(op[1]), int(op[2]))
			editor.set("portal_mode", false)
			return "连传送 %d-%d" % [int(op[1]), int(op[2])]
		"zone":
			var was := g.get_node(int(op[1])).zone
			editor.call("set_node_zone", int(op[1]), int(op[2]))
			return "点 %d 改区 %d→%d" % [int(op[1]), was, int(op[2])]
		"danger":
			var was := g.get_node(int(op[1])).danger
			editor.call("set_node_danger", int(op[1]), int(op[2]))
			return "点 %d 危险 %d→%d" % [int(op[1]), was, int(op[2])]
		"delete":
			editor.call("delete_node", int(op[1]))
			return "删点 %d" % int(op[1])
		"swap":
			var to: MapGraph = op[1]
			if editor != null and editor.get("_view") == view:
				editor.call("_set_graph", to)
			else:
				view.set("graph", to)
			return "换图 → 图%d（版本 %d）" % [gid(to), to.version]
		"raw_portal_kind":
			var e := g.edge_between(int(op[1]), int(op[2]))
			if e == null:
				e = g.edge_between(int(op[2]), int(op[1]))
			e.kind = MapEdge.PORTAL
			return "直接把 %d-%d 的 kind 写成传送（无界面入口）" % [int(op[1]), int(op[2])]
	return "未知操作"
#endregion


#region 情形
## 状态（第 0 步记首次计算）：命中 / 仅缓存重算 / 镜头重算 / 换图重算 / 拓扑改变 / 旧图未刷新
static func state(same: bool, hit: bool, topo: bool, cam: bool, swapped: bool) -> String:
	if not same:
		return "旧图未刷新"
	if hit:
		return "命中"
	if topo:
		return "拓扑改变"
	if swapped:
		return "换图重算"
	if cam:
		return "镜头重算"
	return "仅缓存重算"


## sc = {name, note, host: "view"|"editor", graph, ops: [[op, ...]]}
func run_scene(sc: Dictionary) -> Dictionary:
	var host := String(sc.get("host", "view"))
	var view: Object
	if host == "editor":
		view = editor.get("_view")
		editor.call("_set_graph", sc["graph"])
	else:
		view = factory.call()
		view.set("size", Vector2(1280, 800))
		view.set("graph", sc["graph"])
	gid(sc["graph"])
	var ops: Array = [["show"]]
	ops.append_array(sc["ops"])
	var rows: Array = []
	var prev_ref: Dictionary = {}
	var prev_cap: Dictionary = {}
	var first := -1
	for i in ops.size():
		var ver0 := _gr(view).version
		var g0 := _gr(view)
		var note := apply(ops[i], view)
		var cap := capture(view)
		var ref := fresh(view)
		var cmp := compare(cap, ref)
		var topo: bool = not prev_ref.is_empty() and (members(prev_ref["zones"]) != members(ref["zones"]) or junc_sets(prev_ref["junc"]) != junc_sets(ref["junc"]))
		var topo_j: bool = not prev_ref.is_empty() and junc_sets(prev_ref["junc"]) != junc_sets(ref["junc"])
		var cam: bool = not prev_cap.is_empty() and (prev_cap["zoom"] != cap["zoom"] or prev_cap["pan"] != cap["pan"] or prev_cap["size"] != cap["size"])
		var swapped := g0 != _gr(view)
		var hit: Dictionary = cap["hit"]
		var row := {
			"i": i, "op": note, "graph": gid(_gr(view)), "ver": [ver0, _gr(view).version],
			"zoom": cap["zoom"], "pan": cap["pan"], "hit": hit,
			"zone": state(bool(cmp["zone_same"]), bool(hit["zone"]), topo, cam, swapped) if i > 0 else ("首次计算" if bool(cmp["zone_same"]) else "旧图未刷新"),
			"junction": state(bool(cmp["junction_same"]), bool(hit["junction"]), topo_j, false, swapped) if i > 0 else ("首次计算" if bool(cmp["junction_same"]) else "旧图未刷新"),
			"zones": (cap["zones"] as Array).size(), "fresh_zones": (ref["zones"] as Array).size(),
			"junctions": [(cap["junc"]["quads"] as Array).size(), (cap["junc"]["tris"] as Array).size()],
			"cmp": cmp,
		}
		rows.append(row)
		if first < 0 and (row["zone"] == "旧图未刷新" or row["junction"] == "旧图未刷新"):
			first = i
		prev_ref = ref
		prev_cap = cap
	if host != "editor":
		view.call("queue_free")
	var around: Array = []
	if first >= 0:
		for k in range(maxi(0, first - 2), mini(rows.size(), first + 3)):
			around.append(rows[k]["op"])
	var hits: Array = []
	for r: Dictionary in rows:
		if r["zone"] == "命中" and r["junction"] == "命中":
			hits.append(int(r["i"]))
	var stale: Array = []
	for r: Dictionary in rows:
		if r["zone"] == "旧图未刷新" or r["junction"] == "旧图未刷新":
			stale.append(int(r["i"]))
	return {"name": sc["name"], "note": sc.get("note", ""), "host": host, "rows": rows, "first": first, "around": around, "hits": hits, "stale": stale}


## 从图上挑可用的点：一个高危区成员 m（区 z1）、另一个区号 z2、一个三岔路口、两对相距最远的非邻点（连传送用）
static func picks(g: MapGraph) -> Dictionary:
	var zids: Array = g.zones.keys()
	zids.sort()
	var z1 := int(zids[0]) if not zids.is_empty() else 0
	var z2 := int(zids[1]) if zids.size() > 1 else z1 + 1
	var m := -1
	if not zids.is_empty():
		var mem: Array = g.zones[z1].get("node_ids", [])
		m = int(mem[0]) if not mem.is_empty() else -1
	var tri: Array = []
	var j := MapJunctions.find(g)
	if not (j["tris"] as Array).is_empty():
		tri = (j["tris"] as Array)[0]
	var plain := -1
	for id in g.node_ids():
		if g.get_node(id).zone == 0 and g.get_node(id).danger == 0 and not g.entry_ids.has(id) and not g.goal_ids.has(id):
			plain = id
			break
	var ids := g.node_ids()
	ids.sort()
	var far: Array = []
	var used := {}
	for a in ids:
		if far.size() >= 2:
			break
		if used.has(a):
			continue
		var dist := MapNavigator.distance_map(g, a)
		var best := -1
		var best_d := -1
		for b in ids:
			if b == a or used.has(b) or not dist.has(b):
				continue
			if int(dist[b]) > best_d:
				best_d = int(dist[b])
				best = b
		if best >= 0 and best_d >= 3:
			far.append([a, best])
			used[a] = true
			used[best] = true
	return {"z1": z1, "z2": z2, "m": m, "tri": tri, "plain": plain, "far": far}


static func scenes(sd: int, other_sd: int) -> Array:
	var base := original(sd)
	var p := picks(base)
	var tri: Array = p["tri"]
	var far: Array = p["far"]
	var m := int(p["m"])
	var out: Array = []
	out.append({"name": "章节原图·连续校验", "host": "view", "graph": original(sd),
		"note": "free_mode 根种子 %d 原图（无传送），通用与形态校验交替" % sd,
		"ops": [["warm", 5], ["validate_common"], ["validate_layout"], ["validate_common"], ["validate_layout"], ["zoom", 1.25], ["validate_layout"]]})
	out.append({"name": "手绘副本含传送·连续校验", "host": "editor", "graph": copy(base),
		"note": "原图副本载入编辑器，连两条传送后反复校验",
		"ops": [["portal", far[0][0], far[0][1]], ["portal", far[1][0], far[1][1]], ["validate_editor"], ["validate_editor"], ["validate_editor"], ["zoom", 1.2], ["validate_editor"]]})
	var same := copy(base)
	var other := original(other_sd)
	var a := original(sd)
	same.version = a.version
	other.version = a.version
	out.append({"name": "同版本不同图", "host": "view", "graph": a,
		"note": "同内容副本与种子 %d 的另一张图都把版本拨成与原图相同（%d），依次换上再换回" % [other_sd, a.version],
		"ops": [["swap", same], ["swap", other], ["swap", a]]})
	out.append({"name": "预热后重复校验", "host": "editor", "graph": copy(base),
		"note": "无传送副本，先画 30 次、缩放平移再画 10 次，之后连续校验 4 次",
		"ops": [["warm", 30], ["zoom", 1.3], ["pan", Vector2(40, -25)], ["warm", 10], ["validate_editor"], ["validate_editor"], ["validate_editor"], ["validate_editor"]]})
	out.append({"name": "缩放平移", "host": "view", "graph": original(sd),
		"note": "原图上放大、缩小、平移、改尺寸再还原",
		"ops": [["zoom", 1.5], ["zoom", 0.8], ["pan", Vector2(60, 30)], ["pan", Vector2(-60, -30)], ["resize", Vector2(1024, 700)], ["resize", Vector2(1280, 800)]]})
	out.append({"name": "改边", "host": "editor", "graph": copy(base),
		"note": "断开三岔路口 %s 的一条边再连回" % str(tri),
		"ops": [["edge", tri[0], tri[1]], ["edge", tri[0], tri[1]], ["validate_editor"]]})
	out.append({"name": "改区不改边", "host": "editor", "graph": copy(base),
		"note": "点 %d 从区 %d 改到区 %d，校验、重画、平移 1 像素；再改回、缩放" % [m, int(p["z1"]), int(p["z2"])],
		"ops": [["zone", m, p["z2"]], ["validate_editor"], ["warm", 3], ["pan", Vector2(1, 0)], ["zone", m, p["z1"]], ["validate_editor"], ["zoom", 1.1]]})
	out.append({"name": "改危险等级（无区图）", "host": "editor", "graph": without_zones(base),
		"note": "去掉全部高危区（按 danger 分组），普通点 %d 改高危、校验、缩放；再改回、平移 1 像素" % int(p["plain"]),
		"ops": [["danger", p["plain"], 2], ["validate_editor"], ["zoom", 1.1], ["danger", p["plain"], 0], ["pan", Vector2(0, 1)]]})
	out.append({"name": "删区内点", "host": "editor", "graph": copy(base),
		"note": "删掉区 %d 的成员 %d" % [int(p["z1"]), m],
		"ops": [["delete", m], ["validate_editor"]]})
	out.append({"name": "直接改边类型", "host": "editor", "graph": copy(base),
		"note": "不经编辑器把路口边 %d-%d 的 kind 写成传送，重画后再校验" % [int(tri[0]), int(tri[1])],
		"ops": [["raw_portal_kind", tri[0], tri[1]], ["warm", 2], ["validate_editor"]]})
	return out
#endregion
