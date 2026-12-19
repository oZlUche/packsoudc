## MOD-589 真实游戏屏的驱动：自由模式、自然解锁到进阶九（倒计时多扣、侵蚀），种子 7，关猎手（不拦路），体力抬高。
## 每个场景：在真实地图上布好一条连走路线 → 确认前反复悬停（看浮窗与报价，核存档、随机流、重访标记都不动）→
## 玩家同一入口连走（地图屏 walk_to / _walk_next）→ 记停在哪、屏、行动、倒计时、侵蚀、体力 → 切屏后回地图 → 余路要不要重新确认。
## 自然：真走进商店 / 撤离点（选「再整理一下」= 先回地图）再退回来；构造：标走过、放精英宝箱、宝箱已开。界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod589Run
extends RefCounted

const KEY := "mod589"
const CHAPTER := &"free_mode"
const DIFFICULTY := &"ascension_9"
const SEED := 7

const HOST_POINTS := [
	{"at": "ui/game/map_screen.gd walk_path / preview_path", "use": "连走路线：只穿走过的点，新点只当终点；隔壁 = 这一步"},
	{"at": "ui/game/map_screen.gd _update_tooltip", "use": "浮窗按 ActionPreview.of(run, preview_path(id)) 报整条路的代价"},
	{"at": "ui/game/map_screen.gd walk_to / _walk_next / stop_walk", "use": "一步一步 step；走完不在地图屏（开了店 / 事件 / 宝箱）就清掉余路；开动画时等棋子站定再走下一步；右键 stop_walk = 主动打断"},
	{"at": "core/run/run_state.gd step_to / _after_move / _arrived_again", "use": "回到走过的点：revisit_event → 再弹事件；商店 → reopen_shop；精英宝箱没开 → offer_chest"},
	{"at": "core/run/game_flow.gd step_to / hide_overlay / choose_event / leave_chest", "use": "进点存档并推屏；收起商店、事件选项、离开宝箱回地图"},
	{"at": "core/run/modules/countdown_module.gd _on_stepped", "use": "倒计时剩 0 = 行动失败（time_out）"},
	{"at": "save / load", "use": "Mod589Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var anim := false
var notes: Array[String] = []
var ops: Array[Dictionary] = []
var _fades_before := true
## 动画开、交给工具真等计时器：场景只布好，连走留在这里（{name, tag, dest, interrupt, back}）
var defer := false
var pending := {}


static func save(cfg: Mod589Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod589Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod589Config.from({})
	return Mod589Config.from(m["cfg"])


static func look(cfg: Mod589Config, r: RunState, path: Array[int]) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	return {"why": "", "quote": Mod589Quote.plan(r, path)}


#region 开局
static func open(make_game: Callable, prefix: String, p_anim: bool, p_defer: bool = false) -> Mod589Run:
	var r := Mod589Run.new()
	r.anim = p_anim
	r.defer = p_defer
	r.game = make_game.call(prefix)
	r.flow = r.game.get("flow")
	var gs: Object = r.game.get_script()
	r._fades_before = bool(gs.get("fades_allowed"))
	gs.set("fades_allowed", p_anim)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = p_anim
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
		ms.call("pick_spawn", r.run.map.entry_ids[0])
	var lv := LevelModule.of(r.run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.run.set_module_enabled(&"hunters", false)
	if r.run.vitality != null:
		r.run.vitality.maximum = maxi(r.run.vitality.maximum, 9999)
		r.run.vitality.current = 9999
	r.notes.append("布置：关猎手、体力抬到 9999；动画%s" % ("开" if p_anim else "关"))
	return r


func close() -> void:
	if game != null and is_instance_valid(game):
		game.get_script().set("fades_allowed", _fades_before)
		game.call("queue_free")


func map() -> Object:
	return game.call("base")


func ok() -> bool:
	return run != null and run.phase == RunState.Phase.ON_MAP
#endregion


#region 读数
## 玩家可见与要核对的状态（不含随机抽出的结果）
func snap() -> Dictionary:
	var cd := CountdownModule.of(run)
	var f := run.travel.erosion
	var flags := {}
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if bool(n.content.get("revisit_event", false)) or (ChestPlacer.is_elite(n) and ChestPlacer.waiting(n)):
			flags[id] = [bool(n.content.get("revisit_event", false)), ChestPlacer.waiting(n)]
	return {"at": run.travel.current_id, "clock": run.travel.clock.total, "countdown": cd.spent() if cd != null and cd.has_countdown() else -1,
		"left": cd.left() if cd != null else -1, "bands": f.eroded_bands if f != null else -1, "vit": run.vitality.current if run.vitality != null else -1,
		"money": run.wallet.balance if run.wallet != null else -1, "screen": int(flow.screen), "phase": int(run.phase), "flags": flags,
		"shop_open": run.events.current_shop != null, "walking": walking(),
		"save": RunSave.to_text(run).hash(), "rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else ""}


## 地图屏还在连走（跑结束切到结算屏时没有这个方法 → 否）
func walking() -> bool:
	var m := map()
	return m != null and m.has_method("walking") and bool(m.call("walking"))


func walk_path(dest: int) -> Array[int]:
	var out: Array[int] = []
	for x in (map().call("walk_path", dest) as Array):
		out.append(int(x))
	return out


## 玩家悬停 [param dest] [param times] 次：浮窗文字、加粗的路、报价；前后存档 / 随机流 / 重访标记都不动
func hover(dest: int, times: int = 3) -> Dictionary:
	var s0 := snap()
	var texts: Array[String] = []
	var quotes: Array[String] = []
	var trail: Array = []
	var m := map()
	for i in times:
		m.call("_on_node_hovered", dest)
		texts.append(String(m.call("tooltip_text")))
		trail = (m.call("hover_trail", dest) as Array).duplicate()
		quotes.append(Mod589Quote.text(Mod589Quote.plan(run, walk_path(dest) if walk_path(dest).size() > 0 else ([dest] as Array[int]))))
	m.call("_on_node_hovered", -1)
	var s1 := snap()
	return {"text": texts[0], "quote_text": quotes[0], "trail": trail, "repeat_same": texts.count(texts[0]) == times and quotes.count(quotes[0]) == times,
		"save_same": s0["save"] == s1["save"], "rng_same": s0["rng"] == s1["rng"], "flags_same": str(s0["flags"]) == str(s1["flags"]),
		"shop_same": s0["shop_open"] == s1["shop_open"], "screen_same": s0["screen"] == s1["screen"]}


## 连走一次的全过程。[param interrupt_after] ≥ 0 = 走了这么多步后右键打断（主动打断）。
## 动画开时只走同步的那几步：后面等棋子站定的计时器（工具里 await 等完再 end_walk，测试里不等）
func walk(name: String, tag: String, dest: int, interrupt_after: int = -1) -> Dictionary:
	var op := begin_walk(name, tag, dest, interrupt_after)
	var m := map()
	if not anim:
		while walking():
			if interrupt_after > 0 and (op["trace"] as Array).size() >= interrupt_after:
				m.call("stop_walk")
				break
			m.call("_walk_next")
	elif interrupt_after > 0 and (op["trace"] as Array).size() >= interrupt_after:
		m.call("stop_walk")
	return end_walk(op)


func begin_walk(name: String, tag: String, dest: int, interrupt_after: int = -1) -> Dictionary:
	var path := walk_path(dest)
	if path.is_empty():
		path = [dest] as Array[int]
	var q := Mod589Quote.plan(run, path)
	var h := hover(dest)
	var s0 := snap()
	var m := map()
	game.get_script().set("fades_allowed", anim)
	var trace: Array[int] = []
	var cb := _trace_step.bind(trace)
	run.stepped.connect(cb)
	var op := {"name": name, "tag": tag, "anim": anim, "dest": dest, "path": path, "quote": q, "hover": h, "before": s0, "trace": trace, "cb": cb,
		"interrupt_after": interrupt_after}
	op["went"] = bool(m.call("walk_to", dest))
	if interrupt_after == 0:
		m.call("stop_walk")
	return op


func end_walk(op: Dictionary) -> Dictionary:
	op["pending_timer"] = anim and walking()
	if run.stepped.is_connected(op["cb"]):
		run.stepped.disconnect(op["cb"])
	op.erase("cb")
	var s0: Dictionary = op["before"]
	var s1 := snap()
	op["after"] = s1
	var trace: Array = op["trace"]
	var q: Dictionary = op["quote"]
	op["stop_actual"] = trace.size() - 1
	op["stop_node"] = run.travel.current_id
	op["actions"] = int(s1["clock"]) - int(s0["clock"])
	op["countdown"] = int(s1["countdown"]) - int(s0["countdown"]) if int(s0["countdown"]) >= 0 else -1
	op["bands"] = int(s1["bands"]) - int(s0["bands"])
	var sp: Dictionary = q["seg_pre"]
	var fp: Dictionary = q["full_pre"]
	op["seg_match"] = trace.size() == (q["seg"] as Array).size() and int(sp.get(ActionPreview.ACTIONS, -1)) == int(op["actions"]) \
		and int(sp.get(ActionPreview.COUNTDOWN, -1)) == int(op["countdown"])
	op["full_match"] = trace.size() == (op["path"] as Array).size() and int(fp.get(ActionPreview.ACTIONS, -1)) == int(op["actions"])
	op["screen_name"] = screen_name(int(s1["screen"]))
	var ia := int(op["interrupt_after"])
	if ia > 0:
		var rows: Array = q["rows"]
		var n := trace.size()
		op["interrupt_match"] = n >= 1 and n <= rows.size() and int((rows[n - 1] as Dictionary)["actions"]) == int(op["actions"]) \
			and int((rows[n - 1] as Dictionary)["countdown"]) == int(op["countdown"])
		op["interrupt_took"] = n < (op["path"] as Array).size()
	op["host_full_text"] = ActionPreview.lines(fp)
	op["host_seg_text"] = ActionPreview.lines(sp)
	ops.append(op)
	return op


## 场景的连走：defer 时只记下来交给工具；否则走（[param back] 真 = 切屏后回地图再看余路）
func go(name: String, tag: String, dest: int, interrupt_after: int = -1, back: bool = false) -> void:
	if defer:
		pending = {"name": name, "tag": tag, "dest": dest, "interrupt": interrupt_after, "back": back}
		return
	var op := walk(name, tag, dest, interrupt_after)
	if back:
		after_back(op)


func _trace_step(id: int, _reason: StringName, into: Array[int]) -> void:
	into.append(id)


## 停下切了屏 → 回地图（商店收起；事件选「先回地图」那一项；宝箱离开）。返回回到地图没有
func back_to_map() -> bool:
	for i in 3:
		game.call("_process", 1.0 / 60.0)
	match flow.screen:
		GameFlow.Screen.SHOP, GameFlow.Screen.LOOT:
			flow.hide_overlay()
		GameFlow.Screen.CHEST:
			flow.leave_chest()
		GameFlow.Screen.EVENT:
			var k := revisit_option()
			if k >= 0:
				flow.choose_event(k)
	for i in 3:
		game.call("_process", 1.0 / 60.0)
	return flow.screen == GameFlow.Screen.MAP


## 回到地图后：落点、余路是否要重新确认（连走已清、再悬停终点按新起点报价）
func after_back(op: Dictionary) -> Dictionary:
	var back := back_to_map()
	var s := snap()
	var dest := int(op["dest"])
	var rest := walk_path(dest)
	if rest.is_empty() and run.travel.available_moves().has(dest):
		rest = [dest] as Array[int]
	var q := Mod589Quote.plan(run, rest)
	var out := {"back": back, "at": s["at"], "walking": s["walking"], "rest": rest, "rest_quote": q, "clock_same": int(s["clock"]) == int(op["after"]["clock"]),
		"countdown_same": int(s["countdown"]) == int(op["after"]["countdown"]), "bands_same": int(s["bands"]) == int(op["after"]["bands"])}
	op["back"] = out
	return out


## 撤离点等事件里「先回地图 / 再整理一下」那一项（后果是 RevisitLater）
func revisit_option() -> int:
	var def := run.events.pending_event()
	if def == null:
		return -1
	for i in def.options.size():
		for o in def.options[i].outcomes:
			if o is RevisitLater:
				return i
	return -1


static func screen_name(s: int) -> String:
	for k in GameFlow.Screen.keys():
		if int(GameFlow.Screen[k]) == s:
			return String(k)
	return str(s)
#endregion


#region 布置
## 从脚下到最近的某类点（路上不经商店、核心，终点是那类）：[路线]
func nearest(kind: StringName) -> Array[int]:
	var start := run.travel.current_id
	var prev := {start: -1}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at != start and NodeEvents.effective_type(run.map.get_node(at)) == kind:
			var out: Array[int] = []
			var b := at
			while b != start:
				out.push_front(b)
				b = int(prev[b])
			return out
		if at != start and [&"shop", &"core"].has(NodeEvents.effective_type(run.map.get_node(at))):
			continue     # 走过的商店回头会再开店：布置的路不经过它
		for nb in MapNavigator.available_moves(run.map, at):
			var it := MapNavigator.resolve_step(run.map, at, nb)
			if not prev.has(nb) and it != null and it.action_cost >= 0:
				prev[nb] = at
				queue.append(nb)
	return [] as Array[int]


## 标走过（布置：不触发点事件）
func mark(ids: Array) -> void:
	for id in ids:
		run.travel.mark_visited(int(id))


## 走过的点 [param x] 的另一个邻点（不在 [param avoid] 里，走路线时必须经过 x）
func beyond(x: int, avoid: Array) -> int:
	for nb in MapNavigator.available_moves(run.map, x):
		if avoid.has(nb) or nb == x:
			continue
		var it := MapNavigator.resolve_step(run.map, x, nb)
		if it == null or it.action_cost < 0:
			continue
		var only := true
		for nb2 in MapNavigator.available_moves(run.map, nb):
			if nb2 != x and run.map.get_node(nb2).is_visited():
				only = false
		if only and not run.map.get_node(nb).is_visited() and walk_path(nb).has(x):
			return nb
	return -1


## 真走一步（玩家点邻点）
func step(to: int) -> bool:
	return bool(map().call("step", to))
#endregion


#region 场景
## 回头走过不会开屏的类型（RunState._arrived_again 只对商店、先回地图的事件、没开的精英宝箱开屏）
const PLAIN := [&"battle", &"search", &"junction", &"event", &"random", &"resource", &"rest", &"elite", &"extract", &"altar"]


## 从脚下往外 [param n] 步、只经回头不开屏的点的一条路（不含脚下）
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


## 沿 [param ids] 一步一步真走（都是走过的点，不触发点事件）
func step_along(ids: Array) -> bool:
	for id in ids:
		if not step(int(id)) or flow.screen != GameFlow.Screen.MAP:
			return false
	return true


## A 普通点：三步都是走过的普通点 → 连走到终点（对照：没有确定停点）。[param interrupt_after] > 0 = 走几步后右键打断
static func ordinary(make_game: Callable, p_anim: bool, interrupt_after: int = -1, p_defer: bool = false) -> Mod589Run:
	var r := open(make_game, "m589_plain_%d_%d" % [int(p_anim), interrupt_after], p_anim, p_defer)
	if not r.ok():
		return r
	var line := r.plain_line(3)
	r.mark(line)
	r.notes.append("布置：只经普通点的三步 %s 标走过" % str(line))
	if line.size() == 3:
		r.go("普通点三步" + ("（第 %d 步后右键打断）" % interrupt_after if interrupt_after > 0 else ""), "自然路线 + 布置走过", line[2], interrupt_after)
	return r


## 走进最近的 [param kind] 点（路上的点标走过；终点真走进去），切屏后回地图；再退回 [param back] 步。返回 [退回去的点…, 那个点]
func visit_then_back(kind: StringName, back: int) -> Array[int]:
	var p := nearest(kind)
	if p.is_empty():
		notes.append("最近没有 %s 点" % kind)
		return [] as Array[int]
	var start := run.travel.current_id
	mark(p.slice(0, p.size() - 1))
	var x: int = p[p.size() - 1]
	step_along(p.slice(0, p.size() - 1))
	step(x)
	notes.append("真走进 %s 点 %d（路上 %s 标走过）：屏 %s" % [kind, x, str(p.slice(0, p.size() - 1)), screen_name(int(flow.screen))])
	return_to_map_first(kind)
	var chain: Array[int] = [start]
	chain.append_array(p)
	var at := chain.size() - 1
	var stood: Array[int] = []
	for i in back:
		at -= 1
		if at < 0 or not step(chain[at]):
			break
		stood.push_front(chain[at])
	var more := back - stood.size()
	if more > 0:
		var avoid: Array = chain.duplicate()
		var far := retreat(more, avoid)
		far.append_array(stood)
		stood = far
	stood.append(x)
	return stood


## 从脚下往外退 [param n] 步（不进 [param avoid]、只经回头不开屏的点；新点先标走过再走 = 布置）。返回走过的点，先远后近
func retreat(n: int, avoid: Array) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		var at := run.travel.current_id
		var went := false
		for nb in MapNavigator.available_moves(run.map, at):
			var it := MapNavigator.resolve_step(run.map, at, nb)
			if avoid.has(nb) or out.has(nb) or it == null or it.action_cost < 1 or not PLAIN.has(NodeEvents.effective_type(run.map.get_node(nb))):
				continue
			mark([nb])
			if step(nb):
				out.push_front(at)
				went = true
				break
		if not went:
			break
	notes.append("布置：再往外退 %d 步（新点先标走过）" % out.size())
	return out


func return_to_map_first(kind: StringName) -> void:
	for i in 3:
		game.call("_process", 1.0 / 60.0)
	if kind == &"extract" and flow.screen == GameFlow.Screen.EVENT:
		var k := revisit_option()
		notes.append("撤离点事件里选第 %d 项（RevisitLater：再整理一下 / 先回地图）" % k)
		if k >= 0:
			flow.choose_event(k)
	elif flow.screen != GameFlow.Screen.MAP:
		back_to_map()
	notes.append("回地图：屏 %s；那个点 revisit_event = %s" % [screen_name(int(flow.screen)), str(run.current_node().content.get("revisit_event", false))])


## B 可重进店（自然）：真走进最近的商店再退回 [param back] 步，连走到店那头的新点
static func shop(make_game: Callable, p_anim: bool, back: int = 2, p_defer: bool = false) -> Mod589Run:
	return _through(make_game, p_anim, &"shop", back, "商店", p_defer)


## C 可再次触发的事件（自然）：真走进最近的撤离点、选「再整理一下」，退回，连走到那头
static func extract(make_game: Callable, p_anim: bool, back: int = 2, p_defer: bool = false) -> Mod589Run:
	return _through(make_game, p_anim, &"extract", back, "撤离点（先回地图）", p_defer)


static func _through(make_game: Callable, p_anim: bool, kind: StringName, back: int, label: String, p_defer: bool = false) -> Mod589Run:
	var r := open(make_game, "m589_%s_%d_%d" % [kind, int(p_anim), back], p_anim, p_defer)
	if not r.ok():
		return r
	var stood := r.visit_then_back(kind, back)
	if stood.size() < 2:
		return r
	var x: int = stood[stood.size() - 1]
	var d := r.beyond(x, stood)
	if d < 0:
		r.notes.append("%d 那头没有只能经它到达的新点：改为连走到它本身（终点再开屏）" % x)
		r.go("连走回%s %d" % [label, x], "自然", x, -1, true)
		return r
	r.go("经%s %d 连走到 %d" % [label, x, d], "自然", d, -1, true)
	return r


## D 精英宝箱没开（构造）/ E 已开（对照）：最近的精英点与路上标走过，放一个精英宝箱；[param opened] 真 = 箱子已开
static func elite(make_game: Callable, p_anim: bool, opened: bool, back: int = 2, p_defer: bool = false) -> Mod589Run:
	var r := open(make_game, "m589_elite_%d_%d_%d" % [int(p_anim), int(opened), back], p_anim, p_defer)
	if not r.ok():
		return r
	var p := r.nearest(&"elite")
	if p.is_empty():
		r.notes.append("最近没有精英点")
		return r
	r.mark(p)
	var e: int = p[p.size() - 1]
	ChestPlacer.place_elite(r.run.map.get_node(e), 1, &"", &"")
	if opened:
		(r.run.map.get_node(e).content[ChestPlacer.KEY] as Dictionary)["opened"] = true
	r.notes.append("构造：路上 %s 与精英点 %d 标走过、放精英宝箱%s" % [str(p.slice(0, p.size() - 1)), e, "（已开）" if opened else "（没开）"])
	var stand := p.size() - 1 - back
	var avoid: Array = p.duplicate()
	avoid.append(r.run.travel.current_id)
	if stand >= 0:
		r.step_along(p.slice(0, stand + 1))
	elif back > p.size():
		var gone := r.retreat(back - p.size(), avoid)
		avoid.append_array(gone)
	var d := r.beyond(e, avoid)
	if d < 0:
		r.notes.append("%d 那头没有只能经它到达的新点" % e)
		return r
	r.go("经精英点 %d（宝箱%s）连走到 %d" % [e, "已开" if opened else "没开", d], "构造", d, -1, not opened)
	return r


## F 倒计时归零（布置）：来回走到倒计时只剩 [param left] 再连走普通点三步
static func countdown(make_game: Callable, p_anim: bool, left: int = 2) -> Mod589Run:
	var r := open(make_game, "m589_cd_%d_%d" % [int(p_anim), left], p_anim)
	if not r.ok():
		return r
	var cd := CountdownModule.of(r.run)
	if cd == null or not cd.has_countdown():
		r.notes.append("没有倒计时")
		return r
	var line := r.plain_line(3)
	if line.size() < 3:
		r.notes.append("没找到三步远的路")
		return r
	r.mark(line)
	var home := r.run.travel.current_id
	var guard := 0
	var there := false
	while cd.left() > left and guard < 800 and r.ok():
		guard += 1
		r.step(home if there else line[0])
		there = not there
	if there and r.ok():
		r.notes.append("最后一步停在 %d，起点按这里重算" % line[0])
		home = line[0]
		line = r.plain_line(3)
		if line.size() < 3:
			r.notes.append("从 %d 没找到三步远的路" % home)
			return r
		r.mark(line)
	r.notes.append("布置：来回走 %d 步，倒计时剩 %d" % [guard, cd.left()])
	r.go("倒计时剩 %d 时连走普通点三步" % cd.left(), "布置", line[2])
	return r
#endregion
