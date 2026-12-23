## P07-T36 gardener "cook a soup, keep the opening shield" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_soup.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_soup.gd -- --table    <- the card's rows and the A2 table
##     godot --headless --path . --script res://tools/p07/p07_trial_soup.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                         <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_soup.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                         <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_soup.gd")
const D := preload("res://core/run/faith/p07_trial_soup_drink.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const W := preload("res://ui/game/p07_trial_soup_window.gd")
const STEPS: Array[String] = ["open", "goal", "plain", "one", "keep", "gift", "order", "n2", "regrow", "hints", "cancel", "resend",
	"fought", "old", "quota", "drink", "undo", "focus", "leave", "reopen", "close"]
const SHOTS: Array[String] = ["open", "plain", "one", "keep", "gift", "order", "n2", "regrow", "hints", "resend", "quota", "drink"]
const SEED := 20261217
const NARROW := Vector2(900, 0)
const PEAR := "mountain_pear@natural"
const GIFT := "mountain_pear@gift"
const BERRY := "red_berry_cluster"
const PUMPKIN := "big_pumpkin"

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialSoupWindow = null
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
	_opener.text = "P07-T36"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


static func _brief(r: Dictionary) -> String:
	var f: Dictionary = r["fight"]
	if f.is_empty():
		return "why %s | no fight | kinds now %d" % [String(r.get("why", "")), int(r["kinds"])]
	return "%s | gone %s | kept %s | kinds %d %s | plan %d | open %d | ready %s | drank %s | %s %s short %d | %s" % [
		String(r.get("why", "")), str(f["gone"].map(func(g: Dictionary) -> String: return String(g["id"]))), str(f["kept"]),
		int(f["kinds"]), str(f["ids"]), int(f["plan_shield"]), int(f["open"]), str(f["ready"]), "yes" if not (f["drank"] as Dictionary).is_empty() else "no",
		String(r["state"]), str(r["gaps"]), int(r["short"]), "agree" if bool(r["agree"]) else "DISAGREE"]


func _table() -> int:
	var o := T.original(T.SM_N4)
	print("原样（n4，只持 06S1，不下锅）：%s" % str(o))
	print("")
	print("| plan | soup | result |")
	print("|---|---|---|")
	for plan in T.PLANS:
		for pair in [[], [PEAR, BERRY], [BERRY, PEAR], [PEAR, PUMPKIN], [BERRY, PUMPKIN], [GIFT, BERRY]]:
			print("| %s | %s | %s |" % [plan, str(pair), _brief(T.route(T.SM_N4, plan, pair))])
	print("")
	print("A2（kit bare，固定敌；数值为定点，/ %d）" % StatMath.from_float(1.0))
	print("| case | 06P1 | kinds | shield | max | pre | hit | took | after | hits | soup | soup_dead | mix | end | lows |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r in D.table():
		var d: Dictionary = r
		print("| %s | %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %s | %d | %d | %d |" % [d["case"], str(d["p1"]), d["kinds"], d["shield"],
			d["max"], d["pre"], d["hit"], d["took"], d["after"], d["hits"], d["soup"], str(d["soup_dead"]), d["mix"], d["end"], d["lows"]])
	print("")
	print("留籽名额先用尽：%s" % str(D.quota()))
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
			_w = P07TrialSoupWindow.open(_host, T.SM_N4, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t36_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


func _fresh(sample := T.SM_N4, plan := T.PL_ONE) -> void:
	if String(_w.trial["sample"]) != sample:
		_press(_w.sample_keys[sample])
	if String(_w.trial["plan"]) != plan:
		_press(_w.plan_keys[plan])
	if not _w.retry_key.disabled:
		_press(_w.retry_key)


func _uid(tag: String) -> int:
	return T.uid_of(_w.trial, tag)


## Pick through the real chips, then cook (an empty pair = no soup)
func _way(pair: Array, sample := T.SM_N4, plan := T.PL_ONE) -> void:
	_fresh(sample, plan)
	for s in pair:
		_press(_w.piece_keys[_uid(String(s))])
	if pair.is_empty():
		_press(_w.plain_key)
	else:
		_press(_w.soup_key)


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialSoupWindow.open(_host, T.SM_N4, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"plain":
			_way([])
		"one":
			_way([PEAR, BERRY])
		"keep":
			_way([PEAR, BERRY], T.SM_N4, T.PL_KEEP)
		"gift":
			_way([GIFT, BERRY], T.SM_N4, T.PL_KEEP)
		"order":
			_way([BERRY, PEAR], T.SM_N4, T.PL_KEEP)
		"n2":
			_fresh(T.SM_N2, T.PL_KEEP)
			var beans: Array = []
			for p in _w.result()["pieces"]:
				if String((p as Dictionary)["id"]) == "black_bean" and String(p["src"]) == "natural":
					beans.append(int(p["uid"]))
			_press(_w.piece_keys[int(beans[0])])
			_press(_w.piece_keys[int(beans[1])])
			_st["pv"] = _w.list_text()
			_w.cook()
		"regrow":
			_fresh(T.SM_N4, T.PL_KEEP)
			var pear := _uid(PEAR)
			_press(_w.piece_keys[pear])
			_press(_w.eat_key)
			_st["eaten"] = _w.result()["kept"]
			_w.pick(pear)
			_press(_w.piece_keys[_uid(PUMPKIN)])
			_w.cook()
		"hints":
			_way([PEAR, BERRY])
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"cancel":
			_fresh(T.SM_N4, T.PL_KEEP)
			_press(_w.piece_keys[_uid(PEAR)])
			_press(_w.piece_keys[_uid(BERRY)])
			_st["pv"] = _w.list_text()
			_press(_w.cancel_key)
		"resend":
			_way([PEAR, BERRY], T.SM_N4, T.PL_KEEP)
			_press(_w.resend_key)
		"fought":
			_w.pick(_uid(PUMPKIN))
			_w.pick(_uid(GIFT))
			_w.cook()
		"old":
			_way([PEAR, BERRY], T.SM_N4, T.PL_KEEP)
			_st["cid"] = _w.last_confirm()
			_press(_w.sample_keys[T.SM_N2])
			_w.resend(String(_st["cid"]))
		"quota":
			_fresh(T.SM_N4N2, T.PL_KEEP)
			var q := D.quota()
			for u in q["eats"]:
				_press(_w.piece_keys[int(u)])
				_press(_w.eat_key)
			for u in q["soup"]:
				_press(_w.piece_keys[int(u)])
			_press(_w.soup_key)
		"drink":
			_fresh()
			_press(_w.drink_key)
		"undo":
			_press(_w.drink_key)
			_way([PEAR, BERRY], T.SM_N4, T.PL_KEEP)
			_press(_w.undo_key)
		"focus":
			_fresh()
			var u := _uid(BERRY)
			_press(_w.piece_keys[u])
			_st["f1"] = _w.focused() == _w.piece_keys[u]
			_press(_w.plan_keys[T.PL_KEEP])
			_st["f2"] = _w.focused() == _w.plan_keys[T.PL_KEEP]
			_press(_w.piece_keys[_uid(PEAR)])
			_press(_w.piece_keys[_uid(BERRY)])
			_press(_w.soup_key)
			_st["f3"] = _w.focused() == _w.resend_key
			_press(_w.sample_keys[T.SM_N2])
			_st["f4"] = _w.focused() == _w.sample_keys[T.SM_N2]
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialSoupWindow.open(_host, T.SM_N4, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialSoupWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialSoupWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	var f: Dictionary = r["fight"]
	var rep := w.report_text()
	var msg := w.message
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: n4, 06S1 alone, three kinds, 9 shield, original 9, nothing done, goal folded",
				w.visible and int(r["kinds"]) == 3 and int(r["shield"]) == 9 and rep.contains(W.tx("r_orig") % [W.W.card_name(T.S1), "3", "9"])
				and rep.contains(W.tx("r_unfought")) and not w.trial["goal"] and not w.hint_key.visible and w.piece_keys.size() == 6)
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal")))
		"plain":
			_expect("no soup: opening 9, no soup cooked", int(f["open"]) == 9 and r["gaps"] == [T.G_SOUP] and rep.contains(W.tx("r_unready")))
		"one":
			_expect("06S1 alone, pear and berries: only the pumpkin counts, 3 shield, 6 short", int(f["open"]) == 3 and int(r["short"]) == 6
				and rep.contains(W.tx("g_shield") % ["3", "6"]) and rep.contains(W.tx("r_ready")))
		"keep":
			_expect("with 06P2: two kinds kept, 9 shield, met", int(f["open"]) == 9 and r["state"] == T.ST_MET and (f["kept"] as Array).size() == 2
				and rep.contains(W.tx("v_met") % "9"))
		"gift":
			_expect("the given pear: refused, nothing deducted", msg == W.reason(R.X_NOT_COUNTED) and f.is_empty() and (w.trial["acts"] as Array).is_empty())
		"order":
			_expect("berries first, then the pear: the same 9 and met", int(f["open"]) == 9 and r["state"] == T.ST_MET)
		"n2":
			_expect("two black beans of one kind: preview and confirm refuse, nothing deducted", msg == W.reason(R.X_SAME) and f.is_empty()
				and String(_st["pv"]).contains(W.tx("pv_why") % W.reason(R.X_SAME)))
		"regrow":
			_expect("the eaten pear (now a keep record) into the soup: refused", (_st["eaten"] as Array) == ["mountain_pear"] and msg == W.reason(R.X_GONE)
				and f.is_empty() and (w.trial["acts"] as Array).size() == 1)
		"hints":
			_expect("hint 1: the soup is cooked, 6 short (one kind); hint 2: the order", String(_st["h1"]).contains(W.tx("h_shield") % ["6", "1"])
				and rep.contains(W.tx("h_order") % "3") and int(w.trial["hint"]) == 2)
		"cancel":
			_expect("preview before the confirm, then clear: nothing deducted", String(_st["pv"]).contains(W.tx("pv_two") % ["3", "9", "9"])
				and (w.trial["picks"] as Array).is_empty() and (w.trial["acts"] as Array).is_empty())
		"resend":
			_expect("the same confirm again: the first result, one fight", msg == W.reason(T.W_REPLAY) and (w.trial["acts"] as Array).size() == 1
				and int(f["open"]) == 9)
		"fought":
			_expect("a new confirm after the fight: refused", msg == W.reason(T.W_FOUGHT) and (w.trial["acts"] as Array).size() == 1)
		"old":
			_expect("a confirm of the n4 copy sent after the switch: refused", msg == W.reason(T.W_OLD) and (w.trial["acts"] as Array).is_empty()
				and String(w.trial["sample"]) == T.SM_N2)
		"quota":
			_expect("two kinds eaten first, then the soup: its kinds stop counting (%d shield)" % int(f.get("open", -1)),
				int(f.get("open", 99)) < 12 and (f.get("kept", []) as Array).size() == 2 and bool(f.get("ready", false)))
		"drink":
			_expect("When is it drunk: ten rows and the quota line", rep.contains(W.tx("d_half")) and rep.contains(W.tx("d_lethal"))
				and rep.contains(W.tx("d_untriggered")) and w.drink_lines().size() == 13)
		"undo":
			_expect("step back: the fight undone, the pieces back", f.is_empty() and (w.trial["acts"] as Array).is_empty() and not w.drink_open)
		"focus":
			_expect("keyboard: piece chip, plan chip, cook moves to resend, sample chip keep the focus",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and bool(_st["f4"]))
		"reopen":
			_expect("open again: a fresh start (goal folded, nothing done)", (w.trial["acts"] as Array).is_empty() and not w.trial["goal"])
