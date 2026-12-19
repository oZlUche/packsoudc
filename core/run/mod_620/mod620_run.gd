## MOD-620 真实游戏屏的驱动：自由模式（或指定章节 / 难度）开局，地图屏走到休息点，营地屏上读顶部汇总（RestSummary）、
## 篝火 / 帐篷的悬停浮窗（造物的 hovered 那一路）、点造物（click）后的行动点、倒计时、体力与信号次数；对照本卡独立副本（Mod620Cost）。
## 重开（收起背包原地重画、存档退出再继续）、切换语言（设置改语言后读盘继续）都在同一局上做。界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod620Run
extends RefCounted

const KEY := "mod620"

const HOST_POINTS := [
	{"at": "ui/game/rest_camp_screen.gd _build_pieces / _build_rest_summary", "use": "造物的效果 = 选项文字按模板展开；汇总每行「名字 · 效果（能用）/ 原因（不能用）」，再加歇完那一行"},
	{"at": "ui/game/rest_camp_screen.gd _on_piece_hovered", "use": "悬停浮窗：名字 + 效果；不能用写原因，原因空写「现在用不了」"},
	{"at": "data/authoring/events/rest_default.json", "use": "篝火 = 原地耗时 1 + 照常休息；帐篷 = 原地耗时 2 + 照常休息 + 回体力；文字「倒计时 −{pass_time_actions}」"},
	{"at": "core/run/modules/countdown_module.gd spent_at", "use": "倒计时扣 = 累计行动点 ×（100 + 进阶多扣几成）/ 100 向下取整；暂停冻结累计"},
	{"at": "core/run/game_flow.gd choose_event / _back_to_camp", "use": "营地里选了不跳屏：营地重开、冒「体力 +N」"},
	{"at": "save / load", "use": "Mod620Run.save / restore（开关）"},
]

var make: Callable
var prefix := ""
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var notes: Array[String] = []
var book: Array = []
var heard: Dictionary = {"travel_waited": 0, "event_waited": 0, "rested": 0, "resolved": 0}


static func save(cfg: Mod620Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod620Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod620Config.from({})
	return Mod620Config.from(m["cfg"])


## 开关关 / 写坏：只回原因，不读局面
static func look(cfg: Mod620Config, r: RunState, i: int) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	return {"why": "", "plan": Mod620Cost.plan(r, i)}


#region 开局
static func open(p_make: Callable, p_prefix: String, sd: int, entry: int, chapter: StringName = &"free_mode", difficulty: StringName = &"") -> Mod620Run:
	var r := Mod620Run.new()
	r.make = p_make
	r.prefix = p_prefix
	r.game = p_make.call(p_prefix, false)
	r._quiet()
	for gch in r.flow.chapters:
		if gch.grants_unlock != &"":
			r.flow.meta.grant_unlock(gch.grants_unlock)
	for k in range(1, 10):
		r.flow.meta.grant_unlock(StringName("ascension_%d" % k))
	r.flow.next_run_seed = sd
	r.flow.new_run()
	var setup: Object = r.game.call("base")
	var chs: Array = setup.get("_chapters")
	var picked := false
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == chapter:
			setup.call("choose_chapter", gi)
			picked = true
	if difficulty != &"":
		var avail := r.flow.available_difficulties()
		for k in avail.size():
			if avail[k].id == difficulty:
				setup.call("choose_difficulty", k)
	var went: bool = setup.call("depart")
	if went and r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
		r.flow.close_briefing()
	r.run = r.flow.run
	if r.run == null:
		r.notes.append("没开成局（章节 %s 选上 %s）" % [String(chapter), str(picked)])
		return r
	var ms := r.map()
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", entry if r.run.map.entry_ids.has(entry) else r.run.map.entry_ids[0])
	var lv := LevelModule.of(r.run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.run.set_module_enabled(&"hunters", false)
	r._wire()
	r.notes.append("布置：%s 种子 %d、出生点 %d、难度 %s、关猎手" % [String(r.run.chapter.id), sd, r.here(), String(r.run.difficulty.id) if r.run.difficulty != null else "无"])
	return r


func _quiet() -> void:
	flow = game.get("flow")
	game.get_script().set("fades_allowed", false)
	if flow.settings != null:
		flow.settings.ui_fades = false
		flow.settings.leave_ground_warn = false


func _wire() -> void:
	run.travel.waited.connect(func(_a: int) -> void: heard["travel_waited"] = int(heard["travel_waited"]) + 1)
	run.events.waited.connect(func(_n: MapNode, _a: int) -> void: heard["event_waited"] = int(heard["event_waited"]) + 1)
	run.events.rested.connect(func(_n: MapNode, _v: int) -> void: heard["rested"] = int(heard["rested"]) + 1)
	run.events.event_resolved.connect(func(_n: MapNode, _o: StringName, _d: Dictionary) -> void: heard["resolved"] = int(heard["resolved"]) + 1)


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")


## 存档退出、重造游戏屏读盘继续（[param lang] 非空：读盘前把设置里的语言改了）
func reload(lang: String = "") -> bool:
	var saved := flow.save_and_quit()
	if lang != "":
		flow.settings.language = lang
		flow.save_settings()
	close()
	game = make.call(prefix, true)
	_quiet()
	var went := flow.continue_run()
	run = flow.run
	if run != null:
		run.set_module_enabled(&"hunters", false)
		_wire()
	tick()
	notes.append("存档退出 %s、%s读盘继续 %s，停在 %s" % [saved, ("设置语言改成 %s、" % lang) if lang != "" else "", went, screen_name()])
	return went
#endregion


#region 读数
func map() -> Object:
	return game.call("base")


func overlay() -> Object:
	return game.call("overlay")


## 营地屏（叠层或底层里那个有 piece / variant 方法的）
func camp() -> Object:
	for o in [overlay(), map()]:
		if o != null and is_instance_valid(o) and o.has_method("variant") and o.has_method("piece"):
			return o
	return null


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower() if int(flow.screen) < GameFlow.Screen.size() else str(flow.screen)


func tick(n: int = 3) -> void:
	for i in n:
		game.call("_process", 1.0 / 60.0)


func cd_left() -> int:
	var cd := run.modules.get(CountdownModule.ID, null) as CountdownModule
	return cd.left() if cd != null else -1


## 汇总面板：{shown, text, lines（换行后几行）, scroll_max, panel_h, label_h}
func summary() -> Dictionary:
	var c := camp()
	if c == null:
		return {"shown": false, "text": ""}
	var panel := (c as Node).find_child("RestSummary", true, false) as Control
	if panel == null:
		return {"shown": false, "text": ""}
	var label: Label = null
	for n in panel.find_children("*", "Label", true, false):
		label = n as Label
		break
	var sc: ScrollContainer = null
	for n in panel.find_children("*", "ScrollContainer", true, false):
		sc = n as ScrollContainer
		break
	return {"shown": panel.is_visible_in_tree(), "text": label.text if label != null else "", "lines": label.get_line_count() if label != null else 0,
		"scroll_max": int(sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page) if sc != null else 0, "panel_h": int(panel.size.y),
		"label_h": int(label.get_minimum_size().y) if label != null else 0, "count": (c as Node).find_children("RestSummary", "", true, false).size()}


## 造物 [param p] 的悬停浮窗（真实 hovered 信号那一路）；没有这件造物空
func hover(p: StringName) -> String:
	var c := camp()
	if c == null:
		return ""
	var pc: Object = c.call("piece", p)
	if pc == null:
		return ""
	pc.emit_signal("hovered_changed", true)
	var tip: Object = c.get("_tip")
	var s := Glossary.strip_bbcode(String(tip.call("text"))) if tip != null and bool(tip.call("is_showing")) else ""
	pc.emit_signal("hovered_changed", false)
	return s


func piece_state(p: StringName) -> Dictionary:
	var c := camp()
	var pc: Object = c.call("piece", p) if c != null else null
	if pc == null:
		return {}
	return {"enabled": bool(pc.get("enabled")), "effect": String(pc.get("effect")), "why": String(pc.get("why")), "index": int(pc.get("index"))}


func snap() -> Dictionary:
	return {"at": here(), "screen": screen_name(), "clock": run.travel.clock.total, "left": cd_left(), "vit": run.vitality.current, "vmax": run.vitality.maximum,
		"heard": heard.duplicate(), "save": RunSave.to_text(run).hash(), "rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else ""}


## 篝火、帐篷各自：造物状态、悬停、本卡独立副本、对照
func look_all(lang: String = "") -> Dictionary:
	var out := {"summary": summary(), "lang": UiText.lang}
	for p in [Mod620Cost.FIRE, Mod620Cost.TENT]:
		var st := piece_state(p)
		if st.is_empty():
			continue
		var q := Mod620Cost.plan(run, int(st["index"])) if run.events.pending_event() != null else {}
		var hv := hover(p)
		out[String(p)] = {"state": st, "hover": hv, "plan": q, "cmp": Mod620Cost.compare(q, String(st["effect"])) if not q.is_empty() and bool(st["enabled"]) else {},
			"mine": Mod620Cost.line(String(UiText.t("camp." + String(p))), q, lang if lang != "" else UiText.lang) if not q.is_empty() else _why_line(p, st)}
	return out
#endregion


## 没有等着选的事件（份额用过、营地只剩展示）：本卡一行只写原因
static func _why_line(p: StringName, st: Dictionary) -> String:
	if bool(st["enabled"]):
		return ""
	var why := String(st["why"])
	return String(UiText.t("camp." + String(p))) + " · " + (why if why != "" else String(UiText.t("camp.unavailable")))


#region 走与点
const AVOID := [&"shop", &"battle", &"elite", &"core", &"extract", &"boss"]


func route_to_id(to: int) -> Array[int]:
	var from := here()
	var prev := {from: -1}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for nb in run.map.neighbors(at):
			if prev.has(nb):
				continue
			var n: MapNode = run.map.get_node(nb)
			if n == null:
				continue
			prev[nb] = at
			if nb == to:
				var out: Array[int] = [nb]
				var c: int = at
				while c != from:
					out.push_front(c)
					c = prev[c]
				return out
			if not AVOID.has(n.type):
				queue.append(nb)
	return []


func nearest(types: Array) -> Array[int]:
	var out: Array[int] = []
	var dist := {}
	for n in run.map.nodes.values():
		var nd := n as MapNode
		if not types.has(NodeEvents.effective_type(nd)) or nd.is_visited():
			continue
		var way := route_to_id(nd.id)
		if way.is_empty():
			continue
		dist[nd.id] = way.size()
		out.append(nd.id)
	out.sort_custom(func(a: int, b: int) -> bool: return dist[a] < dist[b] or (dist[a] == dist[b] and a < b))
	return out


func settle() -> void:
	for i in 16:
		if int(flow.screen) == GameFlow.Screen.MAP:
			break
		if int(flow.screen) == GameFlow.Screen.RANSOM:
			flow.refuse_ransom()
		elif run.events.pending_event() != null:
			flow.choose_event(maxi(0, run.events.pending_event().options.size() - 1))
		elif int(flow.screen) == GameFlow.Screen.SEARCH:
			flow.close_search()
		elif not flow.hide_overlay():
			flow.resume()
		tick()


## 走到 [param to]（途中屏收回地图），停在它的第一屏
func walk_to(to: int) -> bool:
	var way := route_to_id(to)
	if way.is_empty():
		return false
	for i in way.size():
		if map().get("_level_pick") != null:
			map().call("close_level_pick")
		map().call("step", way[i])
		tick()
		if i < way.size() - 1:
			settle()
	return here() == to


## 点造物：前后读数、信号次数差、点完的营地
func click(p: StringName, how: String = "") -> Dictionary:
	var c := camp()
	var b := snap()
	var before := look_all()
	var ok: bool = c.call("click", p) if c != null else false
	tick()
	var a := snap()
	var row := {"how": how if how != "" else "click:%s" % p, "ok": ok, "before": b, "after": a, "look_before": before, "look_after": look_all(),
		"d_clock": int(a["clock"]) - int(b["clock"]), "d_left": int(b["left"]) - int(a["left"]), "d_vit": int(a["vit"]) - int(b["vit"]),
		"d_heard": _dh(b["heard"], a["heard"])}
	book.append(row)
	return row


## 旧营地屏对象上再点一次（重复点击 / 点在旧屏上）
func click_stale(old: Object, p: StringName) -> Dictionary:
	var b := snap()
	var ok := false
	if old != null and is_instance_valid(old):
		ok = old.call("click", p)
	tick()
	var a := snap()
	var row := {"how": "stale:%s" % p, "ok": ok, "valid": old != null and is_instance_valid(old), "before": b, "after": a,
		"d_clock": int(a["clock"]) - int(b["clock"]), "d_left": int(b["left"]) - int(a["left"]), "d_vit": int(a["vit"]) - int(b["vit"]), "d_heard": _dh(b["heard"], a["heard"])}
	book.append(row)
	return row


static func _dh(b: Dictionary, a: Dictionary) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = int(a[k]) - int(b.get(k, 0))
	return out


## 收起背包原地重画（营地 _reopen）
func reopen_bag() -> bool:
	var c := camp()
	if c == null:
		return false
	c.call("toggle_bag")
	tick()
	var c2 := camp()
	if c2 != null:
		c2.call("toggle_bag")
	tick()
	return camp() != null
#endregion


## 走到最近的没去过的休息点
func to_rest() -> bool:
	var near := nearest([&"rest"])
	return not near.is_empty() and walk_to(near[0]) and camp() != null


## 局内直接切语言（设置改语言 + 套译表 + 营地原地重画），对照读盘那一路
func set_language(lang: String) -> void:
	if flow.settings == null:
		flow.settings = GameSettings.new()
	flow.settings.language = lang
	flow.save_settings()
	UiText.apply(flow.settings)
	reopen_bag()


## 截图用：把本卡副本的几行放到真汇总控件上（只改这一屏的控件，不改选项、模板、译表、存档）
func show_copy(lines: Array) -> bool:
	var c := camp()
	var panel := (c as Node).find_child("RestSummary", true, false) as Control if c != null else null
	if panel == null:
		return false
	for n in panel.find_children("*", "Label", true, false):
		var lb := n as Label
		var rows: Array[String] = []
		for x in lines:
			rows.append(String(x))
		var old := lb.text.split("\n")
		# 原文最后不是造物的行（歇完那一行等额外告示）照留
		for k in range(2, old.size()):
			rows.append(old[k])
		lb.text = "\n".join(rows)
		return true
	return false


#region 构造
## 构造「没有倒计时」：这一局的章节换成一份副本，副本不带地图源、步数上限 0（倒计时模块按它算出 0 = 没有）。地图已经生成，不再读地图源
func no_countdown() -> bool:
	var ch := run.chapter.duplicate() as ChapterDef
	ch.map_source = null
	ch.step_limit = 0
	run.chapter = ch
	var cd := CountdownModule.of(run)
	notes.append("构造：章节换成副本（无地图源、步数上限 0），倒计时 %s" % ("还在" if cd != null and cd.has_countdown() else "没了"))
	return cd == null or not cd.has_countdown()


## 构造「进阶取整」：先原地耗 [param n] 个行动点（只走行动钟，不推侵蚀），让这一下正好跨过多扣一步的那一格
func pre_spend(n: int) -> void:
	run.travel.clock.spend(n, &"mod620")
	notes.append("构造：行动钟先记 %d 点（累计 %d），倒计时剩 %d" % [n, run.travel.clock.total, cd_left()])


## 构造「进阶取整」：在营地里把累计行动点补到 [param want] 的个位（A7 多扣一成：个位 9 时耗 1 点多扣 1 步）
func pre_round(want: int = 9) -> int:
	var t := run.travel.clock.total
	var n := posmod(want - t, 10)
	if n > 0:
		pre_spend(n)
	return n


## 暂停倒计时模块（模块开关，倒计时按暂停时的累计冻结）
func pause_countdown() -> void:
	run.set_module_enabled(&"countdown", false)
	var cd := run.modules.get(CountdownModule.ID, null) as CountdownModule
	notes.append("布置：倒计时模块暂停 %s，剩 %d（对外 CountdownModule.of 为空：%s）" % [(str(cd.paused) if cd != null else "无"), cd_left(), str(CountdownModule.of(run) == null)])
#endregion
