## P07-T26 Andreus "a deeper ambush cut or the first hit" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_initiative.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_initiative.gd -- --table    <- every scene x plain / rush, event by event
##     godot --headless --path . --script res://tools/p07/p07_trial_initiative.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                               <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_initiative.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                               <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_initiative.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const W := preload("res://ui/game/p07_trial_initiative_window.gd")
const SR := preload("res://tools/p07/p07_andreus_combos.gd")
const STEPS: Array[String] = ["open", "goal", "plain", "rush", "stepwise", "hints", "miss", "dodged", "dot", "extra", "early",
	"tie_foe", "tie_me", "resend", "undo", "focus", "leave", "reopen", "close"]
const SHOTS: Array[String] = ["open", "plain", "rush", "hints", "miss", "dodged", "dot", "extra", "early", "tie_foe", "tie_me",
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
var _w: P07TrialInitiativeWindow = null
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
	_opener.text = "P07-T26"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _table() -> int:
	var n0 := T.numbers(T.SC_MAIN, T.PICK_PLAIN)
	var n1 := T.numbers(T.SC_MAIN, T.PICK_RUSH)
	print("原值（Scout.compare two_ways，200 生命，敌 1.2 秒，我 2.4 秒）：普通 削 %d%% 剩 %d 敌 %d 我 %d；抢先 削 %d%% 剩 %d 敌 %d 我 %d" % [
		int(n0["pct"]), int(n0["left"]), int(n0["foe"]), int(n0["me"]), int(n1["pct"]), int(n1["left"]), int(n1["foe"]), int(n1["me"])])
	print("")
	print("| scene | pick | event | t (0.1 s) | side / kind | hit | roll | dodged | foe acted before | wait receipt | wait used after |")
	print("|---|---|---|---|---|---|---|---|---|---|---|")
	var ends: Array = []
	for sc in T.SCENES:
		for p in T.PICKS:
			var s := T.start()
			for ev in T.events(sc, p):
				var before := bool(s["foe_acted"])
				var r := T.send(s, ev)
				s = r["state"]
				var res: Dictionary = r["res"]
				var kind := String(ev.get("kind", ""))
				if String(ev["side"]) == "raid":
					kind = "cut %d%% → %d" % [int(ev["pct"]), int(ev["left"])]
				print("| %s | %s | %s | %d | %s %s | %s | %s | %s | %s | %s | %s |" % [sc, p, ev["id"], int(ev["t"]), ev["side"], kind,
					str(ev.get("hit", "")), str(res.get("roll", "")), str(res.get("dodged", "")), before, str(res.get("wait", "")), s["wait_done"]])
			var sd := T.side(sc, p, [["all"]])
			ends.append("- %s · %s：偷袭后 %d，首动 我 %d / 敌 %d，乘机 %s 合计 %d" % [sc, p, int(sd["left"]), int(sd["me_at"]),
				int(sd["foe_at"]), str(sd["waits"]), int(sd["wait_total"])])
	print("")
	print("各场景结论（全部揭晓后）：")
	for line in ends:
		print(line)
	var rush := T.result(T.reveal_all(T.pick(T.fresh(), "rush")["trial"])["trial"])
	var plain := T.result(T.reveal_all(T.pick(T.fresh(), "plain")["trial"])["trial"])
	print("")
	print("原题判定：抢先 → %s %s；普通 → %s %s；两栏差 %s" % [rush["state"], str(rush["gaps"]), plain["state"], str(plain["gaps"]), str(rush["diff"])])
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
			_w = P07TrialInitiativeWindow.open(_host, T.SC_MAIN, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t26_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


func _scene(scene: String, p := "rush") -> void:
	_fresh(scene)
	_press(_w.pick_keys[p])
	_press(_w.all_key)


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialInitiativeWindow.open(_host, T.SC_MAIN, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"plain":
			_press(_w.pick_keys["plain"])
			_press(_w.guess_keys["me"])
			for _n in 4:
				_press(_w.step_key)
		"rush":
			_press(_w.pick_keys["rush"])
		"stepwise":
			_fresh()
			_press(_w.pick_keys["rush"])
			_press(_w.step_key)
			_press(_w.step_key)
		"hints":
			_fresh()
			_press(_w.pick_keys["plain"])
			_press(_w.all_key)
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"miss":
			_scene(T.SC_MISS)
		"dodged":
			_scene(T.SC_DODGED, "plain")
		"dot":
			_scene(T.SC_DOT, "plain")
		"extra":
			_scene(T.SC_EXTRA, "plain")
		"early":
			_scene(T.SC_EARLY)
		"tie_foe":
			_scene(T.SC_TIE_FOE)
		"tie_me":
			_scene(T.SC_TIE_ME)
		"resend":
			_fresh(T.SC_MAIN)
			_press(_w.pick_keys["rush"])
			_press(_w.step_key)
			_press(_w.step_key)
			_press(_w.resend_key)
			_press(_w.resend_key)
			_press(_w.all_key)
		"undo":
			_press(_w.undo_key)
			_press(_w.undo_key)
		"focus":
			_fresh()
			_press(_w.pick_keys["rush"])
			_st["f1"] = _w.focused() == _w.pick_keys["rush"]
			_press(_w.guess_keys["me"])
			_st["f2"] = _w.focused() == _w.guess_keys["me"]
			_press(_w.step_key)
			_st["f3"] = _w.focused() == _w.step_key
			_press(_w.all_key)
			_st["f4"] = _w.focused() == _w.resend_key
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialInitiativeWindow.open(_host, T.SC_MAIN, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialInitiativeWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialInitiativeWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	var m: Dictionary = r["mine"]
	var rep := w.report_text()
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: the main run, nothing picked, Next off, goal folded",
				w.visible and r["scene"] == T.SC_MAIN and String(r["pick"]) == "" and w.step_key.disabled and not w.trial["goal"]
				and not w.hint_key.visible and w.list_text().contains(W.tx("pick_rush")))
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal")))
		"plain":
			_expect("plain, guessed me first, four steps: 140 left, foe 1.2 s first, +4 then +0; not met, the guess wrong",
				int(m["left"]) == 140 and m["waits"] == [4, 0] and r["state"] == T.ST_NOT_YET and not bool(r["guess_right"])
				and rep.contains(W.tx("l_hit_late") % ["2.4", "4"]) and rep.contains(w.verdict_line()) and rep.contains(w.guess_line()))
		"rush":
			_expect("re-pick rush: 160 left, me 0.9 s first, +8 then +0; met, the guess right; side by side 20 / 1.5 / 4",
				int(m["left"]) == 160 and m["waits"] == [8, 0] and r["state"] == T.ST_MET and bool(r["guess_right"])
				and r["original"]["waits"] == [4, 0] and rep.contains(W.tx("l_hit_early") % ["0.9", "8"])
				and rep.contains(W.tx("r_diff") % ["20", "1.5", "4"]) and rep.contains(w.first_line(m)) and rep.contains(w.wait_line(m)))
		"stepwise":
			_expect("two steps: the ambush and +8 so far, not all shown", int(r["shown"]) == 2 and m["waits"] == [8] and r["gaps"] == [T.G_SHOW]
				and rep.contains(W.tx("l_raid") % ["0.0", "20", "160"]))
		"hints":
			_expect("hint 1: foe 1.2 s, you 2.4 s; hint 2: rush 1.5 s earlier, 2.4 → 0.9",
				String(_st["h1"]).contains(W.tx("h_who") % ["1.2", "2.4"]) and int(w.trial["hint"]) == 2
				and rep.contains(W.tx("h_rush") % ["1.5", "2.4", "0.9", "1.2"]))
		"miss":
			_expect("rush, first hit misses: the foe acts, the 3.0 s hit only +4; compared only",
				m["waits"] == [4] and r["state"] == T.ST_COMPARE and rep.contains(W.tx("l_miss") % "0.9")
				and rep.contains(W.tx("l_hit_late") % ["3.0", "4"]) and rep.contains(w.compare_line()))
		"dodged":
			_expect("the foe's blow dodged: still its act, +4", m["waits"] == [4, 0] and rep.contains(W.tx("l_blow_dodged") % ["1.2", "0"]))
		"dot":
			_expect("only damage over time: the foe has not acted, +8", m["waits"] == [8, 0] and rep.contains(W.tx("l_dot") % "1.2"))
		"extra":
			_expect("extra and counter take no Wait: plain still +4", m["waits"] == [4, 0] and rep.contains(W.tx("l_extra") % "0.5")
				and rep.contains(W.tx("l_counter") % "1.3"))
		"early":
			_expect("start 1.0 s: rush at 0.0 at the earliest, +8; plain at 1.0 also before the foe",
				int(m["me_at"]) == 0 and m["waits"] == [8, 0] and r["original"]["waits"] == [8, 0])
		"tie_foe":
			_expect("12 against 12, the foe's input first: +4", int(m["me_at"]) == 12 and int(m["foe_at"]) == 12 and m["waits"] == [4, 0]
				and rep.contains(W.tx("lead_tie")) and r["state"] == T.ST_COMPARE)
		"tie_me":
			_expect("12 against 12, my input first: +8", int(m["me_at"]) == 12 and m["waits"] == [8, 0] and r["state"] == T.ST_COMPARE)
		"resend":
			_expect("send again twice: +8 counted once (8 in all)", m["waits"] == [8, 0] and int(m["wait_total"]) == 8
				and rep.contains(W.tx("l_replay") % "0.9"))
		"undo":
			_expect("step back twice: two shown, Wait used once by the first hit", int(r["shown"]) == 2 and m["waits"] == [8]
				and bool(m["wait_done"]))
		"focus":
			_expect("keyboard: the pick, the guess, Next, then Send again after Reveal all",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and bool(_st["f4"]))
		"reopen":
			_expect("open again: a fresh start (goal folded, nothing picked)", (w.trial["acts"] as Array).is_empty() and not w.trial["goal"]
				and String(w.trial["pick"]) == "")
