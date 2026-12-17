## P07-T13 gardener "eat two, keep three" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_seed.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_seed.gd -- --table    <- every step: piece, source, counted, seeds, kinds, shield
##     godot --headless --path . --script res://tools/p07/p07_trial_seed.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                         <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_seed.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                         <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_seed.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const SR := preload("res://tools/p07/p07_gardener_seed.gd")
const W := preload("res://ui/game/p07_trial_seed_window.gd")
const STEPS: Array[String] = ["open", "goal", "pick_gift", "cancel", "berry_pear", "plain", "back_card", "order2", "gift_second",
	"pumpkin", "same_twice", "n3", "n2", "chapter", "focus_pears", "undo", "leave", "reenter", "close"]
const SHOTS: Array[String] = ["open", "pick_gift", "berry_pear", "plain", "gift_second", "pumpkin", "n3", "n2", "chapter",
	"focus_pears", "reenter"]
const SEED := 20261217
const NARROW := Vector2(900, 0)
const GIFT_PEAR := 3
const PUMPKIN := 4
const BERRY := 5
const PEAR := 6

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialSeedWindow = null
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
	_opener.text = "P07-T13"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


## acts: ints = eat, "n3" / "n2" = search, "end" = end the chapter
static func walk(card: bool, list: Array) -> Array:
	var t := T.fresh(card)
	var rows: Array = []
	for a in list:
		var r: Dictionary
		if a is int:
			r = T.eat(t, int(a))
		elif String(a) == "end":
			r = T.end_chapter(t)
		else:
			r = T.search(t, String(a))
		var p := T.copy_of(r["trial"])
		var res := T.result(r["trial"])
		var pc := p.piece(int(a)) if a is int else {}
		rows.append({"act": a, "why": r["why"], "id": String(pc.get("id", "")), "src": String(pc.get("src", "")),
			"seeds": res["seeds"], "kinds": res["kinds"], "shield": res["shield"], "pool": res["pool"], "state": res["state"], "gaps": res["gaps"]})
		if bool(r["ok"]):
			t = r["trial"]
	return rows


func _table() -> int:
	var cases := [
		["06P2 红果串→亲采山梨", true, [BERRY, PEAR]], ["06P2 亲采山梨→红果串", true, [PEAR, BERRY]], ["无牌 红果串→亲采山梨", false, [BERRY, PEAR]],
		["06P2 红果串→赠送山梨", true, [BERRY, GIFT_PEAR]], ["06P2 大南瓜", true, [PUMPKIN]], ["06P2 同一份两次", true, [BERRY, BERRY]],
		["06P2 两籽后再搜 n3 吃蜜瓜", true, [BERRY, PEAR, "n3", 9]], ["06P2 再搜 n2（三份黑豆）", true, ["n2"]],
		["06P2 两籽后换章", true, [BERRY, PEAR, "end"]],
	]
	print("| case | step | piece | source | refused | seeds | kinds | shield (real fight) | verdict | gaps |")
	print("|---|---|---|---|---|---|---|---|---|---|")
	for c in cases:
		for row in walk(bool(c[1]), c[2]):
			print("| %s | %s | %s | %s | %s | %s | %s | %d (%d) | %s | %s |" % [c[0], str(row["act"]), row["id"], row["src"], row["why"],
				", ".join(PackedStringArray(row["seeds"])), ", ".join(PackedStringArray(row["kinds"])), row["shield"], row["pool"], row["state"],
				", ".join(PackedStringArray(row["gaps"]))])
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
			_w = P07TrialSeedWindow.open(_host, true, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t13_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


## Pick then eat, as the player would
func _eat(uids: Array) -> void:
	for u in uids:
		(_w.piece_keys[int(u)] as Button).pressed.emit()
		_w.eat_key.pressed.emit()


func _uid_of(id: String) -> int:
	for row in _w.snapshot()["rows"]:
		if String(row["id"]) == id and bool(row["held"]):
			return int(row["uid"])
	return -1


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialSeedWindow.open(_host, true, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_w.try_key.pressed.emit()
		"pick_gift":
			(_w.piece_keys[GIFT_PEAR] as Button).pressed.emit()
		"cancel":
			_w.cancel_key.pressed.emit()
		"berry_pear":
			_eat([BERRY, PEAR])
		"plain":
			(_w.card_keys[1] as Button).pressed.emit()
		"back_card":
			(_w.card_keys[0] as Button).pressed.emit()
		"order2":
			_w.retry_key.pressed.emit()
			_eat([PEAR, BERRY])
		"gift_second":
			_w.retry_key.pressed.emit()
			_eat([BERRY, GIFT_PEAR])
			_w.hint_key.pressed.emit()
			_st["h1"] = _w.report_text()
			_w.hint_key.pressed.emit()
		"pumpkin":
			_w.retry_key.pressed.emit()
			(_w.piece_keys[PUMPKIN] as Button).pressed.emit()
			_st["pumpkin_eat_off"] = _w.eat_key.disabled
			_w.confirm()
		"same_twice":
			_w.retry_key.pressed.emit()
			_eat([BERRY])
			(_w.piece_keys[BERRY] as Button).pressed.emit()
			_st["twice_off"] = _w.eat_key.disabled
			_w.confirm()
		"n3":
			_w.retry_key.pressed.emit()
			_eat([BERRY, PEAR])
			(_w.more_keys["n3"] as Button).pressed.emit()
			_eat([_uid_of("honeydew")])
		"n2":
			_w.retry_key.pressed.emit()
			(_w.more_keys["n2"] as Button).pressed.emit()
		"chapter":
			_w.retry_key.pressed.emit()
			_eat([BERRY, PEAR])
			_w.end_key.pressed.emit()
		"focus_pears":
			_w.retry_key.pressed.emit()
			(_w.piece_keys[GIFT_PEAR] as Button).pressed.emit()
			_st["f1"] = _w.focused() == _w.piece_keys[GIFT_PEAR]
			(_w.piece_keys[PEAR] as Button).pressed.emit()
			_st["f2"] = _w.focused() == _w.piece_keys[PEAR] and int(_w.trial["pick"]) == PEAR
			_w.cancel_key.pressed.emit()
			_st["f3"] = _w.focused() == _w.piece_keys[PEAR]
			(_w.piece_keys[PEAR] as Button).pressed.emit()
		"undo":
			_eat([PEAR, BERRY])
			_w.undo_key.pressed.emit()
		"leave":
			_st["old"] = _w
			_w.back_key.pressed.emit()
		"reenter":
			_w = P07TrialSeedWindow.open(_host, true, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialSeedWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialSeedWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: 06P2 held, six pieces, three kinds, shield 9 (real fight 9), goal folded",
				w.visible and bool(w.trial["card"]) and (w.snapshot()["rows"] as Array).size() == 6 and r["shield"] == 9 and r["pool"] == 9
				and not w.trial["goal"] and not w.hint_key.visible)
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal") % "9"))
		"pick_gift":
			_expect("pick the gift pear: a preview only (no seed, 9 stays), nothing eaten",
				int(w.trial["pick"]) == GIFT_PEAR and (w.trial["acts"] as Array).is_empty() and w.list_text().contains(w.preview_line())
				and w.snapshot()["preview"]["seeds_after"] == [] and not w.eat_key.disabled)
		"cancel":
			_expect("cancel: no pick, nothing eaten", int(w.trial["pick"]) == 0 and (w.trial["acts"] as Array).is_empty() and w.eat_key.disabled)
		"berry_pear":
			_expect("berry then the hand-found pear: two seeds, pumpkin carried, shield 9: met; 06P2 9 → 9 → 9",
				r["state"] == T.ST_MET and (r["seeds"] as Array).size() == 2 and r["pool"] == 9 and r["paths"]["card"] == [9, 9, 9]
				and w.report_text().contains(w.verdict_line()))
		"plain":
			_expect("switch to no card: the same acts, 9 → 6 → 3, no seed: not yet",
				not w.trial["card"] and r["pool"] == 3 and r["seeds"] == [] and r["paths"]["plain"] == [9, 6, 3] and r["state"] == T.ST_NOT_YET)
		"back_card":
			_expect("switch back: met again", bool(w.trial["card"]) and r["state"] == T.ST_MET)
		"order2":
			_expect("the other order: met too", r["state"] == T.ST_MET and r["seeds"] == ["mountain_pear", "red_berry_cluster"])
		"gift_second":
			_expect("gift pear second: shield 9 but one seed: not yet; two hints (pears side by side)",
				r["state"] == T.ST_NOT_YET and r["pool"] == 9 and r["seeds"] == ["red_berry_cluster"] and int(w.trial["hint"]) == 2
				and String(_st["h1"]).contains(W.tx("h_seeds") % ["1", "2"]) and not String(_st["h1"]).contains(W.tx("h_title") % "2")
				and w.report_text().contains(W.tx("h_title") % "2"))
		"pumpkin":
			_expect("the pumpkin: preview says cannot eat raw, Eat grey, refused, nothing spent",
				bool(_st["pumpkin_eat_off"]) and w.message == W.reason(R.X_NOT_EDIBLE) and (w.trial["acts"] as Array).is_empty())
		"same_twice":
			_expect("the same berry twice: refused (gone), one act only",
				bool(_st["twice_off"]) and w.message == W.reason(R.X_GONE) and (w.trial["acts"] as Array).size() == 1)
		"n3":
			_expect("two seeds, then n3 and the honeydew: no third seed",
				r["seeds"] == ["red_berry_cluster", "mountain_pear"] and (r["eaten"] as Array).size() == 3 and not bool(r["eaten"][2]["kept"]))
		"n2":
			_expect("n2: three black beans are one kind", (r["kinds"] as Array).count("black_bean") == 1 and r["shield"] == 12)
		"chapter":
			_expect("end the chapter: old kinds and seeds give nothing", int(r["chapter"]) == 2 and r["kinds"] == [] and r["seeds"] == [] and r["pool"] == 0)
		"focus_pears":
			_expect("keyboard: pick the gift pear, then the other pear, cancel: focus stays on the picked pear",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and int(w.trial["pick"]) == PEAR)
		"undo":
			_expect("undo: one eaten, one seed", (w.trial["acts"] as Array).size() == 1 and r["seeds"] == ["mountain_pear"])
		"reenter":
			_expect("open again: a fresh start (card held, nothing eaten, goal folded)",
				bool(w.trial["card"]) and (w.trial["acts"] as Array).is_empty() and not w.trial["goal"] and r["state"] == T.ST_NONE)
