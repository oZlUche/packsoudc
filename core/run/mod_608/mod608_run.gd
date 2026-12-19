## MOD-608 真实游戏屏的驱动：自由模式、进阶九、种子 7，关猎手。从指定出生点往外一条路（中间点标走过 = 布置），侵蚀推到满档，
## 背包放可被侵蚀的道具；三类限制各自摆到第几步到线：体力按逐段预告摆、倒计时按时钟摆（布置：把已用行动拨到让第 k 步扣完归零）、
## 重进节点给某个点挂「先回地图」（布置）或路上本来就有走过的商店。
## 玩家同一入口：地图屏悬停（_on_node_hovered → 浮窗）与点击连走（walk_to / _walk_next）。逐个信号记 phase、屏、位置、体力、时钟、倒计时、道具侵蚀。
## 界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod608Run
extends RefCounted

const KEY := "mod608"
const CHAPTER := &"free_mode"
const DIFFICULTY := &"ascension_9"
const SEED := 7
## 回头走过不会开屏的类型（重进由布置另挂）
const PLAIN := [&"battle", &"search", &"junction", &"event", &"random", &"resource", &"rest", &"elite", &"altar"]

const HOST_POINTS := [
	{"at": "ui/game/map_screen.gd _update_tooltip / preview_path / walk_path", "use": "悬停：ActionPreview.lines(ActionPreview.of(run, 整条连走路))，不截断"},
	{"at": "ui/game/map_screen.gd walk_to / _walk_next / step", "use": "点击连走：逐步 flow.step_to；不在地图屏、阶段不是 ON_MAP 就清掉余路"},
	{"at": "core/run/run_state.gd step_to / _after_move / _arrived_again", "use": "旅程走完 → 回到走过的点：先回地图的点再弹、商店再开、精英宝箱 → stepped"},
	{"at": "core/run/map_travel.gd apply", "use": "扣行动 → 侵蚀推进 → 途经点与目的地侵蚀结算（体力见底 = 战败）→ 进点"},
	{"at": "core/run/modules/countdown_module.gd _on_stepped", "use": "仍在地图上、剩余 ≤ 0 → fail(time_out)"},
	{"at": "core/run/action_preview.gd of / lines", "use": "前缀逐段与这一段预告；中英由 UiText.lang 决定"},
	{"at": "save / load", "use": "Mod608Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var notes: Array[String] = []
var line: Array[int] = []
var _fades_before := true
var _log: Array = []


static func save(cfg: Mod608Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod608Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod608Config.from({})
	return Mod608Config.from(m["cfg"])


## 开关关 / 写坏：不算明细（原浮窗照常）
static func look(cfg: Mod608Config, r: RunState, path: Array[int]) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var q := Mod608Stops.plan(r, path)
	return {"why": "", "plan": q, "zh": Mod608Text.segment(q, "zh"), "en": Mod608Text.segment(q, "en")}


#region 开局
static func open(make_game: Callable, prefix: String, entry: int) -> Mod608Run:
	var r := Mod608Run.new()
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
	r.notes.append("布置：自由模式、进阶九、种子 %d、出生点 %d；关猎手" % [SEED, entry])
	return r


func close() -> void:
	if game != null and is_instance_valid(game):
		game.get_script().set("fades_allowed", _fades_before)
		game.call("queue_free")


func map() -> Object:
	return game.call("base")


func on_map() -> bool:
	return run != null and run.phase == RunState.Phase.ON_MAP
#endregion


#region 布置
## 出生点往外 n 步、只经回头不开屏的点（不含脚下）
func plain_line(n: int) -> Array[int]:
	var start := run.travel.current_id
	var prev := {start: -1}
	var depth := {start: 0}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if int(depth[at]) == n:
			var out: Array[int] = []
			var b := at
			while b != start:
				out.push_front(b)
				b = int(prev[b])
			return out
		for nb in MapNavigator.available_moves(run.map, at):
			var it := MapNavigator.resolve_step(run.map, at, nb)
			if it == null or prev.has(nb) or it.action_cost < 1 or not PLAIN.has(NodeEvents.effective_type(run.map.get_node(nb))):
				continue
			prev[nb] = at
			depth[nb] = int(depth[at]) + 1
			queue.append(nb)
	return [] as Array[int]


## 路 [param p]（空 = 往外三步普通路）：除终点外标走过（[param end_visited] 连终点也标），侵蚀推到满档
func lay(p: Array[int] = [] as Array[int], end_visited: bool = true) -> bool:
	line = p if not p.is_empty() else plain_line(3)
	if line.size() < 2:
		notes.append("没有布得开的路")
		return false
	for i in line.size():
		if i < line.size() - 1 or end_visited:
			run.travel.mark_visited(line[i])
	var f := run.travel.erosion
	if f == null or f.mechanic == null:
		notes.append("这一局没有侵蚀")
		return false
	f.eroded_bands = f.max_band
	notes.append("布置：路 %s（类型 %s）标走过%s；侵蚀推到满档 %d" % [str(line), str(line.map(func(id: int) -> String: return String(NodeEvents.effective_type(run.map.get_node(id))))),
		"" if end_visited else "（终点不标）", f.max_band])
	return true


## 背包放 [param n] 件能被侵蚀的普通道具，各预置 [param preset] 层
func arm(n: int, preset: int) -> Array[int]:
	var out: Array[int] = []
	var ids: Array = flow.items.all_ids()
	ids.sort()
	for id in ids:
		if out.size() >= n:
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
			for i in preset:
				ItemErosion.add(inst)
			out.append(inst.uid)
	notes.append("布置：背包放 %d 件可被侵蚀的道具，各预置侵蚀 %d / 3" % [out.size(), preset])
	return out


func set_vit(v: int) -> void:
	if run.vitality.maximum < v:
		run.vitality.maximum = v
	run.vitality.current = v


## 前缀逐段的累计 [体力, 行动]（体力先抬高再看）
func cum() -> Array:
	set_vit(9999)
	var vits: Array[int] = []
	var acts: Array[int] = []
	for k in range(1, line.size() + 1):
		var pre := ActionPreview.of(run, line.slice(0, k) as Array[int])
		vits.append(int(pre[ActionPreview.VITALITY]))
		acts.append(int(pre[ActionPreview.ACTIONS]))
	return [vits, acts]


## 体力摆到第 [param k] 步正好扣光（0 = 不让体力到线：摆到走完还剩 1）
func vit_at(k: int) -> void:
	var c: Array = cum()
	var vits: Array[int] = c[0]
	var v := vits[k - 1] if k > 0 else vits[vits.size() - 1] + 1
	set_vit(maxi(1, v))
	notes.append("布置：每步累计扣体力 %s，体力摆到 %d（%s）" % [str(vits), run.vitality.current, "第 %d 步扣光" % k if k > 0 else "走完还剩"])


## 倒计时摆到第 [param k] 步扣完正好归零（拨已用行动；0 = 拨回 0，不让倒计时到线）。返回摆成没有
func countdown_at(k: int) -> bool:
	var cd := CountdownModule.of(run)
	if cd == null or not cd.has_countdown():
		notes.append("这一局没有倒计时")
		return false
	var c: Array = cum()
	var acts: Array[int] = c[1]
	var lim := cd.limit()
	var t0 := run.travel.clock.total
	if k == 0:
		notes.append("布置：倒计时不拨（剩 %d，整条路扣 %d）" % [cd.left(), cd.spent_at(t0 + acts[acts.size() - 1]) - cd.spent_at(t0)])
		return true
	for t in range(0, lim * 2):
		var before := acts[k - 2] if k >= 2 else 0
		if cd.spent_at(t + acts[k - 1]) >= lim and cd.spent_at(t + before) < lim:
			run.travel.clock.total = t
			notes.append("布置：已用行动拨到 %d（倒计时上限 %d、剩 %d），第 %d 步扣完归零" % [t, lim, cd.left(), k])
			return true
	notes.append("倒计时摆不到第 %d 步" % k)
	return false


## 第 [param k] 步那个点挂上「先回地图」（布置：等于上回在那里选了先回地图）
func revisit_at(k: int) -> void:
	if k <= 0:
		return
	run.map.get_node(line[k - 1]).content["revisit_event"] = true
	notes.append("布置：第 %d 步的点 %d（%s）挂上「先回地图」" % [k, line[k - 1], NodeEvents.effective_type(run.map.get_node(line[k - 1]))])
#endregion


#region 读数
func layers() -> int:
	var n := 0
	if run.board != null:
		for inst in run.board.items():
			n += ItemErosion.count(inst)
	return n


func snap() -> Dictionary:
	var cd := CountdownModule.of(run)
	return {"phase": phase_name(int(run.phase)), "reason": String(run.end_reason), "at": run.travel.current_id, "clock": run.travel.clock.total,
		"spent": cd.spent() if cd != null and cd.has_countdown() else -1, "left": cd.left() if cd != null and cd.has_countdown() else -1,
		"vit": run.vitality.current, "items": run.board.items().size() if run.board != null else 0, "layers": layers(),
		"screen": screen_name(int(flow.screen)), "save": RunSave.to_text(run).hash(), "rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else ""}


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


#region 信号
func _tap() -> Array:
	_log = []
	var cbs := [
		[run.stepped, func(id: int, why: StringName) -> void: _note("stepped", "%d %s" % [id, why])],
		[run.travel.moved, func(it: MoveIntent, first: bool) -> void: _note("moved", "%d→%d%s" % [it.from_id, it.to_id, " 头一回" if first else ""])],
		[run.arrived, func(id: int, first: bool) -> void: _note("arrived", "%d%s" % [id, " 头一回" if first else " 回到"])],
		[run.events.defeated, func(why: StringName) -> void: _note("defeated", String(why))],
		[run.phase_changed, func(p: int, why: StringName) -> void: _note("phase", "%s %s" % [phase_name(p), why])],
		[run.vitality.changed, func(cur: int, _mx: int, d: int, why: StringName) -> void: _note("vitality", "%+d → %d %s" % [d, cur, why])],
		[flow.screen_changed, func(sc: int, _p: Dictionary) -> void: _note("screen", screen_name(sc))],
	]
	if run.travel.erosion != null:
		cbs.append([run.travel.erosion.applied, func(node: MapNode, _d: Variant) -> void: _note("erosion", "点 %d" % node.id)])
	for c in cbs:
		(c[0] as Signal).connect(c[1])
	return cbs


func _untap(cbs: Array) -> void:
	for c in cbs:
		if (c[0] as Signal).is_connected(c[1]):
			(c[0] as Signal).disconnect(c[1])


func _note(sig: String, what: String) -> void:
	var cd := CountdownModule.of(run)
	_log.append({"sig": sig, "what": what, "phase": phase_name(int(run.phase)), "at": run.travel.current_id, "vit": run.vitality.current,
		"clock": run.travel.clock.total, "left": cd.left() if cd != null and cd.has_countdown() else -1})
#endregion


#region 一次走
## 悬停看（中英，原浮窗 = 截断前）→ 分段预览（中英 = 截断后）→ 再看一次（不推进）→ 点击连走 → 读结果
func go(name: String, tag: String) -> Dictionary:
	var target := line[line.size() - 1]
	var walk: Array = map().call("preview_path", target)
	var s0 := snap()
	var q := Mod608Stops.plan(run, line)
	var q2 := Mod608Stops.plan(run, line)
	var hz := hover(target, "zh")
	var he := hover(target, "en")
	var zh := Mod608Text.segment(q, "zh")
	var en := Mod608Text.segment(q, "en")
	var s0b := snap()
	var op := {"name": name, "tag": tag, "path": line.duplicate(), "walk_path": walk, "path_same": str(walk) == str(line), "plan": q, "before": s0,
		"hover_zh": hz, "hover_en": he, "zh": zh, "en": en, "full_zh": Mod608Text.host_lines(q["full_pre"], "zh"),
		"preview_same": str(q) == str(q2), "preview_save_same": s0["save"] == s0b["save"], "preview_rng_same": s0["rng"] == s0b["rng"],
		"lang_kept": UiText.lang == "zh"}
	var cbs := _tap()
	var m := map()
	op["went"] = bool(m.call("walk_to", target))
	var guard := 0
	while bool(m.call("walking")) and guard < 10:
		guard += 1
		m.call("_walk_next")
	_untap(cbs)
	op["after"] = snap()
	op["log"] = _log.duplicate()
	return judge(op)


static func judge(op: Dictionary) -> Dictionary:
	var s0: Dictionary = op["before"]
	var s1: Dictionary = op["after"]
	var q: Dictionary = op["plan"]
	var steps := 0
	var order: Array[String] = []
	for e: Dictionary in op["log"]:
		var sg := String(e["sig"])
		if sg == "stepped":
			steps += 1
		if sg in ["defeated", "phase", "screen", "stepped"]:
			order.append("%s %s" % [sg, e["what"]])
	op["steps"] = steps
	op["order"] = order
	op["stop_node"] = int(s1["at"])
	op["actions"] = int(s1["clock"]) - int(s0["clock"])
	op["spent"] = int(s1["spent"]) - int(s0["spent"]) if int(s0["spent"]) >= 0 else -1
	op["vit_spent"] = int(s0["vit"]) - int(s1["vit"])
	op["items_lost"] = int(s0["items"]) - int(s1["items"])
	op["layers_added"] = int(s1["layers"]) - int(s0["layers"])
	var path: Array = op["path"]
	var stop := int(q["stop"])
	var seg: Dictionary = q["seg_pre"]
	op["stop_ok"] = stop > 0 and int(s1["at"]) == int(path[stop - 1]) and steps == stop
	op["actions_ok"] = not seg.is_empty() and int(op["actions"]) == int(seg[ActionPreview.ACTIONS])
	op["countdown_ok"] = not seg.is_empty() and int(op["spent"]) == int(seg[ActionPreview.COUNTDOWN])
	op["vit_ok"] = not seg.is_empty() and int(op["vit_spent"]) == int(seg[ActionPreview.VITALITY])
	return op
#endregion


#region 场景
## 出生点往外 [param n] 步、第 [param at] 步是 [param kind] 类型的点（其余中间点普通）；标走过之后地图屏连走的路要正好是它
func line_via(n: int, kind: StringName, at: int) -> Array[int]:
	var start := run.travel.current_id
	var paths: Array = [[start]]
	for d in n:
		var nxt: Array = []
		for pth: Array in paths:
			for nb in MapNavigator.available_moves(run.map, int(pth[pth.size() - 1])):
				if pth.has(nb):
					continue
				var t := NodeEvents.effective_type(run.map.get_node(nb))
				if (d + 1 == at and t != kind) or (d + 1 != at and d + 1 < n and not PLAIN.has(t)):
					continue
				nxt.append(pth + [nb])
		paths = nxt
	for pth: Array in paths:
		var cand: Array[int] = []
		for i in range(1, pth.size()):
			cand.append(int(pth[i]))
		var marked := {}
		for i in cand.size() - 1:
			if not run.map.get_node(cand[i]).is_visited():
				marked[cand[i]] = run.map.get_node(cand[i]).state
				run.travel.mark_visited(cand[i])
		var walk: Array = map().call("preview_path", cand[cand.size() - 1])
		for id in marked:
			run.map.get_node(int(id)).state = marked[id]
		if str(walk) == str(cand):
			return cand
	return [] as Array[int]


## 解除一项限制（[param which] = vitality：体力抬到走完还剩；countdown：已用行动拨回 0；revisit：摘掉「先回地图」）
func relax(which: String) -> void:
	match which:
		"vitality":
			vit_at(0)
		"countdown":
			run.travel.clock.total = 0
			notes.append("解除：已用行动拨回 0")
		"revisit":
			for id in line:
				run.map.get_node(id).content.erase("revisit_event")
			notes.append("解除：摘掉「先回地图」")


## [param vk] / [param ck] / [param rk]：体力 / 倒计时 / 重进在第几步到线（0 = 不到）；[param armed] 背包放两件预置 1 层的道具
static func scene(make_game: Callable, name: String, vk: int, ck: int, rk: int, armed: bool = true, entry: int = 4) -> Mod608Run:
	var r := open(make_game, "m608_%s" % name, entry)
	if not r.on_map() or not r.lay():
		return r
	if armed:
		r.arm(2, 1)
	r.revisit_at(rk)
	r.countdown_at(ck)
	r.vit_at(vk)
	return r


## 路上本来就有走过的商店：出生点 1 往外三步、第 [param sk] 步是商店（标走过），终点不标（没揭示）；倒计时 / 体力照摆
static func scene_shop(make_game: Callable, name: String, vk: int, ck: int, sk: int) -> Mod608Run:
	var r := open(make_game, "m608_%s" % name, 1)
	if not r.on_map():
		return r
	var p := r.line_via(3, &"shop", sk)
	if p.is_empty() or not r.lay(p, false):
		r.notes.append("找不到第 %d 步是商店的路" % sk)
		return r
	r.arm(2, 1)
	r.countdown_at(ck)
	r.vit_at(vk)
	return r


## 回头路：先真走完往外三步（体力抬高、倒计时不碰），再沿原路往回（第一步 = 倒数第二个点，终点 = 出生点）
static func scene_back(make_game: Callable, name: String, vk: int, ck: int, rk: int) -> Mod608Run:
	var r := open(make_game, "m608_%s" % name, 4)
	if not r.on_map() or not r.lay():
		return r
	var home := r.run.travel.current_id
	r.set_vit(9999)
	for id in r.line:
		r.map().call("step", id)
	r.line = [r.line[1], r.line[0], home] as Array[int]
	r.notes.append("构造：先真走到 %d，回头路 %s" % [r.run.travel.current_id, str(r.line)])
	r.arm(2, 1)
	r.revisit_at(rk)
	r.countdown_at(ck)
	r.vit_at(vk)
	return r
#endregion
