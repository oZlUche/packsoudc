## P07-T31 appraiser "give up the first results, appraise another piece" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_redraw.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_redraw.gd -- --table    <- the ways and the A2 checks
##     godot --headless --path . --script res://tools/p07/p07_trial_redraw.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                           <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_redraw.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                           <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_redraw.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const W := preload("res://ui/game/p07_trial_redraw_window.gd")
const STEPS: Array[String] = ["open", "goal", "shown", "refused", "preview", "redraw", "take_first", "keep_end", "twice", "hints",
	"early", "same", "mail", "resend", "save", "chapter", "full", "no_s3", "alone", "stale", "undo", "focus", "leave", "reopen", "close"]
const SHOTS: Array[String] = ["open", "shown", "refused", "preview", "redraw", "take_first", "twice", "hints", "mail", "full",
	"no_s3", "alone"]
const SEED := 20261217
const NARROW := Vector2(900, 0)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialRedrawWindow = null
var _opened := false
var _frames := 0
var _i := 0
var _bad := 0
var _uid0 := 0
var _rand0 := 0
var _files0 := {}
var _st := {}
var _snap := false


## Every file under user:// with its md5 (logs and caches left out)
static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	if opts.has("table"):
		finish(_table())
		return
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_narrow = opts.has("narrow")
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	_opener = Button.new()
	_opener.text = "P07-T31"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


static func _brief(r: Dictionary) -> String:
	var rec: Dictionary = r["record"]
	var ch: PackedStringArray = []
	for c in r["changed"]:
		ch.append("%s %s→%s" % [c["key"], str(c["from"]), str(c["to"])])
	return "%s | round %d | gave_up %s | took %s | used %s other %s | changed %s" % [r["state_a"], int(rec.get("round", 0)),
		str(rec.get("gave_up", [])), str(rec.get("took", {})), str(r["left"]["used"]), str(r["left"]["other"]), ", ".join(ch)]


static func _pk(t: Dictionary, key: String, slot: int) -> Dictionary:
	return T.pick_slot(T.choose(t, key)["trial"], slot)["trial"]


func _table() -> int:
	print("起点：%s" % str(T.result(T.fresh())["pieces"]))
	print("原样：%s" % str(T.original(T.SM_MAIN)["a"]))
	print("")
	print("| way | acts | state | round | gave up | took | left | changed | verdict |")
	print("|---|---|---|---|---|---|---|---|---|")
	for id in T.ROUTE_ORDER:
		var r := T.route(id)
		print("| %s | %s | %s | %s %s |" % [id, str(T.ROUTES[id]), _brief(r).replace(" | ", " | "), r["state"], str(r["gaps"])])
	print("")
	print("A2：每一项是「动作 → 结果」")
	var first: Dictionary = T.appraise(_pk(T.fresh(), "sw_a", 0))["trial"]
	print("- 未拒就换丙 0：%s" % T.other(_pk(first, "sw_c", 0))["why"])
	var ref: Dictionary = T.take(first, -1)["trial"]
	print("- 拒绝后 others：%s" % str(T.result(ref)["others"]))
	print("- 拒绝后换甲 0（同件）：%s；换链甲：%s" % [T.other(_pk(ref, "sw_a", 0))["why"], T.other(_pk(ref, "mail", 0))["why"]])
	var b0: Dictionary = T.take(T.appraise(_pk(T.fresh(), "sw_b", 0))["trial"], -1)["trial"]
	print("- 先看乙 0 拒绝后换乙 1（同件换槽）：%s" % T.other(_pk(b0, "sw_b", 1))["why"])
	var full: Dictionary = T.take(T.appraise(_pk(T.fresh(T.SM_FULL), "sw_a", 0))["trial"], -1)["trial"]
	var fo := T.other(_pk(full, "sw_c", 0))
	print("- 三张都有：初选 %s；换丙 0 原权重 %s；单抽 %s，按 seed_of(…,2) 另算 %s，一致 %s" % [str(T.result(full)["record"]["first"]["drawn"]),
		str(fo["res"]["plain"]), str(T.result(fo["trial"])["record"]["second"]["drawn"]), str(fo["res"]["expect"]), str(fo["res"]["agree"])])
	var n: Dictionary = T.take(T.appraise(_pk(T.fresh(T.SM_NO_S3), "sw_a", 0))["trial"], -1)["trial"]
	print("- 没有另看一件：拒绝后 %s，换丙 0：%s" % [_brief(T.result(n)), T.other(_pk(n, "sw_c", 0))["why"]])
	var al: Dictionary = T.take(T.appraise(_pk(T.fresh(T.SM_ALONE), "sw_a", 0))["trial"], -1)["trial"]
	print("- 没有第二件合格：%s，换丙 0：%s" % [_brief(T.result(al)), T.other(_pk(al, "sw_c", 0))["why"]])
	var sw: Dictionary = T.other(_pk(ref, "sw_c", 0))["trial"]
	print("- 换件后重发：%s" % T.resend(sw)["why"])
	print("- 拒绝后主动结束：%s，再换：%s" % [_brief(T.result(T.end(ref)["trial"])), T.other(_pk(T.end(ref)["trial"], "sw_c", 0))["why"]])
	print("- 拒绝时读回：%s" % _brief(T.result(T.save(ref)["trial"])))
	var ch: Dictionary = T.next_chapter(ref)["trial"]
	print("- 拒绝时换章：%s，再鉴定乙 0：%s" % [_brief(T.result(ch)), T.appraise(_pk(ch, "sw_b", 0))["why"]])
	var y: Dictionary = T.retry(sw)["trial"]
	print("- 重开后旧副本回调：%s" % T.callback(y, int(sw["gen"]), func(t): return T.take(t, 0))["why"])
	print("- 二次拒绝后取回初选：%s" % T.take(T.route_trial("refuse_twice"), 0)["why"])
	return 0


func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if not _opened:
		_opened = true
		_files0 = user_files()
		_uid0 = ItemInstance._next_uid
		if _replay:
			_mute(true)
		seed(SEED)
		_rand0 = randi()
		seed(SEED)
		if not _replay:
			_opener.grab_focus()
			_w = P07TrialRedrawWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
			_w.on_close = func(): finish(0)
		return false
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 3
	if _frames % gap == 1:
		if _i >= STEPS.size():
			_end()
			return true
		_do(STEPS[_i])
	elif _frames % gap == 2:
		_check(STEPS[_i])
		_snap = _shot != "" and STEPS[_i] in SHOTS
		if not _snap:
			_i += 1
	elif _snap and _frames % gap == 8:
		var path := "%s/p07_t31_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_snap = false
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _press(k: Variant) -> void:
	(k as Button).pressed.emit()


func _fresh(sample := T.SM_MAIN) -> void:
	if String(_w.trial["sample"]) != sample:
		_press(_w.sample_keys[sample])
	if not _w.retry_key.disabled:
		_press(_w.retry_key)


func _pick(key: String, slot: int) -> void:
	_press(_w.piece_keys[key])
	_press(_w.slot_keys[slot])


## Through the real keys: ["appraise"/"other", key, slot] / ["take", k] / ["end"]
func _way(steps: Array, sample := T.SM_MAIN) -> void:
	_fresh(sample)
	for st in steps:
		match String(st[0]):
			"appraise", "other":
				_pick(String(st[1]), int(st[2]))
				_press(_w.act_keys[String(st[0])])
			"take":
				_press(_w.act_keys["keep" if int(st[1]) < 0 else "take%d" % int(st[1])])
			"end":
				_press(_w.act_keys["end"])


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialRedrawWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"shown":
			_way([["appraise", "sw_a", 0]])
		"refused":
			_way([["appraise", "sw_a", 0], ["take", -1]])
		"preview":
			_way([["appraise", "sw_a", 0], ["take", -1]])
			_pick("sw_c", 0)
		"redraw":
			_way(T.ROUTES["redraw"])
		"take_first":
			_way(T.ROUTES["take_first"])
		"keep_end":
			_way(T.ROUTES["keep"])
		"twice":
			_way(T.ROUTES["refuse_twice"])
		"hints":
			_way(T.ROUTES["keep"])
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"early":
			_way([["appraise", "sw_a", 0]])
			_st["early"] = not _w.act_keys.has("other")
		"same":
			_way([["appraise", "sw_a", 0], ["take", -1]])
			_pick("sw_a", 0)
			_press(_w.act_keys["other"])
		"mail":
			_way([["appraise", "sw_a", 0], ["take", -1]])
			_pick("mail", 0)
			_press(_w.act_keys["other"])
		"resend":
			_way([["appraise", "sw_a", 0], ["take", -1], ["other", "sw_c", 0]])
			_press(_w.move_keys["resend"])
		"save":
			_way([["appraise", "sw_a", 0], ["take", -1]])
			_press(_w.move_keys["save"])
		"chapter":
			_way([["appraise", "sw_a", 0], ["take", -1]])
			_press(_w.move_keys["chapter"])
		"full":
			_way([["appraise", "sw_a", 0], ["take", -1], ["other", "sw_c", 0]], T.SM_FULL)
		"no_s3":
			_way([["appraise", "sw_a", 0], ["take", -1]], T.SM_NO_S3)
		"alone":
			_way([["appraise", "sw_a", 0], ["take", -1]], T.SM_ALONE)
		"stale":
			_way([["appraise", "sw_a", 0]])
			_press(_w.retry_key)
			_press(_w.piece_keys["sw_b"])
			_press(_w.slot_keys[0])
			_press(_w.act_keys["appraise"])
			_press(_w.move_keys["stale"])
		"undo":
			_way(T.ROUTES["redraw"])
			_press(_w.undo_key)
		"focus":
			_fresh()
			_press(_w.piece_keys["sw_a"])
			_st["f1"] = _w.focused() == _w.piece_keys["sw_a"]
			_press(_w.slot_keys[0])
			_st["f2"] = _w.focused() == _w.slot_keys[0]
			_press(_w.act_keys["appraise"])
			_st["f3"] = _w.focused() == _w.act_keys["take0"]
			_press(_w.act_keys["keep"])
			_st["f4"] = _w.act_keys.has("other") and _w.focused() == _w.act_keys["end"]
			_press(_w.sample_keys[T.SM_FULL])
			_st["f5"] = _w.focused() == _w.sample_keys[T.SM_FULL]
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialRedrawWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialRedrawWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialRedrawWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	var rec: Dictionary = r["record"]
	var rep := w.report_text()
	var msg := w.message
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: 08S3, appraisal unused, four pieces, the original took A 0, goal folded",
				w.visible and r["held"] == ["08S3"] and not bool(r["left"]["used"]) and w.piece_keys.size() == 4 and w.act_keys.has("appraise")
				and rep.contains(W.tx("r_orig")) and (r["original"]["changed"] as Array).size() == 1 and not w.trial["goal"] and not w.hint_key.visible)
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal")))
		"shown":
			_expect("A 0 shown: take or keep, appraisal used, nothing changed yet", r["state_a"] == A.ST_SHOWN and w.act_keys.has("take0")
				and w.act_keys.has("keep") and bool(r["left"]["used"]) and (r["changed"] as Array).is_empty())
		"refused":
			_expect("refused with 08S3: one more piece only, first results given up on switch", r["state_a"] == A.ST_REFUSED
				and bool(r["left"]["other"]) and w.list_text().contains(W.tx("refused_note")) and w.act_keys["other"].disabled)
		"preview":
			_expect("C 0 chosen: the draw's size only, no result shown, still refused", r["state_a"] == A.ST_REFUSED
				and w.list_text().contains(W.tx("pv_other") % "3") and not w.act_keys["other"].disabled)
		"redraw":
			_expect("A kept, every first result given up, C took one new result: met", r["state"] == T.ST_MET and int(rec["round"]) == 2
				and rec["gave_up"] == rec["first"]["drawn"] and (r["changed"] as Array).size() == 1 and r["changed"][0]["key"] == "sw_c"
				and rep.contains(W.tx("v_met")))
		"take_first":
			_expect("A 0 taken: A changed, not met", r["gaps"].has(T.G_KEEP) and r["changed"][0]["key"] == "sw_a")
		"keep_end":
			_expect("keep and end: nothing changed, nothing left to switch", r["state_a"] == A.ST_DONE and not bool(r["left"]["other"])
				and r["gaps"] == [T.G_GIVE, T.G_TAKE])
		"twice":
			_expect("refused twice: ended, nothing back", r["state_a"] == A.ST_DONE and (r["changed"] as Array).is_empty() and r["gaps"] == [T.G_TAKE]
				and not w.act_keys.has("take0"))
		"hints":
			_expect("hint 1: stopped after the refusal; hint 2: another piece by id", String(_st["h1"]).contains(W.tx("h_give"))
				and rep.contains(W.tx("h_id")) and int(w.trial["hint"]) == 2)
		"early":
			_expect("before a refusal no switch key is offered", bool(_st["early"]) and r["state_a"] == A.ST_SHOWN)
		"same":
			_expect("the same piece: refused, still refused state", msg == W.reason(A.X_SAME) and r["state_a"] == A.ST_REFUSED)
		"mail":
			_expect("the chain mail: refused (trunk)", msg == W.reason(A.X_TRUNK) and r["state_a"] == A.ST_REFUSED)
		"resend":
			_expect("the same confirm after the switch: nothing recorded", msg == W.reason(T.W_REPLAY) and (w.trial["acts"] as Array).size() == 3)
		"save":
			_expect("read back while refused: the same choice, appraisal still used", r["state_a"] == A.ST_REFUSED and bool(r["left"]["used"]))
		"chapter":
			_expect("chapter change: the refusal closes, no new appraisal", int(r["ch"]) == 2 and r["state_a"] == A.ST_DONE and not bool(r["left"]["other"]))
		"full":
			_expect("all three cards: two first results given up, C on the original weights, one result (compared only)",
				(rec["gave_up"] as Array).size() == 2 and (rec["second"]["drawn"] as Array).size() == 1 and r["state"] == T.ST_COMPARE
				and bool((r["rows"] as Array).back()["agree"]))
		"no_s3":
			_expect("no Another piece: a refusal ends it", r["state_a"] == A.ST_DONE and not w.act_keys.has("other"))
		"alone":
			_expect("no second qualified piece: nothing to switch to", r["state_a"] == A.ST_REFUSED and (r["others"] as Array).is_empty()
				and not bool(r["left"]["other"]))
		"stale":
			_expect("an older copy's callback: refused, the new copy unchanged", msg == W.reason(T.W_STALE) and r["state_a"] == A.ST_SHOWN
				and int(rec["first"]["uid"]) == int(w._piece_of("sw_b")["uid"]))
		"undo":
			_expect("step back: C's result shown again", r["state_a"] == A.ST_SHOWN and int(rec["round"]) == 2)
		"focus":
			_expect("keyboard: piece, slot, appraise → take, keep → end, sample chip",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and bool(_st["f4"]) and bool(_st["f5"]))
		"reopen":
			_expect("open again: a fresh start (goal folded, nothing done)", (w.trial["acts"] as Array).is_empty() and not w.trial["goal"])
