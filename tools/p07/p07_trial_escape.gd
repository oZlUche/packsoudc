## P07-T18 Andreus "take two, keep seven in ten" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_escape.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_escape.gd -- --table    <- every way: items, cells, weight, level, base, probe, rate, verdict; tries apart
##     godot --headless --path . --script res://tools/p07/p07_trial_escape.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                           <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_escape.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                           <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_escape.gd")
const P := preload("res://core/run/faith/p07_escape_odds_practice.gd")
const TRY := preload("res://core/run/faith/p07_escape_odds_try.gd")
const SR := preload("res://tools/p07/p07_escape_odds.gd")
const W := preload("res://ui/game/p07_trial_escape_window.gd")
const STEPS: Array[String] = ["open", "goal", "plain", "probe1", "order", "probe2", "one", "sword", "w58", "picking",
	"ask_cancel", "s69", "resend", "s70", "drop", "reenter", "zero", "miss", "block", "w57", "w77", "focus", "leave",
	"reopen", "close"]
const SHOTS: Array[String] = ["open", "plain", "probe1", "probe2", "sword", "w58", "picking", "s69", "s70", "drop",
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
var _w: P07TrialEscapeWindow = null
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
	_opener.text = "P07-T18"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


const TWO := [["steal", T.SALVE], ["take"], ["steal", T.BANDAGE], ["take"]]


## The table's ways: [name, sample, seed, acts]
static func cases() -> Array:
	var p1 := [["probe", 1]]
	return [
		["两件单格，轻装，不探", T.S_PLAIN, "", TWO],
		["先探 1，两件单格", T.S_PLAIN, "", p1 + TWO],
		["先探 1，两件单格（换次序）", T.S_PLAIN, "", p1 + [["steal", T.BANDAGE], ["take"], ["steal", T.SALVE], ["take"]]],
		["先探 2，两件单格", T.S_PLAIN, "", [["probe", 2]] + TWO],
		["先探 3，两件单格", T.S_PLAIN, "", [["probe", 3]] + TWO],
		["先探 1，只取一件单格", T.S_PLAIN, "", p1 + [["steal", T.SALVE], ["take"]]],
		["先探 1，单格加短剑", T.S_PLAIN, "", p1 + [["steal", T.SALVE], ["take"], ["steal", T.SWORD_A], ["take"]]],
		["先探 1，两件单格，构造重 58", T.S_W58, "", p1 + TWO],
		["构造重 57，两件单格", T.S_W57, "", TWO],
		["构造重 76，两件单格", T.S_W76, "", TWO],
		["构造重 77，两件单格", T.S_W77, "", TWO],
		["先探 1，两件，确认（种子首掷 69）", T.S_PLAIN, "s69", p1 + TWO + [["confirm"], ["resend"], ["read"]]],
		["先探 1，两件，确认（种子首掷 70）", T.S_PLAIN, "s70", p1 + TWO + [["confirm"]]],
		["先探 1，两件后丢一件", T.S_PLAIN, "", p1 + TWO + [["drop", T.SALVE]]],
		["脱身后再次接敌，偷短剑", T.S_PLAIN, "", p1 + TWO + [["confirm"], ["face"], ["steal", T.SWORD_A], ["take"]]],
	]


static func step_of(t: Dictionary, a: Array) -> Dictionary:
	match String(a[0]):
		"probe":
			return T.probe(t, int(a[1]))
		"steal":
			return T.steal(t, String(a[1]))
		"take":
			return T.take(t)
		"drop":
			return T.drop(t, String(a[1]))
		"confirm":
			return T.confirm(t)
		"resend":
			return T.resend(t)
		"read":
			return T.read_back(t)
		"face":
			return T.face(t)
	return {"ok": false, "why": "bad", "trial": t}


func _table() -> int:
	print("| way | act | refused | enc | kept | cells | weight | row (level) | base | probe | extra time | rate | verdict | gaps | try (pct roll → go) |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for c in cases():
		var t := T.fresh(String(c[1]), String(c[2]))
		for a in c[3]:
			var r := step_of(t, a)
			if bool(r["ok"]):
				t = r["trial"]
			var res := T.result(t)
			var rec: Dictionary = res["try"]
			var tr_line := "" if rec.is_empty() else "%d %d → %s" % [int(rec["pct"]), int(rec["roll"]), String(rec["go"])]
			print("| %s | %s | %s | %d | %s | %d | %d | %s (%d) | %d | +%d | %d | %d%s | %s | %s | %s |" % [c[0],
				" ".join(PackedStringArray((a as Array).map(func(x): return ("#" + str(x).get_slice("#", 1)) if str(x).contains("#") else str(x)))), r["why"], int(res["enc"]),
				", ".join(PackedStringArray((res["kept"] as Array).map(func(k): return "#" + String(k).get_slice("#", 1)))),
				int(res["cells"]), int(res["weight"]), res["row"], int(res["level"]), int(res["base"]), int(res["bonus"]),
				int(res["time"]), int(res["pct"]), " (est.)" if bool(res["estimate"]) else "", res["state"],
				", ".join(PackedStringArray(res["gaps"])), tr_line])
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
			_w = P07TrialEscapeWindow.open(_host, T.S_PLAIN, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t18_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


## Steal then tidy each, as the player would
func _two(keys: Array) -> void:
	for k in keys:
		_press(_w.loot_keys[String(k)])
		_press(_w.take_key)


func _fresh(sample := T.S_PLAIN, seed_key := "") -> void:
	if String(_w.trial["sample"]) != sample:
		_press(_w.sample_keys[sample])
	if String(_w.trial["seed"]) != seed_key:
		_press(_w.seed_keys[seed_key])
	if not (_w.trial["acts"] as Array).is_empty():
		_press(_w.retry_key)


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialEscapeWindow.open(_host, T.S_PLAIN, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"plain":
			_two([T.SALVE, T.BANDAGE])
		"probe1":
			_fresh()
			_press(_w.probe_keys["1"])
			_two([T.SALVE, T.BANDAGE])
		"order":
			_fresh()
			_press(_w.probe_keys["1"])
			_two([T.BANDAGE, T.SALVE])
		"probe2":
			_fresh()
			_press(_w.probe_keys["2"])
			_two([T.SALVE, T.BANDAGE])
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"one":
			_fresh()
			_press(_w.probe_keys["1"])
			_two([T.SALVE])
		"sword":
			_fresh()
			_press(_w.probe_keys["1"])
			_two([T.SALVE, T.SWORD_A])
		"w58":
			_fresh(T.S_W58)
			_press(_w.probe_keys["1"])
			_two([T.SALVE, T.BANDAGE])
		"picking":
			_fresh()
			_press(_w.probe_keys["1"])
			_two([T.SALVE])
			_press(_w.loot_keys[T.BANDAGE])
			_st["probe_off"] = (_w.probe_keys["2"] as Button).disabled
			_press(_w.ask_key)
		"ask_cancel":
			_press(_w.cancel_key)
			_press(_w.take_key)
			_press(_w.ask_key)
			_st["quote"] = _w.list_text()
			_press(_w.cancel_key)
		"s69":
			_fresh(T.S_PLAIN, "s69")
			_press(_w.probe_keys["1"])
			_two([T.SALVE, T.BANDAGE])
			_press(_w.ask_key)
			_press(_w.confirm_key)
		"resend":
			_press(_w.resend_key)
			_press(_w.read_key)
		"s70":
			_fresh(T.S_PLAIN, "s70")
			_press(_w.probe_keys["1"])
			_two([T.SALVE, T.BANDAGE])
			_press(_w.ask_key)
			_press(_w.confirm_key)
		"drop":
			_fresh(T.S_PLAIN, "")
			_press(_w.probe_keys["1"])
			_two([T.SALVE, T.BANDAGE])
			_press(_w.drop_keys[T.SALVE])
		"reenter":
			_fresh()
			_press(_w.probe_keys["1"])
			_two([T.SALVE, T.BANDAGE])
			_press(_w.ask_key)
			_press(_w.confirm_key)
			_press(_w.more_keys["face"])
			_two([T.SWORD_A])
		"zero":
			_fresh()
			_two([T.SALVE, T.BANDAGE])
			_press(_w.more_keys["zero"])
			_press(_w.ask_key)
		"miss":
			_fresh()
			_press(_w.more_keys["miss"])
			_press(_w.ask_key)
		"block":
			_fresh()
			_two([T.SALVE, T.BANDAGE])
			_press(_w.more_keys["block"])
			_press(_w.ask_key)
		"w57":
			_fresh(T.S_W57)
			_two([T.SALVE, T.BANDAGE])
		"w77":
			_fresh(T.S_W77)
			_two([T.SALVE, T.BANDAGE])
		"focus":
			_fresh(T.S_PLAIN)
			_press(_w.probe_keys["1"])
			_st["f1"] = _w.focused() == _w.loot_keys[T.SALVE]
			_press(_w.loot_keys[T.SALVE])
			_st["f2"] = _w.focused() == _w.take_key
			_press(_w.take_key)
			_st["f3"] = _w.focused() == _w.ask_key
			_press(_w.ask_key)
			_st["f4"] = _w.focused() == _w.confirm_key
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialEscapeWindow.open(_host, T.S_PLAIN, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialEscapeWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialEscapeWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: E1 faced, 40 of 48, 3 chances, nothing stolen, goal folded",
				w.visible and int(r["enc"]) == 1 and int(r["weight"]) == 40 and int(r["left"]) == 3 and r["state"] == T.ST_NONE
				and not w.trial["goal"] and not w.hint_key.visible)
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal") % ["1", "70"]))
		"plain":
			_expect("two one-cell goods, no probe: 60, 10 short", int(r["pct"]) == 60 and r["gaps"] == [T.G_PCT]
				and w.report_text().contains(W.tx("g_pct") % ["60", "10"]))
		"probe1":
			_expect("probe 1, then two: 70, met", int(r["pct"]) == 70 and r["state"] == T.ST_MET and int(r["left"]) == 1
				and w.report_text().contains(w.verdict_line()))
		"order":
			_expect("the other order: met too", r["state"] == T.ST_MET and r["kept"] == [T.BANDAGE, T.SALVE])
		"probe2":
			_expect("probe 2: 70 but over time; two hints",
				int(r["pct"]) == 70 and r["gaps"] == [T.G_TIME] and int(w.trial["hint"]) == 2
				and String(_st["h1"]).contains(W.tx("h_time") % ["2", "1"]) and w.report_text().contains(W.tx("h_title") % "2"))
		"one":
			_expect("one good: 85, too few", int(r["pct"]) == 85 and r["gaps"] == [T.G_TWO])
		"sword":
			_expect("one good and a short sword: 4 cells, 55, 15 short", int(r["cells"]) == 4 and int(r["pct"]) == 55 and int(r["short"]) == 15)
		"w58":
			_expect("constructed 58: burdened, 60", int(r["weight"]) == 58 and String(r["row"]) == "strain" and int(r["pct"]) == 60)
		"picking":
			_expect("picking: an estimate, no probe now, the quote says pick first",
				r["state"] == T.ST_PICKING and bool(r["estimate"]) and bool(_st["probe_off"])
				and w.list_text().contains(W.tx("ask_no") % W.reason(TRY.X_BUSY)) and w.confirm_key.disabled)
		"ask_cancel":
			_expect("tidy, ask (70), cancel: nothing rolled or spent",
				String(_st["quote"]).contains(W.tx("ask") % "70") and not w.trial["asking"] and (r["try"] as Dictionary).is_empty()
				and int(r["left"]) == 1)
		"s69":
			_expect("seed s69: 70% rolls 69, gets away; listed apart, the plan met",
				int(r["try"]["roll"]) == 69 and bool(r["try"]["ok"]) and String(r["stage"]) == "escaped" and r["state"] == T.ST_MET
				and w.report_text().contains(w.try_line()))
		"resend":
			_expect("send again and read back: the same result, no new roll",
				int(r["try"]["roll"]) == 69 and bool(r["try"]["ok"]) and int(T.copy_of(w.trial).try_state["ver"]) == 1)
		"s70":
			_expect("seed s70: 70% rolls 70, the fight starts; the plan still met",
				int(r["try"]["roll"]) == 70 and not bool(r["try"]["ok"]) and String(r["stage"]) == "fight" and r["state"] == T.ST_MET)
		"drop":
			_expect("drop one: weight 41, cells still 2, one kept: too few", int(r["weight"]) == 41 and int(r["cells"]) == 2
				and r["gaps"] == [T.G_TWO])
		"reenter":
			_expect("face again: encounter 2, its own 3 cells, the old goods weigh (51), the probe kept",
				int(r["enc"]) == 2 and int(r["cells"]) == 3 and int(r["weight"]) == 51 and int(r["probe"]) == 1 and int(r["pct"]) == 70)
		"zero":
			_expect("no chances left: the try is still open", int(r["left"]) == 0 and not w.confirm_key.disabled)
		"miss":
			_expect("a miss: no try (only the fight)", w.confirm_key.disabled and w.list_text().contains(W.reason(TRY.X_FORCED)))
		"block":
			_expect("the fight blocked: no roll", w.confirm_key.disabled and w.list_text().contains(TRY.text(TRY.X_BLOCK, _lang).get_slice("%s", 0)))
		"w57":
			_expect("57: light", int(r["weight"]) == 57 and int(r["level"]) == 0)
		"w77":
			_expect("77: overloaded", int(r["weight"]) == 77 and int(r["level"]) == 2)
		"focus":
			_expect("keyboard: after the probe on the first good, picking on Tidy, then Ask, then Confirm",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and bool(_st["f4"]))
		"reopen":
			_expect("open again: a fresh start (goal folded)", (w.trial["acts"] as Array).is_empty() and not w.trial["goal"]
				and r["state"] == T.ST_NONE)
