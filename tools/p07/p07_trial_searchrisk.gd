## P07-T29 appraiser "three prechecks lower the search's encounter chance by 3 points" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_searchrisk.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_searchrisk.gd -- --table    <- the card's rows and the A2 checks
##     godot --headless --path . --script res://tools/p07/p07_trial_searchrisk.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                               <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_searchrisk.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                               <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_searchrisk.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const W := preload("res://ui/game/p07_trial_searchrisk_window.gd")
const STEPS: Array[String] = ["open", "goal", "nothing", "a0_b0_b1", "a0_a0_b1", "a0_b1_k1", "order", "hints", "kite0", "cancel",
	"no_left", "chapter", "resend", "old", "both", "none", "carry", "undo", "focus", "leave", "reopen", "close"]
const SHOTS: Array[String] = ["open", "nothing", "a0_b0_b1", "a0_a0_b1", "a0_b1_k1", "hints", "kite0", "chapter", "resend", "both",
	"none", "carry"]
const SEED := 20261217
const NARROW := Vector2(900, 0)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialSearchriskWindow = null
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
	_opener.text = "P07-T29"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


static func _brief(r: Dictionary) -> String:
	var rk: Dictionary = r["risk"]
	return "%s | %s | %d | %s | %d | %s | %s" % [str(rk["was"]), str(rk["now"]), int(rk["cut"]), str(rk["counted"]), int(r["left"]),
		str(rk["fall"]), "agree" if bool(r["agree"]) else "DISAGREE"]


static func _steps(t: Dictionary, steps: Array) -> Dictionary:
	var why := ""
	for st in steps:
		t = T.choose(t, String(st[0]))["trial"]
		for s in st[1]:
			t = T.toggle_slot(t, int(s))["trial"]
		var r := T.confirm(t)
		why = String(r["why"])
		t = r["trial"]
	return {"trial": t, "why": why}


func _table() -> int:
	var t0 := T.fresh()
	print("起点：%s" % str(T.result(t0)["pieces"]))
	print("曲线：%s" % str(R.curve()))
	print("")
	print("| row | acts | was | now | p4_cut | counted uids | left | fall | cross-check | verdict |")
	print("|---|---|---|---|---|---|---|---|---|---|")
	for id in T.ROUTE_ORDER:
		var r := T.route(id)
		print("| %s | %s | %s | %s %s |" % [id, str(T.ROUTES[id]), _brief(r), r["state"], str(r["gaps"])])
	print("")
	print("A2：每一项是「动作序列 → 结果」")
	var k0 := _steps(T.fresh(), [["kite", [0]]])
	print("- 鸢盾 0 号槽：%s，剩 %d" % [k0["why"], int(T.result(k0["trial"])["left"])])
	var sw: Dictionary = _steps(T.fresh(), [["kite", [1]], ["sw_b", [1]], ["sw_a", [0]]])["trial"]
	for k in T.KS:
		print("- 换顺序 k1 b1 a0，看第 %d 次搜索：%s" % [k + 1, _brief(T.result(T.look(sw, k)["trial"]))])
	var b: Dictionary = _steps(T.fresh(T.SM_BOTH), [["sw_b", [0, 1]]])["trial"]
	print("- 08P2+08P4，B 两槽一次：%s" % _brief(T.result(T.look(b, 0)["trial"])))
	var n: Dictionary = _steps(T.fresh(T.SM_NONE), [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]])["trial"]
	print("- 无 08P4，三件：%s" % _brief(T.result(T.look(n, 0)["trial"])))
	var full: Dictionary = _steps(T.fresh(), [["sw_a", [0]], ["sw_b", [0]], ["sw_b", [1]]])["trial"]
	var ag := _steps(full, [["sw_a", [0]]])
	print("- 次数用完后再看 A 0：why「%s」，%s" % [ag["why"], _brief(T.result(ag["trial"]))])
	var met: Dictionary = T.route_trial("a0_b1_k1")
	var nc: Dictionary = T.next_chapter(met)["trial"]
	print("- 达成后进入下一章：%s；A 0 预览 %s" % [_brief(T.result(T.look(nc, 0)["trial"])), str(T.preview(T.toggle_slot(T.choose(nc, "sw_a")["trial"], 0)["trial"]))])
	var cy: Dictionary = _steps(T.fresh(T.SM_CARRY), [["sw_b", [1]]])["trial"]
	print("- 另一份只看过 B 0，换章后看 B 1：%s" % _brief(T.result(T.look(cy, 0)["trial"])))
	var one: Dictionary = _steps(T.fresh(), [["sw_a", [0]]])["trial"]
	print("- 同一次确认再发：%s，剩 %d" % [T.resend(one)["why"], int(T.result(one)["left"])])
	print("- 上一章的确认在新章再发：%s" % T.resend(T.next_chapter(one)["trial"])["why"])
	var c := T.cancel(T.toggle_slot(T.choose(T.fresh(), "sw_a")["trial"], 0)["trial"])
	print("- 确认前取消：剩 %d，动作 %d" % [int(T.result(c["trial"])["left"]), (c["trial"]["acts"] as Array).size()])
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
			_w = P07TrialSearchriskWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t29_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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
	if int(_w.trial["k"]) != 0:
		_press(_w.k_keys[0])


## Prechecks through the real keys: piece chip, slot chips, confirm
func _checks(steps: Array) -> void:
	for st in steps:
		_press(_w.piece_keys[String(st[0])])
		for s in st[1]:
			_press(_w.slot_keys[int(s)])
		_press(_w.confirm_key)


func _way(steps: Array, sample := T.SM_MAIN, look := true) -> void:
	_fresh(sample)
	_checks(steps)
	if look:
		_press(_w.look_key)


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialSearchriskWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"nothing":
			_way([])
		"a0_b0_b1", "a0_a0_b1", "a0_b1_k1":
			_way(T.ROUTES[step])
		"order":
			_way([["kite", [1]], ["sw_b", [1]], ["sw_a", [0]]])
			_st["k"] = []
			for k in [1, 2]:
				_press(_w.k_keys[k])
				_press(_w.look_key)
				(_st["k"] as Array).append([float(_w.result()["risk"]["was"]), float(_w.result()["risk"]["fall"]), String(_w.result()["state"])])
		"hints":
			_way([["sw_a", [0]], ["sw_b", [0]]])
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"kite0":
			_way([["kite", [0]]], T.SM_MAIN, false)
		"cancel":
			_fresh()
			_press(_w.piece_keys["sw_a"])
			_press(_w.slot_keys[0])
			_st["pv"] = _w.list_text()
			_press(_w.cancel_key)
		"no_left":
			_way([["sw_a", [0]], ["sw_b", [0]], ["sw_b", [1]], ["sw_a", [0]]])
		"chapter":
			_way(T.ROUTES["a0_b1_k1"], T.SM_MAIN, false)
			_press(_w.chapter_key)
			_press(_w.piece_keys["sw_a"])
			_press(_w.slot_keys[0])
			_st["pv"] = _w.list_text()
			_press(_w.look_key)
		"resend":
			_way([["sw_a", [0]]])
			_press(_w.resend_key)
		"old":
			_way([["sw_a", [0]]], T.SM_MAIN, false)
			_press(_w.chapter_key)
			_press(_w.resend_key)
		"both":
			_way([["sw_b", [0, 1]]], T.SM_BOTH)
		"none":
			_way(T.ROUTES["a0_b1_k1"], T.SM_NONE)
		"carry":
			_way([["sw_b", [1]]], T.SM_CARRY)
		"undo":
			_way(T.ROUTES["a0_b1_k1"])
			_press(_w.undo_key)
		"focus":
			_fresh()
			_press(_w.piece_keys["sw_b"])
			_st["f1"] = _w.focused() == _w.piece_keys["sw_b"]
			_press(_w.slot_keys[1])
			_st["f2"] = _w.focused() == _w.slot_keys[1]
			_press(_w.confirm_key)
			_st["f3"] = _w.focused() == _w.look_key
			_press(_w.k_keys[2])
			_st["f4"] = _w.focused() == _w.k_keys[2]
			_press(_w.sample_keys[T.SM_NONE])
			_st["f5"] = _w.focused() == _w.sample_keys[T.SM_NONE]
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialSearchriskWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialSearchriskWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialSearchriskWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	var rk: Dictionary = r["risk"]
	var rep := w.report_text()
	var msg := w.message
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: chapter 1, 3 left, 08P4, original 10 %, not looked, goal folded",
				w.visible and int(r["ch"]) == 1 and int(r["left"]) == 3 and r["held"] == ["08P4"] and rep.contains(W.tx("r_risk_o") % ["1", "10%"])
				and rep.contains(W.tx("r_unlooked")) and not w.trial["goal"] and not w.hint_key.visible and w.piece_keys.size() == 3)
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal")))
		"nothing":
			_expect("nothing prechecked, looked: 10 %, not met (short 3)", float(rk["now"]) == 10.0 and r["gaps"] == [T.G_FALL]
				and rep.contains(W.tx("r_risk_m") % ["1", "10%"]))
		"a0_b0_b1":
			_expect("A 0, B 0, B 1: B counts once, 8 %, 0 left, not met", float(rk["now"]) == 8.0 and int(rk["cut"]) == 2 and int(r["left"]) == 0
				and r["gaps"] == [T.G_FALL] and rep.contains(W.tx("g_fall") % ["2", "1"]))
		"a0_a0_b1":
			_expect("A 0, A 0 again, B 1: 8 %, one left; the look again is free", float(rk["now"]) == 8.0 and int(r["left"]) == 1
				and _again_line(r))
		"a0_b1_k1":
			_expect("A 0, B 1, kite 1: 7 %, down 3 points (30 %), met", float(rk["now"]) == 7.0 and r["state"] == T.ST_MET
				and rep.contains(W.tx("r_fall") % ["3", "30%"]) and rep.contains(W.tx("v_met")))
		"order":
			var ks: Array = _st["k"]
			_expect("order swapped, search 2 and 3: the fall stays 3 points, met", r["state"] == T.ST_MET and ks.size() == 2
				and float(ks[0][1]) == 3.0 and float(ks[1][1]) == 3.0 and String(ks[0][2]) == T.ST_MET and float(ks[0][0]) == float(R.curve()[1]))
		"hints":
			_expect("hint 1: one point short, one check left; hint 2: counted by piece",
				String(_st["h1"]).contains(W.tx("h_short") % ["1", "1"]) and rep.contains(W.tx("h_piece") % "3") and int(w.trial["hint"]) == 2)
		"kite0":
			_expect("kite slot 0: refused, nothing spent", msg == W.reason(R.X_SLOT_EMPTY) and int(r["left"]) == 3 and (w.trial["acts"] as Array).is_empty())
		"cancel":
			_expect("before confirm: the cost only; cancel spends nothing", String(_st["pv"]).contains(W.tx("pv_cost") % "1")
				and int(r["left"]) == 3 and String(w.trial["key"]) == "" and (w.trial["acts"] as Array).is_empty())
		"no_left":
			_expect("no checks left: A 0 again still works, nothing more counted", (w.trial["acts"] as Array).size() == 4 and int(r["left"]) == 0
				and int(rk["cut"]) == 2)
		"chapter":
			_expect("next chapter: 3 left, cut back to 0, 10 %; A 0 is a look again", int(r["ch"]) == 2 and int(r["left"]) == 3 and int(rk["cut"]) == 0
				and float(rk["now"]) == 10.0 and String(_st["pv"]).contains(W.tx("pv_again")))
		"resend":
			_expect("the same confirm again: the first result, nothing spent again", msg == W.reason(T.W_REPLAY) and int(r["left"]) == 2
				and (w.trial["acts"] as Array).size() == 1)
		"old":
			_expect("a confirm from chapter 1 sent in chapter 2: refused", msg == W.reason(T.W_OLD) and int(r["left"]) == 3)
		"both":
			_expect("08P2 + 08P4: B with both slots counts one piece (compared only)", int(rk["cut"]) == 1 and r["state"] == T.ST_COMPARE
				and rep.contains(w.compare_line()))
		"none":
			_expect("no 08P4: three pieces lower nothing (compared only)", int(rk["cut"]) == 0 and float(rk["now"]) == 10.0 and r["state"] == T.ST_COMPARE)
		"carry":
			_expect("B 0 seen in chapter 1 of a copy: B 1 in chapter 2 counts", int(r["ch"]) == 2 and int(rk["cut"]) == 1 and int(r["left"]) == 2)
		"undo":
			_expect("step back: A 0 and B 1 left, 8 %", (w.trial["acts"] as Array).size() == 2 and int(rk["cut"]) == 2)
		"focus":
			_expect("keyboard: piece chip, slot chip, confirm moves to the look key, k chip, sample chip keep the focus",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and bool(_st["f4"]) and bool(_st["f5"]))
		"reopen":
			_expect("open again: a fresh start (goal folded, nothing done)", (w.trial["acts"] as Array).is_empty() and not w.trial["goal"])


func _again_line(r: Dictionary) -> bool:
	for row in r["rows"]:
		if String((row as Dictionary).get("kind", "")) == "check" and bool(row["again"]) and int(row["cost"]) == 0:
			return true
	return false
