## MOD-632 真实游戏屏的驱动：自由模式种子 9、起点 1，万神院选自然（休息点才有神坛祷告），地图屏走到最近的休息点（点 5），
## 营地屏上真实点帐篷 / 篝火、按真实选项祷告。每一步记：画面（冒字那一行、浮字在不在、顶部汇总）、数据（体力、行动钟、经验、
## 营地交接 camp_rest、份额）、信号次数（rested / event_resolved / level_changed），并把这一次结果按「消息键 + 当次参数」收进副本（Mod632Result）对照。
## 切语言两条路：主菜单（游戏里唯一的切法：存档退出 → 主菜单点语言 → 继续）、局内直切（构造：改设置 + 套译表 + 营地原地重画，和 MOD-620 同一路）。
## 界面对象由测试 / 工具给的 make 造，这里只按方法名调（core 里不点界面类名）。
class_name Mod632Run
extends RefCounted

const KEY := "mod632"

const HOST_POINTS := [
	{"at": "core/run/game_flow.gd event_resolved / rested 接线", "use": "营地里选的项：只回体力 / 扣时 / 祷告经验不弹结果页；camp_rest = {node, restored（实回 + 扎营另回）, xp}"},
	{"at": "core/run/game_flow.gd choose_event / _back_to_camp", "use": "歇完不跳屏：营地重开（同一屏对象 _reopen 或新屏）"},
	{"at": "ui/game/rest_camp_screen.gd _show_rest_note", "use": "读 camp_rest 就清；成品文字 = 体力那一行（当时 x / y）或经验那一行，存在屏对象的 _note_text；浮字 3 秒淡掉"},
	{"at": "ui/game/rest_camp_screen.gd _build_rest_summary", "use": "顶部汇总：造物两行 + _note_text 原样一行"},
	{"at": "ui/game/rest_camp_screen.gd toggle_bag / game_screen.gd _reopen", "use": "收包原地重画：清子节点再 open，_note_text 留在对象上"},
	{"at": "ui/game/main_menu.gd toggle_language / open", "use": "切语言只在主菜单：改设置、存盘、UiText.apply"},
	{"at": "core/text/ui_text.gd camp.rest_note / camp.pray_note", "use": "两句的中英模板"},
]

const AVOID := [&"shop", &"battle", &"elite", &"core", &"extract", &"boss"]

var make: Callable
var prefix := ""
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var lv: LevelModule = null
var copy := Mod632Result.new()
var cfg := Mod632Config.from({})
## 每一步一行
var rows: Array = []
## 布置 / 构造
var adjust: Array[String] = []
var heard := {"rested": 0, "resolved": 0, "level": 0}
## 这一次使用里收到的
var _got := {"restored": 0, "extra": 0, "xp": 0, "rested": false}
var _uses := 0


static func save(c: Mod632Config, res: Mod632Result) -> Dictionary:
	return {KEY: {"cfg": c.to_dict(), "book": res.book.duplicate(true), "order": res.order.duplicate()}}


static func restore(d: Dictionary) -> Dictionary:
	var m: Variant = d.get(KEY)
	var res := Mod632Result.new()
	if not (m is Dictionary):
		return {"cfg": Mod632Config.from({}), "copy": res}
	var md := m as Dictionary
	if md.get("book") is Dictionary and md.get("order") is Array:
		for id in md["order"]:
			var r: Variant = (md["book"] as Dictionary).get(String(id))
			if r is Dictionary:
				res.add(r)
	return {"cfg": Mod632Config.from(md.get("cfg", {})), "copy": res}


#region 开局
static func open(p_make: Callable, p_prefix: String, sd: int, entry: int) -> Mod632Run:
	var r := Mod632Run.new()
	r.make = p_make
	r.prefix = p_prefix
	r.game = p_make.call(p_prefix, false)
	r._quiet()
	r.flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	if not r.flow.meta.temples.has(&"nature"):
		r.flow.meta.temples.append(&"nature")
	Pantheon.choose(r.flow.meta, &"nature")
	r.flow.next_run_seed = sd
	r.flow.new_run()
	var setup: Object = r.game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == &"free_mode":
			setup.call("choose_chapter", gi)
	var went: bool = setup.call("depart")
	if went and r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
		r.flow.close_briefing()
	r.run = r.flow.run
	if r.run == null:
		r.adjust.append("没开成局")
		return r
	var ms := r.map()
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", entry if r.run.map.entry_ids.has(entry) else r.run.map.entry_ids[0])
	r.lv = LevelModule.of(r.run)
	if r.lv != null:
		r.lv.qual_done = maxi(r.lv.qual_done, r.lv.rules().qual_slots_at(1) - (1 if r.lv.opening_skipped() else 0))
		r.lv.offer_ids.clear()
		r.lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.run.set_module_enabled(&"hunters", false)
	r._wire()
	r.adjust.append("自由模式种子 %d、起点 %d、开局信仰 %s、关猎手" % [sd, r.here(), String(r.run.active_faith_id())])
	return r


func _quiet() -> void:
	flow = game.get("flow")
	game.get_script().set("fades_allowed", false)
	if flow.settings != null:
		flow.settings.ui_fades = false
		flow.settings.leave_ground_warn = false


func _wire() -> void:
	run.events.rested.connect(func(_n: MapNode, v: int) -> void:
		heard["rested"] = int(heard["rested"]) + 1
		_got["restored"] = v + int(_got["extra"])
		_got["rested"] = true)
	run.events.event_resolved.connect(func(_n: MapNode, _o: StringName, d: Dictionary) -> void:
		heard["resolved"] = int(heard["resolved"]) + 1
		if d.keys().all(func(k): return k in ["restored", "waited", "xp"]):
			_got["extra"] = int(_got["extra"]) + int(d.get("restored", 0))
			_got["xp"] = int(_got["xp"]) + int(d.get("xp", 0)))
	lv = LevelModule.of(run)
	if lv != null:
		lv.level_changed.connect(func() -> void: heard["level"] = int(heard["level"]) + 1)


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")
#endregion


#region 读数
func map() -> Object:
	return game.call("base")


func overlay() -> Object:
	return game.call("overlay")


func camp() -> Object:
	for o in [overlay(), map()]:
		if o != null and is_instance_valid(o) and o.has_method("variant") and o.has_method("piece") and o.has_method("rest_note"):
			return o
	return null


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower() if int(flow.screen) < GameFlow.Screen.size() else str(flow.screen)


func tick(n: int = 3) -> void:
	for i in n:
		game.call("_process", 1.0 / 60.0)


## 顶部汇总：{shown, text, count}
func summary() -> Dictionary:
	var c := camp()
	if c == null:
		return {"shown": false, "text": "", "count": 0}
	var panel := (c as Node).find_child("RestSummary", true, false) as Control
	if panel == null:
		return {"shown": false, "text": "", "count": 0}
	var label: Label = null
	for n in panel.find_children("*", "Label", true, false):
		label = n as Label
		break
	return {"shown": panel.is_visible_in_tree(), "text": label.text if label != null else "", "count": (c as Node).find_children("RestSummary", "", true, false).size()}


## 浮字（冒字那块面板）在不在
func floating() -> bool:
	var c := camp()
	if c == null:
		return false
	var p: Variant = c.get("_note")
	return p is Control and is_instance_valid(p) and (p as Control).is_inside_tree()


func piece_state(p: StringName) -> Dictionary:
	var c := camp()
	var pc: Object = c.call("piece", p) if c != null else null
	if pc == null:
		return {}
	return {"enabled": bool(pc.get("enabled")), "effect": String(pc.get("effect")), "index": int(pc.get("index"))}


func snap() -> Dictionary:
	var n := run.current_node()
	return {"at": here(), "screen": screen_name(), "lang": UiText.lang, "clock": run.travel.clock.total, "vit": run.vitality.current, "vmax": run.vitality.maximum,
		"xp": lv.xp if lv != null else -1.0, "camp_rest": flow.camp_rest.duplicate(), "used_rest": bool(n.content.get("used_rest", false)) if n != null else false,
		"prayers": int(n.content.get("altar_prayers", 0)) if n != null else 0, "heard": heard.duplicate()}
#endregion


#region 一步
## 记一步：画面 + 数据 + 信号，副本按当前语言重绘这个点最近一次结果
func observe(tag: String, action: String = "") -> Dictionary:
	var s := snap()
	var c := camp()
	var host := String(c.call("rest_note")) if c != null else ""
	var sm := summary()
	var rec := copy.last_at(here())
	var cmp := Mod632Result.compare(host, rec, UiText.lang)
	if cfg.why() != "":
		cmp = {"host": host, "mine": host, "host_lang": "", "verdict": "copy_" + cfg.why()}
	var lines := String(sm["text"]).split("\n")
	var in_sum := host != "" and lines.has(host)
	var prev: Dictionary = rows[-1] if not rows.is_empty() else {}
	var row := {"tag": tag, "action": action, "snap": s, "camp": c != null, "host": host, "floating": floating(), "summary": sm["text"], "summary_count": sm["count"],
		"in_summary": in_sum, "cmp": cmp, "rec": rec.duplicate(true), "copy_count": copy.order.size(), "dup": copy.dup.size(),
		"d_heard": _dh(prev.get("snap", {}).get("heard", s["heard"]), s["heard"]), "d_vit": int(s["vit"]) - int(prev.get("snap", {}).get("vit", s["vit"])),
		"d_clock": int(s["clock"]) - int(prev.get("snap", {}).get("clock", s["clock"]))}
	rows.append(row)
	return row


static func _dh(b: Dictionary, a: Dictionary) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = int(a[k]) - int(b.get(k, 0))
	return out
#endregion


#region 动作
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


## 走到最近的没走过的休息点
func to_rest() -> bool:
	var best := -1
	var dist := 1 << 20
	for n in run.map.nodes.values():
		var nd := n as MapNode
		if NodeEvents.effective_type(nd) != &"rest" or nd.is_visited():
			continue
		var way := route_to_id(nd.id)
		if not way.is_empty() and (way.size() < dist or (way.size() == dist and nd.id < best)):
			dist = way.size()
			best = nd.id
	return best >= 0 and walk_to(best) and camp() != null


## 体力摆到 [param v]（布置，记进 adjust）
func set_vit(v: int, why: String) -> void:
	run.vitality.current = clampi(v, 0, run.vitality.maximum)
	adjust.append("体力摆到 %d / %d（%s）" % [run.vitality.current, run.vitality.maximum, why])


## 选项上写的回多少（造物效果里最后一个整数）
func asked(p: StringName) -> int:
	var st := piece_state(p)
	if st.is_empty():
		return -1
	var re := RegEx.create_from_string("(\\d+)")
	var last := -1
	for m in re.search_all(String(st["effect"])):
		last = int(m.get_string(1))
	return last


## 祷告那一项的序号（没有 -1）
func pray_index() -> int:
	var def := run.events.pending_event()
	if def == null:
		return -1
	for i in def.options.size():
		for o in (def.options[i] as EventOption).outcomes:
			if o is AltarPray and bool(run.events.option_state(i)["ok"]):
				return i
	return -1


## 用一份：fire / tent 点造物，pray 走营地屏 choose（对不上造物的按钮同一路）。结算后把结果收进副本
func use(p: StringName) -> Dictionary:
	var c := camp()
	_got = {"restored": 0, "extra": 0, "xp": 0, "rested": false}
	var want := asked(p) if p != &"pray" else -1
	var ok := false
	if c != null:
		if p == &"pray":
			var i := pray_index()
			ok = i >= 0 and bool(c.call("choose", i))
		else:
			ok = bool(c.call("click", p))
	var cur := run.vitality.current
	var mx := run.vitality.maximum
	tick()
	var rec := {}
	if ok and (bool(_got["rested"]) or int(_got["xp"]) > 0):
		_uses += 1
		rec = Mod632Result.capture("%s@%d@%d" % [run.run_id, here(), _uses], here(), _got, cur, mx, want)
		copy.add(rec)
	return {"ok": ok, "rec": rec, "got": _got.duplicate()}


## 同一份结果再交一次（重绘 / 再入时不该再收）
func resend(rec: Dictionary) -> bool:
	return copy.add(rec)


## 收包原地重画（开背包再收起，营地 _reopen）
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


## 局内直切（构造：游戏只在主菜单切）：改设置 + 套译表 + 营地原地重画
func live_lang(lang: String) -> void:
	flow.settings.language = lang
	flow.save_settings()
	UiText.apply(flow.settings)
	reopen_bag()


## 主菜单切：存档退出 → 主菜单点语言直到是 [param lang] → 继续
func menu_lang(lang: String) -> bool:
	var saved := flow.save_and_quit()
	tick()
	var menu := map()
	for i in UiText.LANGS.size():
		if UiText.lang == lang:
			break
		if menu != null and menu.has_method("toggle_language"):
			menu.call("toggle_language")
			tick()
			menu = map()
	var went := flow.continue_run()
	tick()
	var same := run == flow.run
	run = flow.run
	if run != null and not same:
		_wire()
	adjust.append("存档退出 %s → 主菜单切到 %s → 继续 %s（局对象%s）" % [str(saved), UiText.lang, str(went), "没换" if same else "换了，重接信号"])
	return went and UiText.lang == lang


## 离开再入：点路标回地图，走到一个邻点（不是休息点），再走回来
func leave_and_back() -> bool:
	var at := here()
	var c := camp()
	if c != null:
		c.call("click", &"sign")
	tick()
	settle()
	var nb := -1
	for id in run.map.neighbors(at):
		var n: MapNode = run.map.get_node(id)
		if n != null and not AVOID.has(n.type) and NodeEvents.effective_type(n) != &"rest":
			nb = id
			break
	if nb < 0:
		return false
	walk_to(nb)
	settle()
	walk_to(at)
	tick()
	return here() == at and camp() != null


## 截图用：把副本那一行换到真汇总控件上（只改这一屏的控件）
func show_copy() -> bool:
	var c := camp()
	var panel := (c as Node).find_child("RestSummary", true, false) as Control if c != null else null
	var rec := copy.last_at(here())
	if panel == null or rec.is_empty():
		return false
	for n in panel.find_children("*", "Label", true, false):
		var lb := n as Label
		var host := String(c.call("rest_note"))
		var old := lb.text.split("\n")
		var out: Array[String] = []
		for x in old:
			if host == "" or x != host:
				out.append(x)
		out.append(Mod632Result.render(rec, UiText.lang))
		lb.text = "\n".join(out)
		return true
	return false
#endregion
