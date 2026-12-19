## MOD-616 真实游戏屏的驱动：自由模式、进阶九、种子 7，关猎手。从出生点挑一条按侵蚀带深浅交替的路（中间点标走过、侵蚀档拨到指定层 = 布置），
## 背包放能被侵蚀的道具并预置层数（布置），地图屏真实悬停（中英，原浮窗）与点击连走（walk_to / _walk_next），
## 对照本卡逐步判毁（Mod616Loss）与前缀最高档估算；逐个信号记道具侵蚀与损毁、存档与随机流。
## 界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod616Run
extends RefCounted

const KEY := "mod616"
const CHAPTER := &"free_mode"
const DIFFICULTY := &"ascension_9"
const SEED := 7
## 回头走过不会开屏的类型
const PLAIN := [&"battle", &"search", &"junction", &"event", &"random", &"resource", &"rest", &"elite", &"altar"]

const HOST_POINTS := [
	{"at": "core/run/action_preview.gd _preview / lines", "use": "悬停：整条路逐步算侵蚀，ITEM_LAYER 取各落脚点的最高（0 / 1 / 2），只说「进入后随机侵蚀一件随身道具」，不看身上有没有、不说毁"},
	{"at": "core/run/map_travel.gd apply", "use": "扣行动 → 侵蚀推进 → 途经点与目的地 settle(entered = 真)"},
	{"at": "core/run/erosion/erosion_field.gd settle", "use": "被侵蚀的点才结算；深度 = eroded_bands − 点的侵蚀带；随机数走 erosion 流"},
	{"at": "core/run/erosion/effects/erode_item_layer.gd apply", "use": "进阶九：深度 ≥ 2、走进来才算；合格道具等权挑一件 +1 层，到上限 destroy_item（移出背包）"},
	{"at": "core/run/erosion/item_erosion.gd", "use": "层数与上限记在实例 state；包、钉住、签名 / 券 / 纪念 / 信物 / 委托物不算"},
	{"at": "ui/game/map_screen.gd _on_node_hovered / preview_path / walk_to / _walk_next", "use": "悬停浮窗；点击连走逐步 step_to，停下就清余路"},
	{"at": "save / load", "use": "Mod616Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var notes: Array[String] = []
var line: Array[int] = []
var _fades_before := true
var _log: Array = []


static func save(cfg: Mod616Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod616Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod616Config.from({})
	return Mod616Config.from(m["cfg"])


## 开关关 / 写坏：只回原因（原浮窗照常）
static func look(cfg: Mod616Config, r: RunState, path: Array[int]) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var q := Mod616Loss.plan(r, path)
	return {"why": "", "plan": q, "zh": Mod616Loss.line(q, "zh"), "en": Mod616Loss.line(q, "en")}


#region 开局
static func open(make_game: Callable, prefix: String, entry: int) -> Mod616Run:
	var r := Mod616Run.new()
	r.game = make_game.call(prefix)
	r.flow = r.game.get("flow")
	var gs: Object = r.game.get_script()
	r._fades_before = bool(gs.get("fades_allowed"))
	gs.set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
	for gch in r.flow.chapters:
		if gch.grants_unlock != &"":
			r.flow.meta.grant_unlock(gch.grants_unlock)
	for i in range(1, 10):
		r.flow.meta.grant_unlock(StringName("ascension_%d" % i))
	r.flow.next_run_seed = SEED
	r.flow.new_run()
	var setup: Object = r.game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	var avail := r.flow.available_difficulties()
	for i in avail.size():
		if avail[i].id == DIFFICULTY:
			setup.call("choose_difficulty", i)
	var went: bool = setup.call("depart")
	if went and r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
		r.flow.close_briefing()
	r.run = r.flow.run
	if r.run == null:
		return r
	var ms := r.map()
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", entry)
	var lv := LevelModule.of(r.run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.run.set_module_enabled(&"hunters", false)
	r.set_vit(9999)
	r.notes.append("布置：自由模式、进阶九、种子 %d、出生点 %d；关猎手；体力抬到 9999" % [SEED, entry])
	return r


func close() -> void:
	if game != null and is_instance_valid(game):
		game.get_script().set("fades_allowed", _fades_before)
		game.call("queue_free")


func map() -> Object:
	return game.call("base")


func on_map() -> bool:
	return run != null and run.phase == RunState.Phase.ON_MAP


func set_vit(v: int) -> void:
	if run.vitality.maximum < v:
		run.vitality.maximum = v
	run.vitality.current = v
#endregion


#region 布置
func band_of(id: int) -> int:
	return run.map.get_node(id).erosion_band


## 出生点往外 [param n] 步、各步侵蚀带依次是 [param bands]（-1 = 不管）的简单路，只经回头不开屏的点；没有空
func path_bands(bands: Array) -> Array[int]:
	var start := run.travel.current_id
	var found: Array[int] = []
	var stack: Array = [[start]]
	while not stack.is_empty():
		var pth: Array = stack.pop_back()
		var d := pth.size() - 1
		if d == bands.size():
			for i in range(1, pth.size()):
				found.append(int(pth[i]))
			return found
		var moves: Array = MapNavigator.available_moves(run.map, int(pth[pth.size() - 1]))
		moves.sort()
		moves.reverse()
		for nb in moves:
			var it := MapNavigator.resolve_step(run.map, int(pth[pth.size() - 1]), nb)
			if it == null or it.action_cost < 1 or pth.has(nb) or not it.passes_through.is_empty():
				continue
			if not PLAIN.has(NodeEvents.effective_type(run.map.get_node(nb))):
				continue
			var want := int(bands[d])
			if want >= 0 and band_of(nb) != want:
				continue
			stack.append(pth + [nb])
	return found


## 路 [param p]：中间点标走过（终点也标），地图屏连走的路要正好是它；侵蚀档拨到 [param eroded]，下一次推进挪远（布置：走这一段不再推进）
func lay(p: Array[int], eroded: int) -> bool:
	line = p
	if line.is_empty():
		notes.append("没有布得开的路")
		return false
	for id in line:
		run.travel.mark_visited(id)
	var f := run.travel.erosion
	if f == null or f.mechanic == null:
		notes.append("这一局没有侵蚀")
		return false
	f.eroded_bands = mini(eroded, f.max_band)
	f.next_at_action = run.travel.clock.total + 100000
	var walk: Array = map().call("preview_path", line[line.size() - 1])
	notes.append("布置：路 %s（侵蚀带 %s）标走过；侵蚀档拨到 %d（各点深度 %s）；下一次推进挪远；地图连走的路 %s" % [str(line), str(line.map(band_of)), f.eroded_bands,
		str(line.map(func(id: int) -> int: return f.eroded_bands - band_of(id))), "相同" if str(walk) == str(line) else "不同 %s" % str(walk)])
	return str(walk) == str(line)


## 背包放能被侵蚀的普通道具，第 i 件预置 [param preset][i] 层（上限 3）
func arm(preset: Array) -> Array[int]:
	var out: Array[int] = []
	var ids: Array = flow.items.all_ids()
	ids.sort()
	for id in ids:
		if out.size() >= preset.size():
			break
		var def := flow.items.get_def(id)
		if def == null or def.is_bag:
			continue
		var inst := ItemInstance.create(def, 0)
		if not ItemErosion.eligible(inst):
			continue
		var placed := false
		for y in 12:
			for x in 12:
				if not placed and run.board.can_place_item(inst, Vector2i(x, y), 0):
					placed = run.board.place(inst, Vector2i(x, y), 0)
		if placed:
			for i in int(preset[out.size()]):
				ItemErosion.add(inst)
			out.append(inst.uid)
	notes.append("布置：背包放 %d 件能被侵蚀的道具，预置层数 %s（上限 3）" % [out.size(), str(preset)])
	return out


## 背包放一件钉住的道具（不可侵蚀）
func arm_pinned() -> int:
	var ids: Array = flow.items.all_ids()
	ids.sort()
	for id in ids:
		var def := flow.items.get_def(id)
		if def == null or def.is_bag:
			continue
		var inst := ItemInstance.create(def, 0)
		if not ItemErosion.eligible(inst):
			continue
		for y in 12:
			for x in 12:
				if run.board.can_place_item(inst, Vector2i(x, y), 0) and run.board.place(inst, Vector2i(x, y), 0):
					inst.set_pinned(true)
					notes.append("布置：背包放一件钉住的道具（%s，不可侵蚀 %s）" % [String(def.id), str(not ItemErosion.eligible(inst))])
					return inst.uid
	return -1


## 第 [param k] 步体力正好扣光（本步一定扣的累计）
func vit_at(k: int) -> void:
	set_vit(9999)
	var v := int(ActionPreview.of(run, line.slice(0, k) as Array[int])[ActionPreview.VITALITY])
	set_vit(maxi(1, v))
	notes.append("布置：体力摆到 %d（第 %d 步扣光）" % [run.vitality.current, k])
#endregion


#region 读数
func items() -> Dictionary:
	var out := {}
	if run.board != null:
		for inst in run.board.items():
			var it := inst as ItemInstance
			if ItemErosion.eligible(it) or it.is_pinned():
				out[it.uid] = ItemErosion.count(it)
	return out


func snap() -> Dictionary:
	return {"phase": phase_name(int(run.phase)), "at": run.travel.current_id, "clock": run.travel.clock.total, "vit": run.vitality.current,
		"items": items(), "save": RunSave.to_text(run).hash(), "rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else "", "screen": screen_name(int(flow.screen))}


static func phase_name(p: int) -> String:
	for k in RunState.Phase.keys():
		if int(RunState.Phase[k]) == p:
			return String(k)
	return str(p)


static func screen_name(sc: int) -> String:
	for k in GameFlow.Screen.keys():
		if int(GameFlow.Screen[k]) == sc:
			return String(k)
	return str(sc)


## 地图屏真实悬停：浮窗文字（[param lang] 下）
func hover(id: int, lang: String) -> String:
	var keep := UiText.lang
	UiText.lang = lang
	var m := map()
	m.call("_on_node_hovered", id)
	var tip: Object = m.get("_tip")
	var s := String(tip.call("text")) if tip != null and bool(tip.call("is_showing")) else ""
	m.call("_on_node_hovered", -1)
	UiText.lang = keep
	return s
#endregion


#region 一次走
## 悬停（中英）×2 → 本卡判毁 ×2 → 读存档与随机流（不变）→ 点击连走 → 每个落脚点的侵蚀记录
func go(name: String) -> Dictionary:
	var target := line[line.size() - 1]
	var s0 := snap()
	var q := Mod616Loss.plan(run, line)
	var q2 := Mod616Loss.plan(run, line)
	var hz := hover(target, "zh")
	var he := hover(target, "en")
	var hz2 := hover(target, "zh")
	var s0b := snap()
	var op := {"name": name, "path": line.duplicate(), "plan": q, "before": s0, "hover_zh": hz, "hover_en": he, "zh": Mod616Loss.line(q, "zh"), "en": Mod616Loss.line(q, "en"),
		"plan_same": str(q) == str(q2), "hover_same": hz == hz2, "save_same": s0["save"] == s0b["save"], "rng_same": s0["rng"] == s0b["rng"]}
	_log = []
	var cb_e := func(node: MapNode, d: Variant) -> void:
		_log.append({"sig": "erosion", "node": node.id, "items": (d as Dictionary).get("eroded", []) if d is Dictionary else []})
	var cb_d := func(inst: ItemInstance, why: StringName) -> void: _log.append({"sig": "destroyed", "uid": inst.uid, "why": String(why)})
	var cb_s := func(id: int, _why: StringName) -> void: _log.append({"sig": "stepped", "node": id})
	run.travel.erosion.applied.connect(cb_e)
	run.item_destroyed.connect(cb_d)
	run.stepped.connect(cb_s)
	var m := map()
	op["went"] = bool(m.call("walk_to", target))
	var guard := 0
	while bool(m.call("walking")) and guard < 10:
		guard += 1
		m.call("_walk_next")
	run.travel.erosion.applied.disconnect(cb_e)
	run.item_destroyed.disconnect(cb_d)
	run.stepped.disconnect(cb_s)
	op["after"] = snap()
	op["log"] = _log.duplicate()
	return judge(op)


static func judge(op: Dictionary) -> Dictionary:
	var a: Dictionary = op["before"]["items"]
	var b: Dictionary = op["after"]["items"]
	var layers := 0
	var lost := 0
	for u in a:
		if b.has(u):
			layers += int(b[u]) - int(a[u])
		else:
			lost += 1
	var hits := 0
	var steps := 0
	for e: Dictionary in op["log"]:
		if String(e["sig"]) == "erosion":
			hits += (e["items"] as Array).size()
		elif String(e["sig"]) == "stepped":
			steps += 1
	op["layers"] = layers
	op["lost"] = lost
	op["hits"] = hits
	op["steps"] = steps
	var q: Dictionary = op["plan"]
	var v := String(q["verdict"])
	## 道具层数总和是能吃下的侵蚀次数上限（毁掉的移出，没道具了侵蚀落空）
	var cap := 0
	for l in q["lefts"]:
		cap += int(l)
	op["cap"] = cap
	op["hits_ok"] = hits == mini(int(q["sure"]), cap) or (int(q["maybe"]) > 0 and hits >= mini(int(q["sure"]), cap) and hits <= mini(int(q["sure"]) + int(q["maybe"]), cap))
	op["verdict_ok"] = (lost == 0 or v in [Mod616Loss.MAYBE, Mod616Loss.SURE]) and (lost > 0 or v != Mod616Loss.SURE)
	op["stop_ok"] = steps == int(q["stop"]) and int(op["after"]["at"]) == int((op["path"] as Array)[int(q["stop"]) - 1])
	return op
#endregion
