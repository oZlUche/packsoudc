## P07-T08 scouting challenge (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_scout.gd                         <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_scout.gd -- --table   <- the card's rows and the samples, judged
##     godot --headless --path . --script res://tools/p07/p07_trial_scout.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                         <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_scout.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                         <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_scout.gd")
const SC := preload("res://core/run/faith/p07_andreus_combos_scout.gd")
const AC := preload("res://tools/p07/p07_andreus_combos.gd")
const STEPS: Array[String] = ["open", "goal", "direct", "quote", "same_second", "undo_pay", "peek3", "detour2", "detour3_hints",
	"peek_then_detour", "illegal", "revisit", "no_way", "bad_entry", "leave", "reenter", "close"]
const SHOTS: Array[String] = ["open", "direct", "quote", "same_second", "peek3", "detour2", "detour3_hints", "peek_then_detour",
	"no_way", "bad_entry", "reenter"]
const SEED := 20261217
const NARROW := Vector2(900, 0)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialScoutWindow = null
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
	_opener.text = "P07-T08"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


## Walk / peek through [param steps] from a fresh start of [param sample], then settle; one line per row
func _row(sample: String, steps: Array) -> Dictionary:
	var t := T.fresh(sample)
	for s in steps:
		var r: Dictionary
		if s is int:
			r = T.quote(t, int(s))
			if bool(r["ok"]):
				r = T.confirm(r["trial"])
		else:
			r = T.walk(t, String(s))
		if not bool(r["ok"]):
			return {"state": "refused " + String(r["why"]) + " at " + str(s)}
		t = r["trial"]
	var done := T.settle(t)
	return done["res"] if bool(done["ok"]) else {"state": "refused " + String(done["why"])}


func _table() -> int:
	var rows := [
		["two_ways", ["A", "E"]], ["two_ways", ["A", 2, "E"]], ["two_ways", ["A", 3, "E"]], ["two_ways", ["A", "C", "B", 2, "E"]],
		["two_ways", ["A", "C", "B", 3, "E"]], ["two_ways", ["A", 3, "C", "B", "E"]], ["dead_end", ["A", 3, "E"]],
		["second_past", ["A", 3, "E"]], ["bad_entry", ["X", 3, "E"]], ["no_way", ["A", "E"]],
	]
	print("| map | route | steps | Peek | extra | Marks | insight | left | foe | me | verdict | gaps |")
	print("|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|")
	for row in rows:
		var r := _row(String(row[0]), row[1])
		var m: Dictionary = r.get("mine", {})
		if m.is_empty():
			print("| %s | %s | | | | | | | | | %s | |" % [row[0], str(row[1]), r["state"]])
			continue
		var gaps := PackedStringArray((r["gaps"] as Array).map(func(g): return "%s %d/%d" % [g["key"], g["have"], g["need"]]))
		print("| %s | %s | %d | %d | %d | %d | %d | %d | %s | %s | %s | %s |" % [row[0], str(row[1]), m["steps"], m["paid"], m["extra"],
			m["marks"], m["insight"], m["left"], P07TrialScoutWindow.secs(int(m["foe"])), P07TrialScoutWindow.secs(int(m["me"])), r["state"], ", ".join(gaps)])
	return 0


func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if not _opened:
		_opened = true
		_files0 = AC.user_files()
		_uid0 = ItemInstance._next_uid
		if _replay:
			_mute(true)
		seed(SEED)
		_rand0 = randi()
		seed(SEED)
		if not _replay:
			_opener.grab_focus()
			_w = P07TrialScoutWindow.open(_host, "two_ways", NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t08_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_snap = false
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), AC.user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


## Press the place keys / Peek keys as the player would (strings = places, ints = Peek then Pay)
func _press(steps: Array) -> void:
	for s in steps:
		if s is int:
			(_w.peek_keys[int(s)] as Button).pressed.emit()
			_w.pay_key.pressed.emit()
		else:
			(_w.place_keys[String(s)] as Button).pressed.emit()


func _res() -> Dictionary:
	return _w.trial["settled"]


func _mine() -> Dictionary:
	return _res().get("mine", {})


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialScoutWindow.open(_host, "two_ways", NARROW if _narrow else Vector2.ZERO)
		"goal":
			_w.try_key.pressed.emit()
		"direct":
			_press(["A", "E"])
			_w.settle_key.pressed.emit()
		"quote":
			_w.retry_key.pressed.emit()
			_press(["A"])
			(_w.peek_keys[2] as Button).pressed.emit()
		"same_second":
			_w.pay_key.pressed.emit()
			_press(["E"])
			_w.settle_key.pressed.emit()
		"undo_pay":
			_w.undo_key.pressed.emit()
			_w.undo_key.pressed.emit()
		"peek3":
			_press([3, "E"])
			_w.settle_key.pressed.emit()
		"detour2":
			_w.retry_key.pressed.emit()
			_press(["A", "C", "B", 2, "E"])
			_w.settle_key.pressed.emit()
		"detour3_hints":
			_w.undo_key.pressed.emit()
			_w.undo_key.pressed.emit()
			_press([3, "E"])
			_w.settle_key.pressed.emit()
			_w.hint_key.pressed.emit()
			_st["h1"] = _w.report_text()
			_w.hint_key.pressed.emit()
		"peek_then_detour":
			_w.retry_key.pressed.emit()
			_press(["A", 3, "C", "B"])
			(_w.peek_keys[2] as Button).pressed.emit()
		"illegal":
			_w.retry_key.pressed.emit()
			_press(["E"])
			_st["illegal"] = _w.message
			_press(["A", "B"])
		"revisit":
			_w.retry_key.pressed.emit()
			_press(["A", "C", "A", "C", "B"])
		"no_way":
			(_w.sample_keys["no_way"] as Button).pressed.emit()
			_press(["A", "E"])
		"bad_entry":
			(_w.sample_keys["bad_entry"] as Button).pressed.emit()
			_press(["X", 3, "E"])
			_w.settle_key.pressed.emit()
		"leave":
			(_w.sample_keys["two_ways"] as Button).pressed.emit()
			_press(["A", 3])
			_st["old"] = _w
			_w.back_key.pressed.emit()
		"reenter":
			_w = P07TrialScoutWindow.open(_host, "two_ways", NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialScoutWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: two ways, at S, goal folded, nothing judged, Ambush grey",
				w.visible and w.trial["sample"] == "two_ways" and w.rec()["at"] == "S" and not w.trial["goal"] and T.verdict(w.trial) == T.NONE
				and w.settle_key.disabled and not w.hint_key.visible)
		"goal":
			_expect("Try it: the goal line shows, nothing else changes", w.trial["goal"] and w.list_text().contains(P07TrialScoutWindow.tx("goal") % [str(T.BUDGET), str(T.LEFT_MAX)]))
		"direct":
			var m := _mine()
			_expect("S → A → E, ambush: extra 0, 130 left, foe 1.6 s before you: not yet (earlier)",
				m.get("extra") == 0 and m.get("left") == 130 and m.get("foe") == 16 and _res()["state"] == T.NOT_YET
				and w.report_text().contains(P07TrialScoutWindow.tx("c_base")))
		"quote":
			_expect("Peek 2 at A: the cost shows (insight 3, foe 2.4 s, 1 over), nothing paid yet",
				int(w.trial["quote"]) == 2 and int(w.rec()["paid"]) == 0 and not w.pay_key.disabled and w.list_text().contains(w.quote_line()) and w.quote_line() != "")
		"same_second":
			var m := _mine()
			_expect("pay 2, straight in: extra 2, foe 2.4 s = you 2.4 s → same second, not first",
				m.get("extra") == 2 and m.get("foe") == 24 and bool(m.get("same")) and (_res()["gaps"] as Array)[0]["key"] == T.G_SAME
				and w.report_text().contains(P07TrialScoutWindow.tx("same_note")))
		"undo_pay":
			_expect("undo twice: back at A, the Peek payment taken back, Peek open again, no result",
				w.rec()["at"] == "A" and int(w.rec()["paid"]) == 0 and int(w.rec()["probe"]) == 0 and T.verdict(w.trial) == T.NONE)
		"peek3":
			var m := _mine()
			_expect("A, Peek 3, straight in: extra 3, 130 left, foe 2.8 s after you: met",
				m.get("extra") == 3 and m.get("left") == 130 and m.get("foe") == 28 and _res()["state"] == T.MET and w.hint_key.disabled)
		"detour2":
			var m := _mine()
			_expect("retry, A → C → B, Peek 2, E: extra 4, 120 left, foe 2.8 s: met (a second solution)",
				m.get("extra") == 4 and m.get("left") == 120 and m.get("foe") == 28 and m.get("marks") == 2 and _res()["state"] == T.MET)
		"detour3_hints":
			var m := _mine()
			_expect("same detour, Peek 3: extra 5 > 4: over the budget, two hint levels, no place or payment picked",
				m.get("extra") == 5 and _res()["state"] == T.NOT_YET and int(w.trial["hint"]) == 2 and w.hint_key.disabled
				and String(_st["h1"]).contains(P07TrialScoutWindow.tx("h_gap_budget") % ["5", "4"]) and w.report_text().contains(P07TrialScoutWindow.tx("h_together") % "5"))
		"peek_then_detour":
			_expect("Peek 3 at A, then round to B: a second Peek is refused, the quote stays empty",
				w.message == SC.text(SC.X_PROBED, P07TrialScoutWindow.lang()) and int(w.trial["quote"]) == 0 and int(w.rec()["paid"]) == 3)
		"illegal":
			_expect("S → E and A → B are not links: refused with the reason, nothing moves",
				String(_st["illegal"]) == SC.text(SC.X_NOT_NEXT, P07TrialScoutWindow.lang()) and w.rec()["at"] == "A" and int(w.rec()["steps"]) == 1)
		"revisit":
			_expect("A → C → A → C → B: steps 5, Marks only A and B (passing again gives none)",
				int(w.rec()["steps"]) == 5 and w.rec()["marks"] == ["A", "B"])
		"no_way":
			_expect("no way in: E can't be reached, no comparable route, no result",
				T.verdict(w.trial) == T.NO_ROUTE and w.rec()["at"] == "A" and w.report_text().contains(P07TrialScoutWindow.tx("e_no_way")) and w.settle_key.disabled)
		"bad_entry":
			var m := _mine()
			_expect("only way in is a search spot: no Mark, 140 left, same second: not met (Health and same second)",
				m.get("marks") == 0 and m.get("left") == 140 and _res()["state"] == T.NOT_YET and (_res()["gaps"] as Array).size() == 2)
		"leave":
			var old: Variant = _st["old"]
			_expect("Back before reaching the foe: the window goes, focus back on the opener, nothing judged",
				(not is_instance_valid(old) or (old as P07TrialScoutWindow).is_closed()) and _opener.has_focus())
		"reenter":
			_expect("open again: a fresh start (two ways, at S, goal folded, nothing paid)",
				w.rec()["at"] == "S" and not w.trial["goal"] and int(w.rec()["paid"]) == 0 and T.verdict(w.trial) == T.NONE)
