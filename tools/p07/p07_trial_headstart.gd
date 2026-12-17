## P07-T23 Andreus "block the first blow, let Head Start add once more" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_headstart.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_headstart.gd -- --table    <- every scene x insight 1 / 2, event by event
##     godot --headless --path . --script res://tools/p07/p07_trial_headstart.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                              <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_headstart.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                              <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_headstart.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const W := preload("res://ui/game/p07_trial_headstart_window.gd")
const SR := preload("res://tools/p07/p07_andreus_combos.gd")
const STEPS: Array[String] = ["open", "goal", "pick1", "pick2", "guess_wrong", "stepwise", "hints", "self_loss", "prefix",
	"zero", "counter", "miss", "multi", "tail", "resend", "undo", "focus", "leave", "reopen", "close"]
const SHOTS: Array[String] = ["open", "pick1", "pick2", "stepwise", "hints", "self_loss", "prefix", "zero", "miss", "tail",
	"resend"]
const SEED := 20261217
const NARROW := Vector2(900, 0)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialHeadstartWindow = null
var _opened := false
var _frames := 0
var _i := 0
var _bad := 0
var _uid0 := 0
var _rand0 := 0
var _files0 := {}
var _st := {}
var _snap := false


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
	_opener.text = "P07-T23"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _table() -> int:
	print("| scene | insight | event | side / kind | hit | segs | head no. | head + | blow in | see stops | life lost | lost so far | see used | head over |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var ends: Array = []
	for sc in T.SCENES:
		for ins in T.PICKS:
			var s := T.start(int(ins))
			for ev in T.events(sc):
				var r := T.send(s, ev)
				s = r["state"]
				var res: Dictionary = r["res"]
				print("| %s | %d | %s | %s %s | %s | %d | %d | %d | %d | %d | %d | %d | %s | %s |" % [sc, int(ins), ev["id"], ev["side"],
					String(ev.get("kind", "")), str(ev.get("hit", "")), int(ev.get("segments", 1)), int(res.get("head_n", 0)),
					int(res.get("head", 0)), int(res.get("loss_in", ev.get("amount", 0))) if String(ev["side"]) != "me" else 0,
					int(res.get("absorbed", 0)), int(res.get("loss", 0)), int(s["lost"]), s["see_used"], s["head_over"]])
			var sd := T.side(sc, int(ins), [["all"]])
			ends.append("- %s · 洞察 %d：两次自主命中先手 %s，合计 %d，掉血 %d，识破%s，洞察仍 %d" % [sc, int(ins), str(sd["gains"]), int(sd["total"]),
				int(sd["lost"]), "已用" if bool(sd["see_used"]) else "未用", int(sd["insight_after"])])
	print("")
	print("各场景结论（全部揭晓后）：")
	for line in ends:
		print(line)
	var main := T.result(T.reveal_all(T.pick(T.fresh(), 2)["trial"])["trial"])
	print("")
	print("原题判定：洞察 2 → %s %s；洞察 1 → %s %s" % [main["state"], str(main["gaps"]),
		T.result(T.reveal_all(T.pick(T.fresh(), 1)["trial"])["trial"])["state"], str(T.result(T.reveal_all(T.pick(T.fresh(), 1)["trial"])["trial"])["gaps"])])
	return 0


func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if not _opened:
		_opened = true
		_files0 = SR.user_files()
		_uid0 = ItemInstance._next_uid
		if _replay:
			_mute(true)
		seed(SEED)
		_rand0 = randi()
		seed(SEED)
		if not _replay:
			_opener.grab_focus()
			_w = P07TrialHeadstartWindow.open(_host, T.SC_MAIN, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t23_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_snap = false
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), SR.user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _press(k: Variant) -> void:
	(k as Button).pressed.emit()


func _fresh(scene := T.SC_MAIN) -> void:
	if String(_w.trial["scene"]) != scene:
		_press(_w.scene_keys[scene])
	if not _w.retry_key.disabled:
		_press(_w.retry_key)


func _scene(scene: String) -> void:
	_fresh(scene)
	_press(_w.pick_keys["2"])
	_press(_w.all_key)


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialHeadstartWindow.open(_host, T.SC_MAIN, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"pick1":
			_press(_w.pick_keys["1"])
			_press(_w.guess_keys["6"])
			for _n in 3:
				_press(_w.step_key)
		"pick2":
			_press(_w.pick_keys["2"])
		"guess_wrong":
			_fresh()
			_press(_w.pick_keys["2"])
			_press(_w.guess_keys["3"])
			_press(_w.all_key)
		"stepwise":
			_fresh()
			_press(_w.pick_keys["2"])
			_press(_w.step_key)
		"hints":
			_fresh()
			_press(_w.pick_keys["1"])
			_press(_w.all_key)
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"self_loss":
			_scene(T.SC_SELF)
		"prefix":
			_scene(T.SC_PREFIX)
		"zero":
			_scene(T.SC_ZERO)
		"counter":
			_scene(T.SC_COUNTER)
		"miss":
			_scene(T.SC_MISS)
		"multi":
			_scene(T.SC_MULTI)
		"tail":
			_scene(T.SC_TAIL)
		"resend":
			_fresh(T.SC_MAIN)
			_press(_w.pick_keys["2"])
			_press(_w.step_key)
			_press(_w.step_key)
			_press(_w.resend_key)
			_press(_w.step_key)
			_press(_w.resend_key)
		"undo":
			_press(_w.undo_key)
			_press(_w.undo_key)
			_press(_w.undo_key)
		"focus":
			_fresh()
			_press(_w.pick_keys["2"])
			_st["f1"] = _w.focused() == _w.pick_keys["2"]
			_press(_w.guess_keys["6"])
			_st["f2"] = _w.focused() == _w.guess_keys["6"]
			_press(_w.step_key)
			_st["f3"] = _w.focused() == _w.step_key
			_press(_w.all_key)
			_st["f4"] = _w.focused() == _w.resend_key
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialHeadstartWindow.open(_host, T.SC_MAIN, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialHeadstartWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialHeadstartWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	var m: Dictionary = r["mine"]
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: the main run, nothing picked, Next off, goal folded",
				w.visible and r["scene"] == T.SC_MAIN and int(r["pick"]) == 0 and w.step_key.disabled and not w.trial["goal"]
				and not w.hint_key.visible and w.report_text().contains(W.run_line(T.SC_MAIN)))
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal")))
		"pick1":
			_expect("insight 1, guessed +6, three steps: +3, blocks 6, loses 2, no more; not met, the guess wrong",
				m["gains"] == [3, 0] and int(m["blows"][0]["absorbed"]) == 6 and int(m["lost"]) == 2 and r["state"] == T.ST_NOT_YET
				and not bool(r["guess_right"]) and w.report_text().contains(w.verdict_line()) and w.report_text().contains(w.guess_line()))
		"pick2":
			_expect("re-pick insight 2: the same events, +3 and +6, blocks 8, no loss; met, the guess +6 right",
				m["gains"] == [3, 6] and int(m["blows"][0]["absorbed"]) == 8 and int(m["lost"]) == 0 and r["state"] == T.ST_MET
				and bool(r["guess_right"]) and r["original"]["gains"] == [3, 0])
		"guess_wrong":
			_expect("a wrong guess (+3): still met", r["state"] == T.ST_MET and not bool(r["guess_right"]) and int(r["second"]) == 6)
		"stepwise":
			_expect("one step: +3 so far, not all shown", int(r["shown"]) == 1 and m["gains"] == [3] and r["gaps"] == [T.G_SHOW]
				and w.report_text().contains(W.tx("l_hit") % ["#1", "1", "3"]))
		"hints":
			_expect("hint 1 names #2 and 2 lost; hint 2: 4 + 2 × 1 = 6 against 8",
				String(_st["h1"]).contains(W.tx("h_break") % ["#2", "2"]) and int(w.trial["hint"]) == 2
				and w.report_text().contains(W.tx("h_see") % ["4", "2", "1", "6", "8", "2"]))
		"self_loss":
			_expect("self loss after the first hit: no +6 even with the blow held; compared only",
				m["gains"] == [3, 0] and int(m["blows"][0]["loss"]) == 0 and r["state"] == T.ST_COMPARE and w.report_text().contains(w.compare_line())
				and not w.report_text().contains(W.tx("v_met").get_slice("%s", 0)))
		"prefix":
			_expect("a lost point first: neither hit adds", m["gains"] == [0, 0] and int(m["lost"]) == 1)
		"zero":
			_expect("a blow fully held (0): Seeing Through unused, +6", m["gains"] == [3, 6] and not bool(m["see_used"])
				and w.report_text().contains(W.tx("l_blow_held") % "#2"))
		"counter":
			_expect("a counter does not count; the next own hit +6", m["gains"] == [3, 6] and w.report_text().contains(W.tx("l_counter") % "#3"))
		"miss":
			_expect("an own miss does not count; the next own hit +6", m["gains"] == [3, 6] and w.report_text().contains(W.tx("l_miss") % "#3"))
		"multi":
			_expect("three segments count once", m["gains"] == [3, 6] and w.report_text().contains(W.tx("l_segments") % "3"))
		"tail":
			_expect("one more blow of 1: Seeing Through spent, 1 lost", int(m["blows"][1]["absorbed"]) == 0 and int(m["blows"][1]["loss"]) == 1
				and w.report_text().contains(W.tx("l_blow_spent") % ["#4", "1", "99", "1"]))
		"resend":
			_expect("send again twice: the gain shows once (+3, +6, 9 in all)", m["gains"] == [3, 6] and int(m["total"]) == 9
				and w.report_text().contains(W.tx("l_replay") % "#2") and w.report_text().contains(W.tx("l_replay") % "#3"))
		"undo":
			_expect("step back three times: two shown, replayed from the start, Seeing Through still used once",
				int(r["shown"]) == 2 and m["gains"] == [3] and bool(m["see_used"]) and int(m["lost"]) == 0)
		"focus":
			_expect("keyboard: the pick, the guess, Next, then Send again after Reveal all",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and bool(_st["f4"]))
		"reopen":
			_expect("open again: a fresh start (goal folded, nothing picked)", (w.trial["acts"] as Array).is_empty() and not w.trial["goal"]
				and int(w.trial["pick"]) == 0)
