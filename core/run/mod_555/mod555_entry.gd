## MOD-555 编辑器入口标记与实际可选出生点：单侧小图（环形 small）上，用编辑器自己的公开改图动作
## （toggle_entry / set_node_type / clear_routes；路线的重复与缺失没有编辑器动作，直接改 graph.routes 并注明）改一份新副本，
## 读编辑器的 validation（阻断 / 建议），再把这张图按预设的路子开局（MapPreset.save → 章节副本的 map_source 改 PRESET → RunState.start），
## 对每个候选点（入口 与 spawn 类型 与 路线写的 entry_id）各开一局新的，调原 pick_spawn，看选点返回、当前位置、入口降级、留下的路线
## 与地图屏挑出生点后加粗的路线下标（ui/game/map_screen.gd 的 _route_index_of_entry 在挑定后的图上取，这里按同一规则自算并另由选前路线推出预期）。
## 「能选」= pick_spawn 成功；「能走」= 站上之后有可走的邻点；「只影响显示」= 类型图标与路线描边（游戏地图不描路线、路线卡隐藏）。
## 编辑器对象由调用方给（测试与工具里实例化），本文件只按方法名调用。只读宿主，临时预设写在 user:// 下用完即删。
class_name Mod555Entry
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALE := "small"
const TMP_DIR := "user://mod555_tmp"

var items: ItemDatabase
var enemies: EnemyDatabase
var sets: SetDatabase
var chapter: ChapterDef


static func content() -> Mod555Entry:
	var c := Mod555Entry.new()
	c.items = ItemDatabase.new()
	c.items.load_dir()
	c.enemies = EnemyDatabase.new()
	c.enemies.load_all()
	c.sets = SetDatabase.new()
	c.sets.load_dir()
	c.chapter = load(CHAPTER)
	return c


static func base_map(sd: int) -> MapGraph:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(SCALE), c.scale_by_id(StringName(SCALE)).rings.x)
	return RingMapGenerator.new().generate(c, sd)


static func copy(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(g.to_dict())


## 路线写的出生点 id（按路线下标）
static func route_entries(g: MapGraph) -> Array:
	var out: Array = []
	for r in g.routes:
		out.append(int(r.get("entry_id", -1)))
	return out


static func spawn_typed(g: MapGraph) -> Array:
	var out: Array = []
	for id in g.node_ids():
		if g.get_node(id).type == &"spawn":
			out.append(id)
	return out


## 候选：入口 与 spawn 类型 与 路线写的 entry_id（还在图上的）
static func candidates(g: MapGraph) -> Array:
	var seen := {}
	for id in g.entry_ids:
		seen[int(id)] = true
	for id in spawn_typed(g):
		seen[int(id)] = true
	for id in route_entries(g):
		if g.has_node(id):
			seen[int(id)] = true
	var out: Array = seen.keys()
	out.sort()
	return out


## 地图屏的规则：第一条 entry_id 等于它的路线的下标，没有就 -1
static func bold_of(g: MapGraph, id: int) -> int:
	for i in g.routes.size():
		if int(g.routes[i].get("entry_id", -1)) == id:
			return i
	return -1


static func _rules(fails: Array) -> Array:
	var out: Array = []
	for f: Dictionary in fails:
		var r := String(f["rule"])
		if not out.has(r):
			out.append(r)
	return out


## 一个候选的预期（只看选前的图）：入口才选得上；选上后入口只剩它，别的入口变 search；路线只留 entry_id 是它的（原顺序）；加粗下标 0 / -1
static func expect(g: MapGraph, id: int) -> Dictionary:
	var ok := g.entry_ids.has(id)
	var kept: Array = []
	var demoted: Array = []
	if ok:
		for r in g.routes:
			if int(r.get("entry_id", -1)) == id:
				kept.append(id)
		for e in g.entry_ids:
			if int(e) != id:
				demoted.append(int(e))
	return {"ok": ok, "kept": kept, "demoted": demoted, "bold": (0 if not kept.is_empty() else -1) if ok else -1,
		"hover": bold_of(g, id)}


## 按预设的路子开一局：存临时预设、章节副本改 PRESET、RunState.start；阻断（validate_common 不过）不开局
func start_run(g: MapGraph, tag: String, sd: int) -> RunState:
	var path := "%s/%s.json" % [TMP_DIR, tag]
	if MapPreset.save(g, path) != OK:
		return null
	var ch: ChapterDef = chapter.duplicate()
	var ms: MapSource = chapter.map_source.duplicate()
	ms.mode = MapSource.Mode.PRESET
	ms.preset_path = path
	ch.map_source = ms
	var run := RunState.start(ch, sd, items, enemies, sets)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return run


## 一个候选：新开一局（同一张图），调原 pick_spawn
func try_pick(g: MapGraph, id: int, sd: int) -> Dictionary:
	var run := start_run(g, "c%d" % id, sd)
	if run == null:
		return {"started": false}
	var before_type := String(run.map.get_node(id).type) if run.map.has_node(id) else ""
	var entries0: Array = []
	for e in run.map.entry_ids:
		entries0.append(int(e))
	var types0 := {}
	for e in entries0:
		types0[e] = String(run.map.get_node(e).type)
	var ok := run.pick_spawn(id)
	var demoted := {}
	for e in entries0:
		if e != id:
			demoted[e] = String(run.map.get_node(e).type)
	var kept: Array = route_entries(run.map)
	var moves: Array = run.travel.available_moves() if ok else []
	return {"started": true, "ok": ok, "phase": run.phase, "current": run.travel.current_id if ok else -1,
		"type_at_start": before_type, "entries_after": Array(run.map.entry_ids).duplicate(), "demoted": demoted,
		"kept": kept, "bold": bold_of(run.map, id) if ok else -1, "moves": moves.size(),
		"start_types": types0, "pending_battle": ok and not run.events.pending_battle.is_empty(), "content": (run.map.get_node(id).content.keys() if ok else []) as Array}


## 一个情形：编辑器装上新副本 → 依次做动作 → 读校验 → 每个候选新开一局
func run_scene(ed: Object, base: MapGraph, sc: Dictionary, sd: int) -> Dictionary:
	var g := copy(base)
	ed.call("_set_graph", g)
	var ops: Array = sc["ops"]
	for op: Array in ops:
		match String(op[0]):
			"toggle":
				ed.call("toggle_entry", int(op[1]))
			"type":
				ed.call("set_node_type", int(op[1]), StringName(op[2]))
			"clear_routes":
				ed.call("clear_routes")
			"dup_route":
				# 没有编辑器动作：直接在图上复制一条路线
				g.routes.append((g.routes[int(op[1])] as Dictionary).duplicate(true))
			"route_to":
				# 没有编辑器动作：直接把一条路线写的 entry_id 改成别的点
				(g.routes[int(op[1])] as Dictionary)["entry_id"] = int(op[2])
			"drop_route":
				g.routes.remove_at(int(op[1]))
	var gg: MapGraph = ed.call("graph")
	var val: Dictionary = ed.call("validation")
	var blocking: MapValidation = val["blocking"]
	var advisory: Array = val["advisory"]
	var row := {"name": sc["name"], "note": sc["note"], "same_graph": gg == g,
		"entries": Array(g.entry_ids).duplicate(), "spawn": spawn_typed(g), "routes": route_entries(g),
		"blocking": _rules(blocking.failures), "advisory": _rules(advisory),
		"spawn_msgs": advisory.filter(func(f: Dictionary) -> bool: return String(f["rule"]) == "spawn").map(func(f: Dictionary) -> String: return String(f["message"])),
		"picks": [], "bad": []}
	var changed := {}
	for id in g.node_ids():
		var t0 := String(base.get_node(id).type)
		var t1 := String(g.get_node(id).type)
		if t0 != t1:
			changed[id] = "%s>%s" % [t0, t1]
	row["changed"] = changed
	var types := {}
	for id in candidates(g):
		types[id] = String(g.get_node(id).type)
	row["types"] = types
	if not blocking.ok():
		row["started"] = false
		return row
	row["started"] = true
	for id: int in candidates(g):
		var want := expect(g, id)
		var got := try_pick(g, id, sd)
		var p := {"id": id, "want": want, "got": got}
		if not bool(got["started"]):
			row["bad"].append("%d 开不了局" % id)
		else:
			if bool(got["ok"]) != bool(want["ok"]):
				row["bad"].append("%d 选点返回不符" % id)
			if bool(got["ok"]):
				if int(got["current"]) != id:
					row["bad"].append("%d 当前位置 %d" % [id, int(got["current"])])
				if str(got["kept"]) != str(want["kept"]):
					row["bad"].append("%d 留下的路线 %s / 预期 %s" % [id, str(got["kept"]), str(want["kept"])])
				if int(got["bold"]) != int(want["bold"]):
					row["bad"].append("%d 加粗下标 %d / 预期 %d" % [id, int(got["bold"]), int(want["bold"])])
				if str(got["entries_after"]) != str([id]):
					row["bad"].append("%d 挑定后入口 %s" % [id, str(got["entries_after"])])
				var dk: Array = (got["demoted"] as Dictionary).keys()
				dk.sort()
				if str(dk) != str(want["demoted"]):
					row["bad"].append("%d 降级的入口不符" % id)
				for k in got["demoted"]:
					if String(got["demoted"][k]) != "search":
						row["bad"].append("%d 降级后 %d 是 %s" % [id, k, got["demoted"][k]])
		row["picks"].append(p)
	return row


## 情形表：按基图挑点。e0 / e1 = 前两个入口；x / y = 不是入口、不在路线上、离入口最远处的普通点
static func scenes(base: MapGraph) -> Array:
	var e0: int = base.entry_ids[0]
	var e1: int = base.entry_ids[1] if base.entry_ids.size() > 1 else e0
	var plain: Array = []
	for id in base.node_ids():
		var n := base.get_node(id)
		if base.entry_ids.has(id) or base.goal_ids.has(id) or n.type == &"spawn" or n.type == &"extract" or int(n.layout.get("ring", 0)) == 0:
			continue
		plain.append(id)
	var x: int = plain[0]
	var y: int = plain[1]
	var r0 := route_entries(base).find(e0)
	var all_off: Array = []
	for e in base.entry_ids:
		all_off.append(["toggle", int(e)])
	var tx := String(base.get_node(x).type)
	return [
		{"name": "正常生成图", "note": "不改", "ops": []},
		{"name": "只改类型·入口改走", "note": "入口 %d 的类型改 battle" % e0, "ops": [["type", e0, "battle"]]},
		{"name": "只改类型·普通点改 spawn", "note": "%d（%s）改 spawn，不切标记" % [x, tx], "ops": [["type", x, "spawn"]]},
		{"name": "只切标记·加入口", "note": "%d（%s）切成入口" % [x, tx], "ops": [["toggle", x]]},
		{"name": "只切标记·撤一个入口", "note": "入口 %d 撤掉" % e1, "ops": [["toggle", e1]]},
		{"name": "反复切换·普通点", "note": "%d（%s）切两次" % [x, tx], "ops": [["toggle", x], ["toggle", x]]},
		{"name": "反复切换·入口", "note": "入口 %d 切两次" % e0, "ops": [["toggle", e0], ["toggle", e0]]},
		{"name": "标为入口后改型", "note": "%d 切成入口，再改 shop" % y, "ops": [["toggle", y], ["type", y, "shop"]]},
		{"name": "引用非入口的旧路线", "note": "入口 %d 的路线（下标 %d）entry_id 改成普通点 %d（直接改 routes）" % [e0, r0, x], "ops": [["route_to", r0, x]]},
		{"name": "重复路线", "note": "入口 %d 的路线（下标 %d）再复制一条（直接改 routes）" % [e0, r0], "ops": [["dup_route", r0]]},
		{"name": "缺失路线", "note": "入口 %d 的路线删掉（直接改 routes）" % e0, "ops": [["drop_route", r0]]},
		{"name": "清空路线标注", "note": "编辑器 clear_routes", "ops": [["clear_routes"]]},
		{"name": "撤掉全部入口", "note": "每个入口各切一次", "ops": all_off},
	]


static func look(c: Mod555Config) -> Dictionary:
	if c.why() != "":
		return {"shown": false, "why": c.why()}
	return {"shown": true}
