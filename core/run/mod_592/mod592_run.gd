## MOD-592 场景：真实游戏屏（自由模式、种子 7、关猎手、体力抬高）。到休息营地 / 搜索点 / 普通事件点，
## 确认前读玩家看得见的文字（营地物件悬停字、营地下方按钮、事件屏选项按钮）与能不能点，再用玩家同一入口（点物件 / 按按钮）执行，前后对账。
## 难度：普通（不多扣）与进阶九（倒计时多扣 10%，按累计行动向下取整）。自然 / 布置 / 构造分列。界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod592Run
extends RefCounted

const KEY := "mod592"
const CHAPTER := &"free_mode"
const SEED := 7
const PLAIN := [&"battle", &"empty", &"search", &"resource", &"event", &"junction", &"elite", &"random", &"chest"]

const HOST_POINTS := [
	{"at": "ui/game/rest_camp_screen.gd _build_pieces / _extra_option / click", "use": "营地物件悬停字 = 选项文字；对不上物件的选项（削箭、祷告）落到下方按钮；点物件 = choose_event"},
	{"at": "ui/game/event_screen.gd _open_options / choose", "use": "选项按钮文字、灰掉、锁着就藏；按钮 = choose_event"},
	{"at": "core/text/text_template.gd option_context + core/text/text_params.gd", "use": "{pass_time_actions} 取第一个原地耗时"},
	{"at": "core/run/node_events.gd choose / _apply_option", "use": "PassTime 累加 wait_actions，事件结算后 travel.wait(wait_actions, event)"},
	{"at": "core/run/map_travel.gd wait", "use": "行动计数 + 侵蚀推进 + 脚下点结算"},
	{"at": "core/run/modules/countdown_module.gd spent_at", "use": "倒计时 = 累计行动 ×（100 + 多扣%）/ 100 向下取整"},
	{"at": "core/run/action_preview.gd waiting", "use": "原地耗时的预览（界面没接）"},
	{"at": "save / load", "use": "Mod592Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var notes: Array[String] = []
var ops: Array[Dictionary] = []
var difficulty: StringName = &""
var _resolved := 0


static func save(cfg: Mod592Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod592Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod592Config.from({})
	return Mod592Config.from(m["cfg"])


static func look(cfg: Mod592Config, r: RunState, def: EventDef, i: int, visible: String, can: bool, why: String) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	return {"why": "", "row": Mod592Cost.row(r, def, i, visible, can, why)}


#region 开局
## [param diff] 空 = 不选（列表第一档，普通）；[param countdown] 假 = 暂停倒计时模块（构造：无倒计时）
static func open(make_game: Callable, prefix: String, diff: StringName, countdown: bool = true) -> Mod592Run:
	var r := Mod592Run.new()
	r.game = make_game.call(prefix)
	r.flow = r.game.get("flow")
	r.game.get_script().set("fades_allowed", false)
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
		if avail[i].id == diff:
			setup.call("choose_difficulty", i)
	var went: bool = setup.call("depart")
	if went and r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
		r.flow.close_briefing()
	r.run = r.flow.run
	if r.run == null:
		return r
	r.difficulty = r.run.difficulty.id if r.run.difficulty != null else &""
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
	if not countdown:
		r.run.set_module_enabled(&"countdown", false)
	if r.run.vitality != null:
		r.run.vitality.maximum = maxi(r.run.vitality.maximum, 9999)
		r.run.vitality.current = r.run.vitality.maximum
	r.run.events.event_resolved.connect(func(_n: MapNode, _o: StringName, _d: Dictionary): r._resolved += 1)
	r.notes.append("布置：%s，关猎手、体力抬满 9999%s" % [r.diff_name(), "、暂停倒计时" if not countdown else ""])
	return r


func diff_name() -> String:
	var pct := run.difficulty.countdown_percent if run != null and run.difficulty != null else 0
	return "%s（倒计时多扣 %d%%）" % [String(difficulty) if difficulty != &"" else "普通", pct]


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")


func map() -> Object:
	return game.call("base")


func ok() -> bool:
	return run != null and run.phase == RunState.Phase.ON_MAP


func tick() -> void:
	for i in 3:
		game.call("_process", 1.0 / 60.0)
#endregion


#region 读数
func snap() -> Dictionary:
	var cd := CountdownModule.of(run)
	var node := run.current_node()
	return {"clock": run.travel.clock.total, "spent": cd.spent() if cd != null and cd.has_countdown() else -1, "left": cd.left() if cd != null else -1,
		"vit": run.vitality.current if run.vitality != null else 0, "money": run.wallet.balance if run.wallet != null else 0,
		"bands": run.travel.erosion.eroded_bands if run.travel.erosion != null else -1, "resolved": _resolved,
		"rest_used": int(NodeEvents.rest_part_used(node, &"rest")) + int(NodeEvents.rest_part_used(node, &"altar")),
		"screen": int(flow.screen), "pending": run.events.pending_event() != null, "save": RunSave.to_text(run).hash()}


## 屏上玩家看得见的选项：[{key, text, enabled, i}]（营地 = 物件 + 下方按钮；事件屏 = 选项按钮）
func visible_options() -> Array[Dictionary]:
	tick()
	var out: Array[Dictionary] = []
	var ov: Object = game.call("overlay")
	if ov == null:
		return out
	if ov.has_method("pieces"):
		for key in (ov.call("pieces") as Array):
			var pc: Object = ov.call("piece", key)
			if pc != null:
				out.append({"key": "piece:" + String(key), "text": String(pc.get("effect")), "enabled": bool(pc.get("enabled")), "i": int(pc.get("index")),
					"why": String(pc.get("why"))})
		var extras: Array = ov.get("_extra_btns")
		for b in extras:
			out.append({"key": "extra:%d" % out.size(), "text": String((b as Object).get("text")), "enabled": not bool((b as Object).get("disabled")), "i": -1, "btn": b, "why": ""})
	else:
		var btns: Array = ov.get("_option_btns") if ov.get("_option_btns") != null else []
		for k in btns.size():
			var b: Object = btns[k]
			out.append({"key": "button:%d" % k, "text": String(b.get("text")), "enabled": not bool(b.get("disabled")), "i": -1, "btn": b, "why": ""})
	_match_index(out)
	return out


## 下方按钮 / 事件按钮对回选项序号：按渲染后的文字认（锁着就藏的不出按钮）
func _match_index(rows: Array[Dictionary]) -> void:
	var def := run.events.pending_event()
	if def == null:
		return
	var ctx := TextTemplate.context_for(run, run.current_node(), {})
	for r in rows:
		if int(r["i"]) >= 0:
			continue
		for i in def.options.size():
			var opt := def.options[i] as EventOption
			var octx := TextTemplate.option_context(ctx, opt, run.current_node())
			octx.merge(run.events.option_params(i), true)
			if TextTemplate.plain(opt.label_for(), octx) == String(r["text"]):
				r["i"] = i
				break


## 玩家按下（物件 / 按钮）。返回宿主有没有接（灰的点不动）
func press(o: Dictionary) -> bool:
	var ov: Object = game.call("overlay")
	var key := String(o["key"])
	if key.begins_with("piece:"):
		return bool(ov.call("click", StringName(key.trim_prefix("piece:"))))
	var b: Object = o.get("btn")
	if b == null or not is_instance_valid(b) or bool(b.get("disabled")):
		return false
	(b as Button).pressed.emit()
	return true


## 确认前 → 按下 → 对账。[param tag] 自然 / 布置 / 构造
func take(name: String, tag: String, o: Dictionary) -> Dictionary:
	var def := current_def()
	var why := String(o.get("why", ""))
	if why == "" and not bool(o["enabled"]) and run.events.pending_event() != null and int(o["i"]) >= 0:
		why = String(run.events.option_state(int(o["i"]))["why"])
	var r := Mod592Cost.row(run, def, int(o["i"]), String(o["text"]), bool(o["enabled"]), why)
	var again := Mod592Cost.row(run, def, int(o["i"]), String(o["text"]), bool(o["enabled"]), "")
	var s0 := snap()
	var boundary := Mod592Cost.next_boundary(run, int(r["base"]))
	var took := press(o)
	tick()
	var s1 := snap()
	var d := Mod592Cost.diff(s0, s1)
	var op := {"name": name, "tag": tag, "row": r, "took": took, "before": s0, "after": s1, "diff": d, "judge": Mod592Cost.judge(r, d, took),
		"preview_repeat": str(again["expect"]) == str(r["expect"]), "boundary": boundary, "event": String(def.id) if def != null else ""}
	ops.append(op)
	return op


func find(rows: Array[Dictionary], pred: Callable) -> Dictionary:
	for o in rows:
		if pred.call(o):
			return o
	return {}


## 脚下这个点的事件：有待选的取待选的；营地两份用完 / 回营地重画时取内容里记的
func current_def() -> EventDef:
	var def := run.events.pending_event()
	if def == null and run.current_node() != null:
		def = run.events.event_defs.get(StringName(String(run.current_node().content.get("event", ""))), null)
	return def


## 当前待选事件里第 i 个选项的原始耗时
func base_of(i: int) -> int:
	var def := current_def()
	return int(Mod592Cost.parts(def.options[i] as EventOption)["base"]) if def != null and i >= 0 and i < def.options.size() else 0
#endregion


#region 布置
## 从脚下到最近的某类点（路上只穿普通点，终点是那类）：[路线]
func nearest(kind: StringName, avoid: Array = []) -> Array[int]:
	var start := run.travel.current_id
	var prev := {start: -1}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at != start and NodeEvents.effective_type(run.map.get_node(at)) == kind and not avoid.has(at) and not run.map.get_node(at).is_visited():
			var out: Array[int] = []
			var b := at
			while b != start:
				out.push_front(b)
				b = int(prev[b])
			return out
		if at != start and [&"shop", &"core", &"extract"].has(NodeEvents.effective_type(run.map.get_node(at))):
			continue     # 走过的商店回头会再开店、撤离点会弹事件：布置的路不经过
		for nb in MapNavigator.available_moves(run.map, at):
			var it := MapNavigator.resolve_step(run.map, at, nb)
			if not prev.has(nb) and it != null and it.action_cost >= 0:
				prev[nb] = at
				queue.append(nb)
	return [] as Array[int]


## 真走一步（玩家点邻点）
func step(to: int) -> bool:
	return bool(map().call("step", to))


## 走到 [param path] 的终点：路上标走过（不触发点事件），终点真走进去
func go_to(path: Array[int]) -> bool:
	if path.is_empty():
		return false
	for id in path.slice(0, path.size() - 1):
		run.travel.mark_visited(int(id))
	for id in path:
		if not step(int(id)):
			return false
	tick()
	return true


## 在某个点上挂指定事件（构造）：没走过的事件点，内容里的 event 换成 [param id]
func place_event(id: StringName) -> Array[int]:
	var p := nearest(&"event")
	if p.is_empty():
		return p
	var node := run.map.get_node(p[p.size() - 1])
	var was := String(node.content.get("event", ""))
	node.content["event"] = String(id)
	notes.append("构造：事件点 %d 的事件 %s → %s" % [node.id, was, id])
	return p


## 自然：图上没走过的事件点里有没有已经配了 [param id] 的
func natural_event(id: StringName) -> Array[int]:
	var seen: Array = []
	for k in 30:
		var p := nearest(&"event", seen)
		if p.is_empty():
			return p
		var node := run.map.get_node(p[p.size() - 1])
		if String(node.content.get("event", "")) == String(id):
			return p
		seen.append(node.id)
	return [] as Array[int]
#endregion


#region 场景
## 休息营地（自然）：先点篝火（倒计时 −1），回营地后帐篷灰掉（同一份已用），点灰的不动；再点路标（取消 = 不耗时）。
## [param extra] 真 = 先来回走到「耗 2」正好多扣一步的起点再点帐篷（进阶取整边界，布置）
static func camp(make_game: Callable, diff: StringName, extra: int = -1) -> Mod592Run:
	var r := open(make_game, "m592_camp_%s_%d" % [diff, extra], diff)
	if not r.ok():
		return r
	var p := r.nearest(&"rest")
	if p.is_empty():
		r.notes.append("走不到休息点")
		return r
	r.run.vitality.current = r.run.vitality.maximum - 50
	r.notes.append("布置：体力压到 %d / %d（看得见回体力）" % [r.run.vitality.current, r.run.vitality.maximum])
	if extra >= 0 and p.size() >= 2:
		var stand := p.slice(0, p.size() - 1)
		for id in stand:
			r.run.travel.mark_visited(int(id))
		for id in stand:
			r.step(int(id))
		var n := r._phase_before(int(p[p.size() - 1]), 2, extra == 1)
		r.notes.append("布置：来回走 %d 步，到休息点时「耗 2」%s（累计行动 %d）" % [n, "正好多扣一步" if extra == 1 else "不多扣", r.run.travel.clock.total + 1])
		r.step(int(p[p.size() - 1]))
		r.tick()
	else:
		r.go_to(p)
	r.notes.append("到休息点 %d：屏 %d" % [r.run.travel.current_id, int(r.flow.screen)])
	var rows := r.visible_options()
	r.notes.append("营地可见：" + " / ".join(rows.map(func(x: Dictionary) -> String: return "%s「%s」%s" % [String(x["key"]), String(x["text"]), "" if bool(x["enabled"]) else "（灰）"])))
	if extra >= 0:
		var tent := r.find(rows, func(x: Dictionary) -> bool: return String(x["key"]) == "piece:tent")
		if not tent.is_empty():
			r.take("帐篷「倒计时 −2」（%s）" % ("多扣边界" if extra == 1 else "不多扣边界"), "自然 + 布置起点", tent)
		return r
	var fire := r.find(rows, func(x: Dictionary) -> bool: return String(x["key"]) == "piece:fire")
	if not fire.is_empty():
		r.take("篝火", "自然", fire)
	rows = r.visible_options()
	var tent2 := r.find(rows, func(x: Dictionary) -> bool: return String(x["key"]) == "piece:tent")
	if not tent2.is_empty():
		r.take("帐篷（同一份已用，灰）", "自然", tent2)
	rows = r.visible_options()
	var post := r.find(rows, func(x: Dictionary) -> bool: return String(x["key"]) == "piece:sign")
	if not post.is_empty():
		r.take("路标（取消，继续赶路）", "自然", post)
	return r


## 站在休息点前一格，来回走到「到了再耗 n」正好（不）多扣：返回走了几步。到点那一步算 1 个行动
func _phase_before(dest: int, n: int, want_extra: bool) -> int:
	var cd := CountdownModule.of(run)
	if cd == null or not cd.has_countdown():
		return -1
	var here := run.travel.current_id
	var other := -1
	for nb in MapNavigator.available_moves(run.map, here):
		var it := MapNavigator.resolve_step(run.map, here, nb)
		if nb != dest and it != null and it.action_cost == 1 and run.map.get_node(nb).is_visited() and PLAIN.has(NodeEvents.effective_type(run.map.get_node(nb))):
			other = nb
			break
	if other < 0:
		return -1
	var steps := 0
	while steps < 40:
		var t := run.travel.clock.total + 1
		if (cd.spent_at(t + n) - cd.spent_at(t) > n) == want_extra:
			return steps
		step(other)
		step(here)
		steps += 2
	return -1


## 搜索点（自然）：「搜索（倒计时 −N）」与「离开」
static func search(make_game: Callable, diff: StringName, leave: bool) -> Mod592Run:
	var r := open(make_game, "m592_search_%s_%d" % [diff, int(leave)], diff)
	if not r.ok():
		return r
	var p := r.nearest(&"search")
	if p.is_empty():
		r.notes.append("走不到搜索点")
		return r
	r.go_to(p)
	var rows := r.visible_options()
	r.notes.append("搜索点 %d 可见：%s" % [r.run.travel.current_id, " / ".join(rows.map(func(x: Dictionary) -> String: return String(x["text"])))])
	var pick := r.find(rows, func(x: Dictionary) -> bool: return (r.base_of(int(x["i"])) == 0) == leave)
	if not pick.is_empty():
		r.take("搜索点「%s」" % String(pick["text"]), "自然", pick)
	return r


## 普通事件：[param id] 自然出现就用，不然挂到最近的事件点（构造）；按 [param want] 选（"wait" = 第一个耗时项，"free" = 不耗时项）。
## [param hurt] > 0 = 先压低体力这么多（让「体力没满」的选项能选）
static func event(make_game: Callable, diff: StringName, id: StringName, want: String, hurt: int = 0) -> Mod592Run:
	var r := open(make_game, "m592_ev_%s_%s_%s_%d" % [diff, id, want, hurt], diff)
	if not r.ok():
		return r
	var p := r.natural_event(id)
	var tag := "自然"
	if p.is_empty():
		p = r.place_event(id)
		tag = "构造"
	if p.is_empty():
		r.notes.append("没有事件点")
		return r
	if hurt > 0 and r.run.vitality != null:
		r.run.vitality.current = r.run.vitality.maximum - hurt
		r.notes.append("布置：体力压到 %d / %d" % [r.run.vitality.current, r.run.vitality.maximum])
	r.go_to(p)
	if r.run.events.pending_event() == null or r.run.events.pending_event().id != id:
		r.notes.append("到点后待选事件不是 %s（%s）" % [id, String(r.run.events.pending_event().id) if r.run.events.pending_event() != null else "无"])
		return r
	var rows := r.visible_options()
	r.notes.append("事件 %s（点 %d）可见：%s" % [id, r.run.travel.current_id, " / ".join(rows.map(func(x: Dictionary) -> String: return "「%s」%s" % [String(x["text"]), "" if bool(x["enabled"]) else "（灰）"]))])
	var pick := {}
	if want == "free":
		pick = r.find(rows, func(x: Dictionary) -> bool: return r.base_of(int(x["i"])) == 0 and bool(x["enabled"]))
	else:
		pick = r.find(rows, func(x: Dictionary) -> bool: return r.base_of(int(x["i"])) > 0)
	if not pick.is_empty():
		r.take("%s「%s」" % [id, String(pick["text"])], tag, pick)
	return r


## 营地里认帐篷的那个选项（照营地屏：有「继续」又有「回体力」）
static func is_tent(opt: EventOption) -> bool:
	return opt != null and opt.outcomes.any(func(o): return o is Proceed) and opt.outcomes.any(func(o): return o is RestoreVitality)


## 构造：休息事件的副本里给帐篷再加一个原地耗时（+3），看文字只报第一个
static func double_wait(make_game: Callable, diff: StringName) -> Mod592Run:
	var r := open(make_game, "m592_double_%s" % diff, diff)
	if not r.ok():
		return r
	var p := r.nearest(&"rest")
	if p.is_empty():
		return r
	var node := r.run.map.get_node(p[p.size() - 1])
	var src: EventDef = r.run.events.event_defs.get(StringName(String(node.content.get("event", "rest_default"))), null)
	if src == null:
		src = r.run.events.event_defs.get(&"rest_default", null)
	var copy := src.duplicate(true) as EventDef
	copy.id = &"mod592_double_rest"
	for opt in copy.options:
		if is_tent(opt as EventOption):
			var more := PassTime.new()
			more.actions = 3
			(opt as EventOption).outcomes.append(more)
	r.run.events.event_defs[copy.id] = copy
	node.content["event"] = String(copy.id)
	r.notes.append("构造：休息点 %d 换成副本 %s（帐篷多一个原地耗时 3）" % [node.id, copy.id])
	r.go_to(p)
	var rows := r.visible_options()
	var tent := r.find(rows, func(x: Dictionary) -> bool: return String(x["key"]) == "piece:tent")
	if not tent.is_empty():
		r.take("帐篷（两个原地耗时 2 + 3）", "构造", tent)
	return r


## 构造：暂停倒计时模块（无倒计时）后点帐篷：文字仍写「倒计时 −2」，倒计时不动
static func no_countdown(make_game: Callable) -> Mod592Run:
	var r := open(make_game, "m592_nocd", &"ascension_9", false)
	if not r.ok():
		return r
	var p := r.nearest(&"rest")
	if p.is_empty():
		return r
	r.go_to(p)
	var rows := r.visible_options()
	var tent := r.find(rows, func(x: Dictionary) -> bool: return String(x["key"]) == "piece:tent")
	if not tent.is_empty():
		r.take("帐篷（倒计时暂停）", "构造", tent)
	return r
#endregion
