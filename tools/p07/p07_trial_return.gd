## P07-T10 scavenger's way back (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_return.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_return.gd -- --table    <- the card's rows and the samples, judged
##     godot --headless --path . --script res://tools/p07/p07_trial_return.gd -- --seeds    <- the local rolls of the return spot per seed
##     godot --headless --path . --script res://tools/p07/p07_trial_return.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                           <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_return.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                           <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_return.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const SR := preload("res://tools/p07/p07_scavenger_return.gd")
const W := preload("res://ui/game/p07_trial_return_window.gd")
const STEPS: Array[String] = ["open", "goal", "plain", "pocket", "late_wait", "wait_sample", "both_hints", "dry", "lucky", "walk",
	"detour_pocket", "third", "full", "empty", "tight", "cancel", "undo", "leave", "reenter", "close"]
const SHOTS: Array[String] = ["open", "pocket", "late_wait", "wait_sample", "both_hints", "dry", "walk", "full", "empty", "tight",
	"reenter"]
const SEED := 20261217
const NARROW := Vector2(900, 0)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialReturnWindow = null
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
	if opts.has("seeds"):
		finish(_seeds())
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
	_opener.text = "P07-T10"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


## acts: ints = step, "walk:<id>" = walk, other strings = the act's name
static func acts_of(list: Array) -> Array:
	var out: Array = []
	for a in list:
		if a is int:
			out.append({"a": "step", "to": int(a)})
		elif String(a).begins_with("walk:"):
			out.append({"a": "walk", "to": int(String(a).substr(5))})
		else:
			out.append({"a": String(a)})
	return out


static func row(sample: String, list: Array) -> Dictionary:
	var t := T.fresh(sample)
	for a in acts_of(list):
		var r := T.act(t, a)
		if not bool(r["ok"]):
			return {"state": "refused %s at %s" % [r["why"], str(a)]}
		t = r["trial"]
	return T.result(t)


func _table() -> int:
	var rows := [
		[T.S_LATE, [4, "pass", 5, 6]], [T.S_LATE, ["arm", 4, 5, 6]], [T.S_LATE, [4, "again", 5, 6]],
		[T.S_WAIT, [4, "again", 5, 6]], [T.S_WAIT, ["arm", 4, "again", 5, 6]], [T.S_WAIT, ["arm", 4, "pass", 5, 6]],
		[T.S_DRY, ["arm", 4, "again", 5, 6]], [T.S_DRY, [4, "pass", 5, 6]],
		[T.S_LUCKY, [4, 5, 6]], [T.S_LUCKY, ["arm", 4, 5, 6]], [T.S_LUCKY, ["walk:5", "on", 6]],
		[T.S_THIRD, [4, 5, 6]], [T.S_FULL, [4, 5, 6]], [T.S_EMPTY, ["arm", 4, 5, 6]], [T.S_TIGHT, [4, "pass", 5, 6]],
		[T.S_LATE, [9, 5, 4, "pass", 5, 6]],
	]
	print("| sample | acts | fee | extra | left | judged | again | found | hits | verdict | gaps |")
	print("|---|---|---:|---:|---:|---:|---:|---|---:|---|---|")
	for r in rows:
		var res := row(String(r[0]), r[1])
		if not res.has("mine"):
			print("| %s | %s | | | | | | | | %s | |" % [r[0], str(r[1]), res["state"]])
			continue
		var m: Dictionary = res["mine"]
		var ids := PackedStringArray((m["found"] as Array).map(func(f): return String(f["id"])))
		print("| %s | %s | %d | %d | %d | %d | %d | %s | %d | %s | %s |" % [r[0], str(r[1]), res["fee"], res["extra"], m["left"], m["judges"],
			m["agains"], ", ".join(ids), m["hits_chapter"], res["state"], ", ".join(PackedStringArray(res["gaps"]))])
	return 0


## The return spot's two local rolls for every sample seed (the trial never shows them)
func _seeds() -> int:
	print("| sample | seed | first roll | second roll |")
	print("|---|---:|---:|---:|")
	for s in T.SAMPLES:
		var sd := int((T.SAMPLE[s] as Dictionary)["seed"])
		print("| %s | %d | %.3f | %.3f |" % [s, sd, R.stream(sd, 1, T.SPOT, "first").randf(), R.stream(sd, 1, T.SPOT, "again").randf()])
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
			_w = P07TrialReturnWindow.open(_host, T.S_LATE, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t10_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


## Press the keys as the player would: ints = places, "arm" / "disarm" / "again" / "pass" / "on" / "stop" / "walk"
func _press(list: Array) -> void:
	for a in list:
		if a is int:
			(_w.place_keys[int(a)] as Button).pressed.emit()
			continue
		match String(a):
			"arm":
				_w.arm_key.pressed.emit()
			"disarm":
				_w.disarm_key.pressed.emit()
			"again":
				_w.again_key.pressed.emit()
			"pass":
				_w.pass_key.pressed.emit()
			"on":
				_w.on_key.pressed.emit()
			"stop":
				_w.stop_key.pressed.emit()
			"walk":
				_w.walk_key.pressed.emit()


func _sample(id: String) -> void:
	(_w.sample_keys[id] as Button).pressed.emit()


func _res() -> Dictionary:
	return _w.result()


func _mine() -> Dictionary:
	return _res().get("mine", {})


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialReturnWindow.open(_host, T.S_LATE, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_w.try_key.pressed.emit()
		"plain":
			_press([4, "pass", 5, 6])
		"pocket":
			_w.retry_key.pressed.emit()
			_press(["arm"])
			_st["armed"] = _w.list_text()
			_press([4])
			_st["after_hit"] = _w.again_key == null
			_press([5, 6])
		"late_wait":
			_w.retry_key.pressed.emit()
			_press([4, "again", 5, 6])
		"wait_sample":
			_sample(T.S_WAIT)
			_press([4, "again", 5, 6])
		"both_hints":
			_w.retry_key.pressed.emit()
			_press(["arm", 4, "again", 5, 6])
			_w.hint_key.pressed.emit()
			_st["h1"] = _w.report_text()
			_w.hint_key.pressed.emit()
		"dry":
			_sample(T.S_DRY)
			_press(["arm", 4, "again"])
			_st["third_try"] = _w.again_key == null
			_press([5, 6])
		"lucky":
			_sample(T.S_LUCKY)
			_press([4, 5, 6])
		"walk":
			_w.retry_key.pressed.emit()
			_press(["walk", 5])
			_st["walk_at"] = int(_w.snapshot()["here"])
			_press(["stop"])
		"detour_pocket":
			_press(["walk"])
			_sample(T.S_LATE)
			_press(["arm", 9, 5, 4])
		"third":
			_sample(T.S_THIRD)
			_press([4, 5, 6])
		"full":
			_sample(T.S_FULL)
			_st["full_arm"] = _w.arm_key.disabled
			_w.arm()
			_st["full_msg"] = _w.message
			_press([4, 5, 6])
		"empty":
			_sample(T.S_EMPTY)
			_press(["arm", 4, 5, 6])
		"tight":
			_sample(T.S_TIGHT)
			_st["tight_arm"] = _w.arm_key.disabled
			_w.arm()
			_st["tight_msg"] = _w.message
			_press([4])
			_st["tight_again"] = _w.again_key.disabled
			_press(["pass", 5, 6])
		"cancel":
			_sample(T.S_LATE)
			_press(["arm", "disarm"])
			_st["dis_off"] = _w.disarm_key.disabled
			_w.disarm()
			_st["dis_msg"] = _w.message
			_press([4, "pass", 5, 6])
		"undo":
			for _k in 3:
				_w.undo_key.pressed.emit()
		"leave":
			_st["old"] = _w
			_w.back_key.pressed.emit()
		"reenter":
			_w = P07TrialReturnWindow.open(_host, T.S_LATE, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialReturnWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialReturnWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var s := w.snapshot()
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: first roll 35–50%, at 8, 5 left, goal folded, nothing judged",
				w.visible and w.trial["sample"] == T.S_LATE and int(s["here"]) == 8 and int(s["left"]) == 5 and not w.trial["goal"]
				and _res()["state"] == T.ST_GOING and not w.hint_key.visible and w.report_text().contains(W.tx("e_none") % str(T.END)))
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal") % str(T.EXTRA_MAX)))
		"plain":
			_expect("as it is: road 3, no extra, judged once, nothing: not found",
				_res()["fee"] == 3 and _res()["extra"] == 0 and _mine()["judges"] == 1 and _res()["gaps"] == [T.G_NOT_FOUND]
				and w.report_text().contains(W.tx("c_base")))
		"pocket":
			_expect("pockets first: the line shows the pay; found; no second try offered; 1 more: met",
				String(_st["armed"]).contains(W.tx("armed") % [str(T.PAY), "50"]) and bool(_st["after_hit"]) and _res()["state"] == T.ST_MET
				and _res()["extra"] == 1 and (_mine()["found"] as Array).size() > 0)
		"late_wait":
			_expect("waiting for the miss here: pays 1, still nothing: not found", _res()["extra"] == 1 and _res()["gaps"] == [T.G_NOT_FOUND]
				and w.report_text().contains(W.tx("w_not_found") % (W.tx("why_miss") % "2")))
		"wait_sample":
			_expect("first over 50%, second under 20%: wait for the miss, pay 1, found: met",
				w.trial["sample"] == T.S_WAIT and _res()["state"] == T.ST_MET and _res()["extra"] == 1)
		"both_hints":
			_expect("both: found but 2 more: over time; two hint levels",
				_res()["gaps"] == [T.G_OVER] and (_mine()["found"] as Array).size() > 0 and int(w.trial["hint"]) == 2 and w.hint_key.disabled
				and String(_st["h1"]).contains(W.tx("h_spare") % ["3", "2"]) and w.report_text().contains(W.tx("h_both") % ["2", "1"]))
		"dry":
			_expect("both miss: no third try; not found and over time at once",
				bool(_st["third_try"]) and _res()["gaps"] == [T.G_NOT_FOUND, T.G_OVER] and _mine()["paid"] == 2
				and w.report_text().contains(W.tx("w_over") % ["2", "1"]))
		"lucky":
			_expect("found as it is: nothing spent, met; both sides found the same batch",
				_res()["state"] == T.ST_MET and _res()["extra"] == 0 and (_res()["base"]["found"] as Array).size() == (_mine()["found"] as Array).size())
		"walk":
			_expect("walk to 5 stops where it landed at 4; stopped, 5 not reached",
				int(_st["walk_at"]) == 4 and int(s["here"]) == 4 and w.stop_key.disabled and w.on_key.disabled and (_res().get("mine", {}) as Dictionary).get("judges", 0) == 1)
		"detour_pocket":
			_expect("pockets over first visits 9 and 5 stay set; 4 then refused (no time)",
				bool(s["pocket"]) and int(s["here"]) == 5 and w.message == W.reason(T.W_NO_TIME))
		"third":
			_expect("two finds before: this is the third", _res()["state"] == T.ST_MET and int(_mine()["hits_chapter"]) == 3)
		"full":
			_expect("three finds: pockets grey and refused; no chance by the real reason",
				bool(_st["full_arm"]) and _st["full_msg"] == W.reason(T.W_FULL) and _res()["gaps"] == [T.G_NO_CHANCE]
				and w.report_text().contains(W.tx("w_no_chance") % (W.tx("why_full") % "3")))
		"empty":
			_expect("empty pool: judged and paid, nothing to find", _res()["gaps"] == [T.G_NOT_FOUND] and _res()["extra"] == 1
				and w.report_text().contains(W.tx("w_not_found") % W.tx("why_empty")))
		"tight":
			_expect("just enough time: pockets and again refused (no time), letting it be is free; extra 0, 0 left",
				bool(_st["tight_arm"]) and _st["tight_msg"] == W.reason(T.W_NO_TIME) and bool(_st["tight_again"]) and _res()["extra"] == 0
				and int(_mine()["left"]) == 0)
		"cancel":
			_expect("cancel pockets: free; a second cancel refused",
				bool(_st["dis_off"]) and _st["dis_msg"] == W.reason(T.W_NOT_ARMED) and _res()["extra"] == 0)
		"undo":
			_expect("undo three times: back at 4, the empty return waiting again, no result",
				int(s["here"]) == 4 and String(s["pending"]) == "again" and _res()["state"] == T.ST_GOING and w.again_key != null)
		"reenter":
			_expect("open again: a fresh start (at 8, goal folded, nothing judged)",
				int(s["here"]) == 8 and not w.trial["goal"] and _res()["state"] == T.ST_GOING and (w.trial["acts"] as Array).is_empty())
