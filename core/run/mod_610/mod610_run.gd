## MOD-610 场景：真实游戏屏（自由模式 / 序章、种子 7、关猎手、体力抬高）。到休息营地 / 搜索点 / 普通事件点，
## 读玩家看得见的选项，在独立副本里给出 {pass_time_phrase}（Mod610Phrase）：旧模板 + 带短语的上下文（应与宿主逐字同）、
## 草稿模板 + 带短语的上下文（新写法）；量最终可见的宽度与换行；悬停、按设置切语言、重开都核对不扣时；
## 最后用玩家同一入口（点物件 / 按按钮）执行，前后对账（行动、倒计时、ActionPreview.waiting）。截图时把副本文字放到真屏控件上（show_copy）。
## 界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod610Run
extends RefCounted

const KEY := "mod610"
const CHAPTER := &"free_mode"
const SEED := 7
const PLAIN := [&"battle", &"empty", &"search", &"resource", &"event", &"junction", &"elite", &"random", &"chest"]

const HOST_POINTS := [
	{"at": "ui/game/rest_camp_screen.gd _build_pieces / _on_piece_hovered / _extra_option / click / _reopen", "use": "营地物件悬停字 = 选项文字（悬停窗正文宽、字号量换行）；下方按钮；点物件 = choose_event；重开 = 原地重画"},
	{"at": "ui/game/event_screen.gd _open_options / _fit_option / _rebuild / choose", "use": "选项按钮一行、缩字号到放得下、再不行就裁；切语言后 _rebuild"},
	{"at": "core/text/text_template.gd option_context / plain + core/text/text_params.gd", "use": "上下文副本里多放 {pass_time_phrase}（旧键不动，旧模板逐字同宿主）；草稿模板按标点分句整句换"},
	{"at": "core/run/events/event_option.gd label_for(lang) + core/text/names.gd pick", "use": "中英模板各取一份（不切全局语言也能生成）"},
	{"at": "core/text/ui_text.gd lang", "use": "切语言照主菜单 toggle_language：settings.language → save_settings → UiText.apply → 原地重画"},
	{"at": "core/run/modules/countdown_module.gd spent_at / has_countdown", "use": "实扣倒计时 = spent_at 前后差；序章无倒计时、模块暂停（paused）只写耗时"},
	{"at": "core/run/action_preview.gd waiting", "use": "原地耗时预览，与 spent_at 双向核对"},
	{"at": "core/run/node_events.gd choose / option_state / option_params", "use": "能不能选、为什么、事件结算"},
	{"at": "save / load", "use": "Mod610Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var notes: Array[String] = []
var ops: Array[Dictionary] = []
var looks: Array[Dictionary] = []
var checks: Array[Dictionary] = []
var difficulty: StringName = &""
var _resolved := 0


static func save(cfg: Mod610Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod610Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod610Config.from({})
	return Mod610Config.from(m["cfg"])


static func look(cfg: Mod610Config, r: RunState, opt: EventOption, ctx: Dictionary) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var p := Mod610Phrase.parts(opt)
	var c := Mod610Phrase.cost(r, int(p["base"]))
	return {"why": "", "cost": c, "zh": Mod610Phrase.render(opt, ctx, c, "zh"), "en": Mod610Phrase.render(opt, ctx, c, "en"),
		"follow_zh": Mod610Phrase.follow_line(p["follow"], "zh"), "follow_en": Mod610Phrase.follow_line(p["follow"], "en")}


#region 开局
## [param diff] 空 = 不选（列表第一档，普通）；[param countdown] 假 = 暂停倒计时模块（构造：无倒计时）
## [param chapter] = &"prologue"：序章（自然无倒计时），用新的一局同一条直开教程的路（GameFlow.begin_direct），不经开局屏
static func open(make_game: Callable, prefix: String, diff: StringName, countdown: bool = true, chapter: StringName = CHAPTER) -> Mod610Run:
	var r := Mod610Run.new()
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
	if chapter != CHAPTER:
		var ch: ChapterDef = null
		for gch in r.flow.chapters:
			if gch.id == chapter:
				ch = gch
		r.flow.begin_direct(ch, SEED)
		if r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
			r.flow.close_briefing()
	else:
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
	r.notes.append("布置：%s%s，关猎手、体力抬满 9999%s" % ["" if chapter == CHAPTER else String(chapter) + " · ", r.diff_name(), "、暂停倒计时" if not countdown else ""])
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


## 一个看得见的选项（[method visible_options] 的一行）在当前起点的说明：原文（中 / 英，宿主同一条路）、副本（换显示参数）、分列说明行、
## 看得见的数、能不能选、条件后果，以及宽度 / 换行（营地 = 悬停窗正文宽；事件 = 选项按钮一行缩字号）
func describe(o: Dictionary) -> Dictionary:
	var def := current_def()
	var i := int(o["i"])
	var opt := def.options[i] as EventOption if def != null and i >= 0 and i < def.options.size() else null
	var octx := host_ctx(o, opt)
	var p := Mod610Phrase.parts(opt)
	var c := Mod610Phrase.cost(run, int(p["base"]))
	var why := String(o.get("why", ""))
	if why == "" and not bool(o["enabled"]) and run.events.pending_event() != null and i >= 0:
		why = String(run.events.option_state(i)["why"])
	var out := {"key": String(o["key"]), "i": i, "visible": String(o["text"]), "enabled": bool(o["enabled"]), "why": why, "lang": UiText.lang,
		"base": p["base"], "first": p["first"], "count": p["count"], "follow": p["follow"], "conditional": not (p["follow"] as Array).is_empty(), "cost": c}
	for lang in ["zh", "en"]:
		var orig := Mod610Phrase.original(opt, octx, lang)
		var rd := Mod610Phrase.render(opt, octx, c, lang)
		var ln := Mod610Phrase.follow_line(p["follow"], lang)
		var dr: Dictionary = rd["draft"]
		out["orig_" + lang] = orig
		out["old_" + lang] = String(rd["old"])
		out["old_same_" + lang] = String(rd["old"]) == orig
		out["copy_" + lang] = String(rd["fresh"])
		out["phrase_" + lang] = String(rd["phrase"])
		out["template_" + lang] = String(dr["template"])
		out["changed_" + lang] = bool(dr["changed"])
		out["clauses_" + lang] = dr["clauses"]
		out["line_" + lang] = ln
		out["defects_" + lang] = Mod610Phrase.defects(String(rd["fresh"]), String(rd["phrase"]))
		out["nums_orig_" + lang] = Mod610Phrase.numbers(orig)
		out["nums_copy_" + lang] = Mod610Phrase.numbers(String(rd["fresh"]))
		out["fit_orig_" + lang] = fit(o, orig)
		out["fit_copy_" + lang] = fit(o, String(rd["fresh"]))
		out["fit_line_" + lang] = fit(o, ln)
	out["visible_is_orig"] = String(o["text"]) == String(out["orig_" + UiText.lang])
	return out


## 宿主给这个选项渲染时用的上下文（营地物件 / 下方按钮：option_context(ctx, opt)；事件屏：再带点与 option_params）
func host_ctx(o: Dictionary, opt: EventOption) -> Dictionary:
	var ctx := TextTemplate.context_for(run, run.current_node(), {})
	if opt == null:
		return ctx
	if String(o["key"]).begins_with("button:"):
		var octx := TextTemplate.option_context(ctx, opt, run.current_node())
		if run.events.pending_event() != null:
			octx.merge(run.events.option_params(int(o["i"])), true)
		return octx
	return TextTemplate.option_context(ctx, opt)


## 量一段字：营地物件 → 悬停窗正文（宽 = 正文最小宽，字号 = 正文字号）折几行；事件按钮 → 宿主缩字规则（一行，最小 14 号，还放不下就裁）
func fit(o: Dictionary, text: String) -> Dictionary:
	var ov: Object = game.call("overlay")
	if ov == null:
		return {}
	var key := String(o["key"])
	if key.begins_with("piece:"):
		var tip: Object = ov.get("_tip")
		var panel: Object = tip.get("_panel") if tip != null else null
		var body: Object = panel.get("body") if panel != null else null
		if body == null:
			return {}
		var font: Font = body.call("get_theme_font", "normal_font")
		var px: int = body.call("get_theme_font_size", "normal_font_size")
		var width: float = (body.get("custom_minimum_size") as Vector2).x
		if width <= 0.0:
			width = float(panel.get("full_width"))
		var m := Mod610Phrase.measure(font, text, px, width)
		return {"kind": "tip", "px": px, "width": width, "lines": m["lines"], "w": m["w"]}
	var b: Object = o.get("btn")
	if b == null or not is_instance_valid(b):
		return {}
	var font2: Font = b.call("get_theme_font", "font")
	var base_px: int = b.call("get_meta", &"text_fit_base", b.call("get_theme_font_size", "font_size"))
	var room := float(ov.get("_page_w")) if ov.get("_page_w") != null else 0.0
	var box: StyleBox = b.call("get_theme_stylebox", "normal")
	if box != null:
		room -= box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT)
	var icon: Texture2D = b.get("icon")
	if icon != null:
		room -= float(icon.get_width()) + float(b.call("get_theme_constant", "h_separation"))
	if key.begins_with("extra:"):
		var m2 := Mod610Phrase.measure(font2, text, base_px, -1.0)
		return {"kind": "key", "px": base_px, "width": -1.0, "lines": 1, "w": m2["w"], "clipped": false}
	var f := Mod610Phrase.fit_one_line(font2, text, base_px, room)
	return {"kind": "button", "px": f["px"], "base_px": base_px, "width": room, "lines": 1, "w": f["w"], "clipped": f["clipped"]}


## 屏上全部选项现在的说明 + 没出按钮的（锁着就藏）。[param stage] 记在哪一步看的
func read(stage: String, record: bool = true) -> Dictionary:
	var rows := visible_options()
	var descs: Array[Dictionary] = []
	for o in rows:
		descs.append(describe(o))
	var look_ := {"stage": stage, "snap": snap(), "rows": descs, "hidden": hidden_entries(rows)}
	if record:
		looks.append(look_)
	return look_


## 选项定义里有、屏上没出的（锁着就藏的；营地同一件造物上没选中的那个）：{i, label, base, why}
func hidden_entries(rows: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var def := current_def()
	if def == null:
		return out
	var shown := {}
	for o in rows:
		shown[int(o["i"])] = true
	for i in def.options.size():
		if shown.has(i):
			continue
		var opt := def.options[i] as EventOption
		var why := String(run.events.option_state(i)["why"]) if run.events.pending_event() != null else "营地已用过一份、这一屏不列"
		out.append({"i": i, "label": opt.label_for("zh"), "base": int(Mod610Phrase.parts(opt)["base"]), "why": why, "hide_when_locked": opt.hide_when_locked})
	return out


## 悬停 [param times] 次（营地物件走宿主 _on_piece_hovered 开关悬停窗；事件按钮发 mouse_entered / exited）：前后存档、行动、倒计时不动；悬停窗字每次一样
func hover(o: Dictionary, times: int = 3) -> Dictionary:
	var s0 := snap()
	var ov: Object = game.call("overlay")
	var texts: Array[String] = []
	for k in times:
		var key := String(o["key"])
		if key.begins_with("piece:"):
			var pc: Object = ov.call("piece", StringName(key.trim_prefix("piece:")))
			ov.call("_on_piece_hovered", true, pc)
			var tip: Object = ov.get("_tip")
			var body: Object = tip.get("_panel").get("body") if tip != null and tip.get("_panel") != null else null
			texts.append(String(body.get("text")) if body != null else "")
			ov.call("_on_piece_hovered", false, pc)
		else:
			var b: Object = o.get("btn")
			if b != null and is_instance_valid(b):
				(b as Control).mouse_entered.emit()
				(b as Control).mouse_exited.emit()
			texts.append(String(b.get("text")) if b != null and is_instance_valid(b) else "")
	tick()
	var s1 := snap()
	var same_text := true
	for t in texts:
		same_text = same_text and t == texts[0]
	return {"key": String(o["key"]), "times": times, "texts": texts, "same_text": same_text, "still": _still(s0, s1)}


## 两份快照里行动、倒计时、体力、钱、事件结算、营地已用、存档都一样
static func _still(s0: Dictionary, s1: Dictionary) -> bool:
	for k in ["clock", "spent", "vit", "money", "resolved", "rest_used", "save"]:
		if s0[k] != s1[k]:
			return false
	return true


## 原地重画（营地 / 事件屏都走 GameScreen._reopen，与收起背包同一条路）
func reopen() -> void:
	var ov: Object = game.call("overlay")
	if ov == null:
		return
	if ov.has_method("_rebuild"):
		ov.call("_rebuild")
	else:
		ov.call("_reopen", ov.get("_payload"))
	tick()


## 照主菜单「语言」按钮那条路切语言：改设置、存盘、UiText.apply(设置)，再原地重画
func set_language(lang: String) -> void:
	if flow.settings == null:
		flow.settings = GameSettings.new()
	flow.settings.language = lang
	flow.save_settings()
	UiText.apply(flow.settings)
	reopen()


## 把副本文字放到真屏的控件上（截图用，只改这一屏的控件、不改选项 / 模板 / 存档）：营地物件 = 悬停窗正文；事件按钮 = 按钮字，再走宿主缩字
func show_copy(o: Dictionary, text: String) -> void:
	var ov: Object = game.call("overlay")
	var key := String(o["key"])
	if key.begins_with("piece:"):
		var pc: Object = ov.call("piece", StringName(key.trim_prefix("piece:")))
		if bool(pc.get("enabled")):
			pc.set("effect", text)
		ov.call("_on_piece_hovered", true, pc)
		return
	var b: Object = o.get("btn")
	if b != null and is_instance_valid(b):
		b.set("text", text)
		if ov.has_method("_fit_option"):
			ov.call("_fit_option", b)


## 切到英文重画、读；切回中文重画、读：屏上字 = 宿主那种语言的原文，副本跟着换语言；前后不扣时
func switch_lang() -> Dictionary:
	var keep := UiText.lang
	var s0 := snap()
	set_language("en")
	var en := read("切到英文重画", false)
	set_language("zh")
	var zh := read("切回中文重画", false)
	set_language(keep)
	var s1 := snap()
	var en_ok := true
	for d in en["rows"]:
		en_ok = en_ok and bool(d["visible_is_orig"])
	var zh_ok := true
	for d in zh["rows"]:
		zh_ok = zh_ok and bool(d["visible_is_orig"])
	return {"en_is_orig": en_ok, "zh_is_orig": zh_ok, "still": _still(s0, s1), "en_rows": (en["rows"] as Array).size(), "zh_rows": (zh["rows"] as Array).size()}


## 确认前（读、说明）→ 按下 → 对账：实际行动 = 基础耗时、实际倒计时 = 副本说明里的数 = 同一起点 spent_at = ActionPreview.waiting
## 截图模式：场景走到确认前就停（不按）
static var no_take := false


func take(name: String, tag: String, o: Dictionary) -> Dictionary:
	if no_take:
		return {}
	var d0 := describe(o)
	var again := describe(o)
	var s0 := snap()
	var took := press(o)
	tick()
	var s1 := snap()
	var dd := delta(s0, s1)
	var op := {"name": name, "tag": tag, "row": d0, "took": took, "before": s0, "after": s1, "diff": dd, "judge": judge(d0, dd, took),
		"repeat_same": str(again) == str(d0), "event": String(current_def().id) if current_def() != null else ""}
	ops.append(op)
	return op


static func delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var out := {}
	for k in ["clock", "vit", "money", "bands", "resolved", "rest_used"]:
		out[k] = int(after.get(k, 0)) - int(before.get(k, 0))
	out["countdown"] = int(after["spent"]) - int(before["spent"]) if int(before.get("spent", -1)) >= 0 else -1
	return out


## 实际与说明比。灰的点了没接 = 什么都不该动
static func judge(d: Dictionary, dd: Dictionary, took: bool) -> Dictionary:
	if not took:
		var still := int(dd["clock"]) == 0 and int(dd["countdown"]) <= 0 and int(dd["resolved"]) == 0 and int(dd["rest_used"]) == 0 and int(dd["vit"]) == 0 and int(dd["money"]) == 0
		return {"refused": true, "actions_ok": still, "countdown_ok": still, "preview_ok": still, "copy_ok": still, "orig_ok": still}
	var c: Dictionary = d["cost"]
	var cd := int(dd["countdown"])
	var res := {"refused": false, "actions_ok": int(dd["clock"]) == int(d["base"]), "countdown_ok": cd == int(c["countdown"]) or (int(d["base"]) == 0 and cd <= 0),
		"preview_ok": bool(c["agree"]) and (int(c["preview_cd"]) == cd or (int(c["preview_cd"]) < 0 and cd <= 0))}
	for lang in ["zh", "en"]:
		var nc: Dictionary = d["nums_copy_" + lang]
		var no: Dictionary = d["nums_orig_" + lang]
		var copy_ok := true
		var orig_ok := true
		if int(d["base"]) > 0:
			var time_ok := (nc["time"] as Array).size() == 1 and int(nc["time"][0]) == int(dd["clock"])
			if bool(c["has_cd"]):
				copy_ok = time_ok and (nc["cd"] as Array).size() == 1 and int(nc["cd"][0]) == cd
				orig_ok = not (no["cd"] as Array).is_empty() and int(no["cd"][0]) == cd
			else:
				copy_ok = time_ok and (nc["cd"] as Array).is_empty()
				orig_ok = (no["cd"] as Array).is_empty()
		res["copy_ok_" + lang] = copy_ok
		res["orig_ok_" + lang] = orig_ok
	res["copy_ok"] = bool(res["copy_ok_zh"]) and bool(res["copy_ok_en"])
	res["orig_ok"] = bool(res["orig_ok_zh"]) and bool(res["orig_ok_en"])
	return res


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
	return int(Mod610Phrase.parts(def.options[i] as EventOption)["base"]) if def != null and i >= 0 and i < def.options.size() else 0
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
## 到了营地 / 事件屏：读一遍；每个选项悬停三次；切英文再切回；原地重开再读。都不该扣时
func survey(stage: String) -> Dictionary:
	var first := read(stage)
	for o in visible_options():
		var h := hover(o)
		h["kind"] = "hover"
		h["stage"] = stage
		checks.append(h)
	var lang := switch_lang()
	lang["kind"] = "lang"
	lang["stage"] = stage
	checks.append(lang)
	var s0 := snap()
	reopen()
	var again := read(stage + " · 原地重开", false)
	var same := (first["rows"] as Array).size() == (again["rows"] as Array).size()
	for k in mini((first["rows"] as Array).size(), (again["rows"] as Array).size()):
		var x: Dictionary = first["rows"][k]
		var y: Dictionary = again["rows"][k]
		same = same and x["copy_zh"] == y["copy_zh"] and x["copy_en"] == y["copy_en"] and x["line_zh"] == y["line_zh"] and x["visible"] == y["visible"]
	checks.append({"kind": "reopen", "stage": stage, "same": same, "still": _still(s0, snap())})
	return first


func pick(key: String) -> Dictionary:
	return find(visible_options(), func(x: Dictionary) -> bool: return String(x["key"]) == key)


## 休息营地（自然）。[param extra]：-1 = 先篝火，再看灰掉的帐篷、重开、路标取消；0 / 1 = 来回走到「耗 2」不多扣 / 正好多扣的起点再点帐篷（进阶取整边界）
static func camp(make_game: Callable, diff: StringName, extra: int = -1, chapter: StringName = CHAPTER) -> Mod610Run:
	var r := open(make_game, "m610_camp_%s_%d_%s" % [diff, extra, chapter], diff, true, chapter)
	if not r.ok():
		r.notes.append("没到地图（阶段 %d）" % (int(r.run.phase) if r.run != null else -1))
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
	r.notes.append("到休息点 %d：事件 %s" % [r.run.travel.current_id, String(r.current_def().id) if r.current_def() != null else "无"])
	r.survey("到营地")
	if extra >= 0:
		var tent := r.pick("piece:tent")
		if not tent.is_empty():
			r.take("帐篷（%s）" % ("多扣边界" if extra == 1 else "不多扣边界"), "自然 + 布置起点", tent)
		return r
	var fire := r.pick("piece:fire")
	if not fire.is_empty():
		r.take("篝火", "自然", fire)
	r.survey("篝火之后回营地")
	var tent2 := r.pick("piece:tent")
	if not tent2.is_empty():
		r.take("帐篷（同一份已用，灰）", "自然", tent2)
	var post := r.pick("piece:sign")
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


## 搜索点（自然）：「搜索（倒计时 −N）」之后另算开搜索
static func search(make_game: Callable, diff: StringName) -> Mod610Run:
	var r := open(make_game, "m610_search_%s" % diff, diff)
	if not r.ok():
		return r
	var p := r.nearest(&"search")
	if p.is_empty():
		r.notes.append("走不到搜索点")
		return r
	r.go_to(p)
	r.survey("到搜索点")
	var pk := r.find(r.visible_options(), func(x: Dictionary) -> bool: return r.base_of(int(x["i"])) > 0)
	if not pk.is_empty():
		r.take("搜索点「%s」" % String(pk["text"]), "自然", pk)
	return r


## 普通事件：[param id] 自然出现就用，不然挂到最近的事件点（构造）。[param want]："wait" = 第一个耗时项；"free" = 不耗时且能选的（取消）；
## "grey" = 第一个灰的耗时项。[param hurt] > 0 = 先压低体力
static func event(make_game: Callable, diff: StringName, id: StringName, want: String, hurt: int = 0) -> Mod610Run:
	var r := open(make_game, "m610_ev_%s_%s_%s_%d" % [diff, id, want, hurt], diff)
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
		r.notes.append("到点后待选事件不是 %s" % id)
		return r
	r.survey("事件 %s（%s）" % [id, tag])
	var rows := r.visible_options()
	var pk := {}
	match want:
		"free": pk = r.find(rows, func(x: Dictionary) -> bool: return r.base_of(int(x["i"])) == 0 and bool(x["enabled"]))
		"grey": pk = r.find(rows, func(x: Dictionary) -> bool: return r.base_of(int(x["i"])) > 0 and not bool(x["enabled"]))
		_: pk = r.find(rows, func(x: Dictionary) -> bool: return r.base_of(int(x["i"])) > 0 and bool(x["enabled"]))
	if not pk.is_empty():
		r.take("%s「%s」" % [id, String(pk["text"])], tag, pk)
	return r


## 营地里认帐篷的那个选项（照营地屏：有「继续」又有「回体力」）
static func is_tent(opt: EventOption) -> bool:
	return opt != null and opt.outcomes.any(func(o): return o is Proceed) and opt.outcomes.any(func(o): return o is RestoreVitality)


## 构造：休息事件的副本里给帐篷再加一个原地耗时（+3）：原文只报第一个，副本按合计算
static func double_wait(make_game: Callable, diff: StringName) -> Mod610Run:
	var r := open(make_game, "m610_double_%s" % diff, diff)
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
	copy.id = &"mod610_double_rest"
	for opt in copy.options:
		if is_tent(opt as EventOption):
			var more := PassTime.new()
			more.actions = 3
			(opt as EventOption).outcomes.append(more)
	r.run.events.event_defs[copy.id] = copy
	node.content["event"] = String(copy.id)
	r.notes.append("构造：休息点 %d 换成副本 %s（帐篷多一个原地耗时 3）" % [node.id, copy.id])
	r.run.vitality.current = r.run.vitality.maximum - 50
	r.go_to(p)
	r.survey("营地（帐篷 2 + 3）")
	var tent := r.pick("piece:tent")
	if not tent.is_empty():
		r.take("帐篷（两个原地耗时 2 + 3）", "构造", tent)
	return r


## 构造：暂停倒计时模块（无倒计时）后点帐篷：原文仍写「倒计时 −2」，副本只列耗时
static func no_countdown(make_game: Callable) -> Mod610Run:
	var r := open(make_game, "m610_nocd", &"ascension_9", false)
	if not r.ok():
		return r
	var p := r.nearest(&"rest")
	if p.is_empty():
		return r
	r.run.vitality.current = r.run.vitality.maximum - 50
	r.go_to(p)
	r.survey("营地（倒计时暂停）")
	var tent := r.pick("piece:tent")
	if not tent.is_empty():
		r.take("帐篷（倒计时暂停）", "构造", tent)
	return r
#endregion
