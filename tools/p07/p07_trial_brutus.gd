## P07-T15 Brutus "get there light, carry enough" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_brutus.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_brutus.gd -- --table    <- every sample and way: each act's weight, time, count, store, shield
##     godot --headless --path . --script res://tools/p07/p07_trial_brutus.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                           <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_brutus.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                           <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_brutus.gd")
const ROAD := preload("res://core/run/faith/p07_trial_brutus_road.gd")
const R := preload("res://core/run/faith/p07_brutus_load.gd")
const SR := preload("res://tools/p07/p07_brutus_load.gd")
const W := preload("res://ui/game/p07_trial_brutus_window.gd")
const STEPS: Array[String] = ["open", "goal", "at_c", "take_c", "orig_fight", "d_way", "nothing", "one_only", "d20",
	"d22", "short", "half", "back", "portal", "free", "dash", "dash_cut", "dash1", "poor", "cancel", "undo_pick",
	"focus", "leave", "reenter", "close"]
const SHOTS: Array[String] = ["open", "take_c", "orig_fight", "d_way", "nothing", "d20", "half", "portal", "dash",
	"dash1", "reenter"]
const SEED := 20261217
const NARROW := Vector2(900, 0)
const WALK := [["step", 1], ["step", 2], ["step", 3]]

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialBrutusWindow = null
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
	_opener.text = "P07-T15"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


## The table's ways: [name, sample, acts]
static func cases() -> Array:
	var d := WALK + [["step", 4], ["pick", "d_crate"], ["fight"]]
	return [
		["原样：在 C 取货", ROAD.S_ROAD, T.ORIGINAL],
		["在 D 取货", ROAD.S_ROAD, d],
		["不取货", ROAD.S_ROAD, WALK + [["step", 4], ["fight"]]],
		["D 货 20，在 D 取货", ROAD.S_D20, d],
		["D 货 22，在 D 取货", ROAD.S_D22, d],
		["B 是商店（未满三点）", ROAD.S_SHORT, d],
		["身上 32（刚好半载）", ROAD.S_HALF, d],
		["折返 A、B", ROAD.S_ROAD, [["step", 1], ["step", 2], ["step", 1], ["step", 2], ["step", 3], ["step", 4], ["pick", "d_crate"], ["fight"]]],
		["A→B 传送", ROAD.S_PORTAL, d],
		["C→D 免费", ROAD.S_FREE, d],
		["长路 2，普通抵扣", ROAD.S_DASH, d],
		["长路 2，疾走", ROAD.S_DASH, WALK + [["arm"], ["step", 4], ["pick", "d_crate"], ["fight"]]],
		["路 1，疾走", ROAD.S_DASH1, WALK + [["arm"], ["step", 4]]],
		["长路 2，2 金疾走", ROAD.S_POOR, WALK + [["arm"], ["step", 4]]],
	]


static func walk(sample: String, list: Array) -> Array:
	var t := T.fresh(sample)
	var rows: Array = []
	for a in list:
		var r: Dictionary
		match String(a[0]):
			"step":
				r = T.step(t, int(a[1]))
			"pick":
				r = T.pick(t, String(a[1]))
			"fight":
				r = T.fight(t)
			"arm":
				r = T.arm(t)
		var res := T.result(r["trial"])
		var row: Dictionary = r["res"] if r["res"] is Dictionary else {}
		rows.append({"act": " ".join(PackedStringArray((a as Array).map(func(x): return str(x)))), "why": r["why"],
			"weight": row.get("weight", ""), "time": row.get("time", ""),
			"count": ("ok" if String(row["count"]) == "" else String(row["count"])) if row.has("count") else "",
			"p2": ("cut" if String(row["p2"]) == "" else String(row["p2"])) if row.has("p2") else "", "stored": res["stored"], "gold": res["gold"], "clock": res["time"],
			"shield": res["shield"] if bool(res["fought"]) else res["preview"], "state": res["state"], "gaps": res["gaps"]})
		if bool(r["ok"]):
			t = r["trial"]
	return rows


func _table() -> int:
	print("| way | act | refused | weight (leaves / after) | step time | count | cash | stored | gold | clock | shield | verdict | gaps |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for c in cases():
		for row in walk(String(c[1]), c[2]):
			print("| %s | %s | %s | %s | %s | %s | %s | %d | %d | %d | %d | %s | %s |" % [c[0], row["act"], row["why"],
				str(row["weight"]), str(row["time"]), row["count"], row["p2"], row["stored"], row["gold"], row["clock"],
				row["shield"], row["state"], ", ".join(PackedStringArray(row["gaps"]))])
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
			_w = P07TrialBrutusWindow.open(_host, ROAD.S_ROAD, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t15_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


## Press the road keys in order (as the player would)
func _walk(ids: Array) -> void:
	for id in ids:
		(_w.node_keys[int(id)] as Button).pressed.emit()


func _sample(key: String) -> void:
	(_w.sample_keys[key] as Button).pressed.emit()
	if (_w.trial["acts"] as Array).size() > 0:
		_w.retry_key.pressed.emit()


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialBrutusWindow.open(_host, ROAD.S_ROAD, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_w.try_key.pressed.emit()
		"at_c":
			_walk([1, 2, 3])
		"take_c":
			(_w.pick_keys["c_crate"] as Button).pressed.emit()
		"orig_fight":
			_walk([4])
			_w.fight_key.pressed.emit()
		"d_way":
			_w.retry_key.pressed.emit()
			_walk([1, 2, 3, 4])
			_st["d_preview"] = _w.result()["state"]
			(_w.pick_keys["d_crate"] as Button).pressed.emit()
			_w.fight_key.pressed.emit()
		"nothing":
			_w.retry_key.pressed.emit()
			_walk([1, 2, 3, 4])
			_w.fight_key.pressed.emit()
			_w.hint_key.pressed.emit()
			_st["h1"] = _w.report_text()
			_w.hint_key.pressed.emit()
		"one_only":
			_w.retry_key.pressed.emit()
			_walk([1, 2, 3])
			(_w.pick_keys["c_crate"] as Button).pressed.emit()
			_walk([4])
			_w.take("d_crate")
		"d20":
			_sample(ROAD.S_D20)
			_walk([1, 2, 3, 4])
			(_w.pick_keys["d_crate"] as Button).pressed.emit()
			_w.fight_key.pressed.emit()
		"d22":
			_sample(ROAD.S_D22)
			_walk([1, 2, 3, 4])
			(_w.pick_keys["d_crate"] as Button).pressed.emit()
			_w.fight_key.pressed.emit()
		"short":
			_sample(ROAD.S_SHORT)
			_walk([1, 2, 3, 4])
		"half":
			_sample(ROAD.S_HALF)
			_walk([1, 2, 3, 4])
		"back":
			_sample(ROAD.S_ROAD)
			_walk([1, 2, 1, 2, 3])
		"portal":
			_sample(ROAD.S_PORTAL)
			_walk([1, 2, 3, 4])
		"free":
			_sample(ROAD.S_FREE)
			_walk([1, 2, 3, 4])
		"dash":
			_sample(ROAD.S_DASH)
			_walk([1, 2, 3])
			_w.dash_key.pressed.emit()
			_st["armed_text"] = _w.list_text()
			_walk([4])
		"dash_cut":
			_w.undo_key.pressed.emit()
			_walk([4])
		"dash1":
			_sample(ROAD.S_DASH1)
			_walk([1, 2, 3])
			_w.dash_key.pressed.emit()
			_walk([4])
		"poor":
			_sample(ROAD.S_POOR)
			_walk([1, 2, 3])
			_w.dash_key.pressed.emit()
			_walk([4])
		"cancel":
			_sample(ROAD.S_DASH)
			_walk([1, 2, 3])
			_w.dash_key.pressed.emit()
			_w.dash_key.pressed.emit()
			_walk([4])
		"undo_pick":
			_sample(ROAD.S_ROAD)
			_walk([1, 2, 3])
			(_w.pick_keys["c_crate"] as Button).pressed.emit()
			_w.undo_key.pressed.emit()
		"focus":
			_w.retry_key.pressed.emit()
			_walk([1])
			_st["f1"] = _w.focused() == _w.node_keys[1]
			_walk([2, 3])
			(_w.pick_keys["c_crate"] as Button).pressed.emit()
			_st["f2"] = _w.focused() == _w.node_keys[3]
			_walk([4])
			_w.fight_key.pressed.emit()
			_st["f3"] = _w.focused() == _w.fight_key
		"leave":
			_st["old"] = _w
			_w.back_key.pressed.emit()
		"reenter":
			_w = P07TrialBrutusWindow.open(_host, ROAD.S_ROAD, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _steps(r: Dictionary) -> Array:
	return (r["rows"] as Array).filter(func(x): return x["act"] == "step")


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialBrutusWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialBrutusWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: at the start, 31 of 64, 03P1 + 03P2, goal folded, original 4 time / 16 shield",
				w.visible and int(w.snapshot()["here"]) == 0 and int(r["weight"]) == 31 and int(r["cap"]) == 64
				and not w.trial["goal"] and not w.hint_key.visible and r["original"]["time"] == 4 and r["original"]["shield"] == 16
				and w.fight_key.disabled)
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal") % ["3", "16"]))
		"at_c":
			_expect("A, B, C walked: three counted, one stored, 3 time; quote of D shows the cut",
				int(r["stored"]) == 1 and int(r["time"]) == 3 and w.list_text().contains(W.tx("quote") % ["D", "0", "", "（%s）" % W.p2_text(R.P_OK) if _lang == "zh" else " (%s)" % W.p2_text(R.P_OK)]))
		"take_c":
			_expect("take at C: 52, not light, the quote of D keeps the store (1 time)",
				int(r["weight"]) == 52 and not bool(w.snapshot()["light"]) and r["state"] == T.ST_PREVIEW
				and w.snapshot()["next"].filter(func(q): return int(q["to"]) == 4)[0]["time"] == 1)
		"orig_fight":
			_expect("the original: leaves C at 52, 4 time, 16 shield, store still there: over time",
				r["state"] == T.ST_NOT_YET and int(r["time"]) == 4 and int(r["shield"]) == 16 and int(r["stored"]) == 1
				and r["gaps"] == [T.G_TIME] and w.report_text().contains(w.verdict_line()))
		"d_way":
			_expect("take at D: a preview before the fight, then 3 time, 16 shield: met",
				_st["d_preview"] == T.ST_PREVIEW and r["state"] == T.ST_MET and int(r["time"]) == 3 and int(r["shield"]) == 16
				and _steps(r)[3]["weight"] == 31 and _steps(r)[3]["p2"] == R.P_OK)
		"nothing":
			_expect("take nothing: 3 time, no shield; two hints",
				r["state"] == T.ST_NOT_YET and int(r["time"]) == 3 and int(r["shield"]) == 0 and int(w.trial["hint"]) == 2
				and String(_st["h1"]).contains(W.tx("h_shield") % ["0", "16"]) and not String(_st["h1"]).contains(W.tx("h_rule"))
				and w.report_text().contains(W.tx("h_rule")))
		"one_only":
			_expect("a second good refused (at most one), nothing changes",
				w.message == W.reason(T.W_ONE_ONLY) and int(r["weight"]) == 52 and (w.trial["acts"] as Array).size() == 5)
		"d20":
			_expect("D goods 20: 51 of 64, 8 shield: not met", int(r["fight_weight"]) == 51 and int(r["shield"]) == 8 and r["state"] == T.ST_NOT_YET)
		"d22":
			_expect("D goods 22: 53, 16 shield: met", int(r["fight_weight"]) == 53 and int(r["shield"]) == 16 and r["state"] == T.ST_MET)
		"short":
			_expect("B a shop: two counted, nothing stored, 4 time", int(r["stored"]) == 0 and int(r["counted"]) == 2 and int(r["time"]) == 4
				and _steps(r)[1]["count"] == R.C_SPECIAL)
		"half":
			_expect("32 on the body: half load, nothing counts, 4 time", int(r["stored"]) == 0 and int(r["counted"]) == 0
				and _steps(r)[0]["count"] == R.C_NOT_LIGHT and int(r["time"]) == 4)
		"back":
			_expect("A, B, back to A and B, then C: the returns do not count",
				_steps(r).map(func(x): return x["count"]) == [R.C_OK, R.C_OK, R.C_SEEN, R.C_SEEN, R.C_OK] and int(r["stored"]) == 1)
		"portal":
			_expect("portal to B: not walked, no store, 4 time", _steps(r)[1]["count"] == R.C_NOT_WALK and int(r["stored"]) == 0 and int(r["time"]) == 4)
		"free":
			_expect("C→D free: the store stays, 3 time", _steps(r)[3]["p2"] == R.P_ZERO and int(r["stored"]) == 1 and int(r["time"]) == 3)
		"dash":
			_expect("dash on the long road: 3 gold, 2 → 1, the store stays",
				String(_st["armed_text"]).contains(W.tx("armed") % "3") and int(r["gold"]) == 0 and int(r["stored"]) == 1
				and _steps(r)[3]["time"] == 1 and _steps(r)[3]["p2"] == R.P_S2)
		"dash_cut":
			_expect("undo, the normal cut: 2 → 1, the store spent, gold kept",
				int(r["gold"]) == 3 and int(r["stored"]) == 0 and _steps(r)[3]["time"] == 1 and _steps(r)[3]["p2"] == R.P_OK)
		"dash1":
			_expect("dash on a road of 1: refused (no gain), nothing taken, still at C",
				w.message == W.reason(R.W_NO_GAIN) and int(r["gold"]) == 3 and int(w.snapshot()["here"]) == 3)
		"poor":
			_expect("dash with 2 gold: refused, nothing taken", w.message == W.reason(R.W_NO_GOLD) and int(r["gold"]) == 2 and int(w.snapshot()["here"]) == 3)
		"cancel":
			_expect("arm then cancel: the step is a normal cut, no gold taken",
				int(r["gold"]) == 3 and int(r["stored"]) == 0 and not bool(_steps(r)[3]["dash"]))
		"undo_pick":
			_expect("undo the pickup: the good back on C's ground, 31, the store kept",
				int(r["weight"]) == 31 and int(r["stored"]) == 1 and w.pick_keys.has("c_crate"))
		"focus":
			_expect("keyboard: focus follows the walked node, stays on C after the pickup, on the fight key after it",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]))
		"reenter":
			_expect("open again: a fresh start (the start, goal folded)",
				int(w.snapshot()["here"]) == 0 and (w.trial["acts"] as Array).is_empty() and not w.trial["goal"] and r["state"] == T.ST_NONE)
