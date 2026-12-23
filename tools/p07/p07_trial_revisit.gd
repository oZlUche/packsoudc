## P07-T28 Andreus "challenge again on the spot, walk only one step to B" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_revisit.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_revisit.gd -- --table    <- the card's three ways and the A2 checks
##     godot --headless --path . --script res://tools/p07/p07_trial_revisit.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                            <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_revisit.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                            <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_revisit.gd")
const R := preload("res://core/run/faith/p07_action_choice.gd")
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")
const W := preload("res://ui/game/p07_trial_revisit_window.gd")
const STEPS: Array[String] = ["open", "goal", "direct", "detour", "again", "hints", "early_walk", "away_again", "a_to_b",
	"countdown", "resend", "stale", "swap", "save", "zero", "drop", "plain", "undo", "focus", "leave", "reopen", "close"]
const SHOTS: Array[String] = ["open", "direct", "detour", "again", "hints", "early_walk", "countdown", "resend", "swap", "zero",
	"drop", "plain"]
const SEED := 20261217
const NARROW := Vector2(900, 0)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialRevisitWindow = null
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
	_opener.text = "P07-T28"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


static func _brief(sd: Dictionary) -> String:
	return "%s | %d | %d | %d | %d | %d | %s | %s" % [sd["pos"], int(sd["steps"]), int(sd["countdown"]), int(sd["left"]), int(sd["enc"]),
		int(sd["inst"]), "kept" if bool(sd["got_kept"]) else "gone", str(sd["carried"])]


func _table() -> int:
	var o := T.origin(T.SM_MAIN)
	print("留点读回（open left 3 countdown 3 → 偷取 → take → tidy_done → slip → round_trip）：%s" % str(o))
	print("")
	print("| way | acts | end | steps | countdown | Wits | encounter | enemy | first item | carried | verdict |")
	print("|---|---|---|---|---|---|---|---|---|---|---|")
	for id in T.ROUTE_ORDER:
		var sd := T.route(id)
		print("| %s | %s | %s | %s %s |" % [id, str(T.ROUTES[id]), _brief(sd), sd["verdict"]["state"], str(sd["verdict"]["gaps"])])
	print("")
	print("A2：每一项是「动作序列 → 被拒原因 / 结果」")
	var checks := [
		["again 后未脱身先走 B", T.SM_MAIN, [["again"]], ["walk", "B"]],
		["走到 B 后再挑战", T.SM_MAIN, [["walk", "B"]], ["again"]],
		["从 A 直去 B", T.SM_MAIN, [["walk", "A"]], ["walk", "B"]],
		["倒计时为零", T.SM_MAIN, [["walk", "A"], ["walk", "E"], ["req", R.A_FREE], ["walk", "A"]], ["walk", "E"]],
		["同一次确认再发", T.SM_MAIN, [["again"], ["req", R.A_STEAL]], ["resend"]],
		["旧页面上的确认", T.SM_MAIN, [["again"]], ["stale", R.A_FREE]],
		["上一次接敌的确认在新遭遇再发", T.SM_MAIN, [["again"], ["req", R.A_FREE], ["walk", "A"], ["walk", "E"]], ["resend"]],
		["马库斯没跑掉后走路", T.SM_PLAIN, [], ["walk", "B"]],
	]
	for c in checks:
		var t := T.fresh(String(c[1]))
		for a in c[2]:
			t = T.act(t, a)["trial"]
		var r := T.act(t, c[3])
		var before: Dictionary = T.result(t)["mine"]
		var after: Dictionary = T.result(r["trial"])["mine"]
		print("- %s：%s → %s，ok %s，状态未变 %s" % [c[0], str(c[2]), r["why"], r["ok"], str(_brief(before) == _brief(after))])
	var again := T.side(T.SM_MAIN, [["again"]])
	print("- 再挑战后：第 %d 次接敌，本次件数 %d、格数 %d，同敌下一手 %d%%，免费脱身行 %s" % [int(again["enc"]), int(again["hits"]), int(again["cells"]),
		int(again["steal_pct"]), str(again["rows"][0])])
	for sm in [T.SM_ZERO, T.SM_DROP]:
		var sd := T.side(sm, T.ROUTES["again"])
		print("- 样本 %s 走「再挑战、免费脱身、走 B」：%s，判定 %s" % [sm, _brief(sd), str(T.judge(sd))])
	var sw := T.side(T.SM_MAIN, [["swap"], ["req", R.A_FREE], ["walk", "B"]])
	print("- 换敌后免费脱身走 B：%s，判定 %s" % [_brief(sw), str(T.judge(sw))])
	print("- 马库斯样本：%s" % str(T.origin(T.SM_PLAIN)))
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
			_w = P07TrialRevisitWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t28_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


func _way(acts: Array, sample := T.SM_MAIN) -> void:
	_fresh(sample)
	for a in acts:
		match String(a[0]):
			"walk":
				_press(_w.map_keys[String(a[1])])
			"req":
				_press(_w.row_keys[String(a[1])])
			_:
				_press(_w.move_keys[String(a[0])])


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialRevisitWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"direct":
			_way([["walk", "B"]])
		"detour":
			_way([["walk", "A"], ["walk", "E"], ["req", R.A_FREE], ["walk", "B"]])
		"again":
			_way([["again"], ["req", R.A_FREE], ["walk", "B"]])
		"hints":
			_way([["walk", "B"]])
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"early_walk":
			_way([["again"], ["walk", "B"]])
		"away_again":
			_way([["walk", "B"], ["again"]])
		"a_to_b":
			_way([["walk", "A"], ["walk", "B"]])
		"countdown":
			_way([["walk", "A"], ["walk", "E"], ["req", R.A_FREE], ["walk", "A"], ["walk", "E"]])
		"resend":
			_way([["again"], ["req", R.A_STEAL], ["resend"]])
		"stale":
			_way([["again"], ["stale"]])
		"swap":
			_way([["swap"], ["req", R.A_FREE], ["walk", "B"]])
		"save":
			_way([["again"], ["req", R.A_FREE], ["save"], ["walk", "B"]])
		"zero":
			_way([["again"], ["req", R.A_FREE], ["walk", "B"]], T.SM_ZERO)
		"drop":
			_way([["again"], ["req", R.A_FREE], ["walk", "B"]], T.SM_DROP)
		"plain":
			_way([["walk", "B"]], T.SM_PLAIN)
		"undo":
			_way([["again"], ["req", R.A_FREE], ["walk", "B"]], T.SM_MAIN)
			_press(_w.undo_key)
		"focus":
			_fresh()
			_press(_w.move_keys["again"])
			_st["f1"] = _w.focused() == _w.move_keys["again"]
			_press(_w.row_keys[R.A_FREE])
			_st["f2"] = _w.focused() == _w.map_keys["B"]
			_press(_w.map_keys["B"])
			_st["f3"] = _w.focused() == _w.map_keys["B"]
			_press(_w.sample_keys[T.SM_ZERO])
			_st["f4"] = _w.focused() == _w.sample_keys[T.SM_ZERO]
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialRevisitWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialRevisitWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialRevisitWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	var m: Dictionary = r["mine"]
	var rep := w.report_text()
	var msg := w.message
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: on E after the slip, 1 left, countdown 3, 0 steps; recovery page with the next hand 70 %; goal folded",
				w.visible and m["pos"] == "E" and int(m["left"]) == 1 and int(m["countdown"]) == 3 and int(m["steps"]) == 0
				and rep.contains(W.tx("r_next") % "70") and not w.trial["goal"] and not w.hint_key.visible and w.map_keys["E"].button_pressed)
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal")))
		"direct":
			_expect("straight to B: 1 step, 2 left, not met again", m["pos"] == "B" and int(m["steps"]) == 1 and int(m["countdown"]) == 2
				and int(m["new_enc"]) == 0 and r["gaps"] == [T.G_MEET] and rep.contains(w.verdict_line()))
		"detour":
			_expect("A, E, free escape, B: met again but 3 steps, 0 left", int(m["steps"]) == 3 and int(m["countdown"]) == 0
				and int(m["new_enc"]) == 1 and r["gaps"] == [T.G_STEPS])
		"again":
			_expect("again on E, free escape, B: 1 step, 2 left, same enemy, item kept, 1 left: met", r["state"] == T.ST_MET
				and int(m["steps"]) == 1 and int(m["countdown"]) == 2 and bool(m["same_enemy"]) and bool(m["got_kept"]) and int(m["left"]) == 1
				and rep.contains(W.tx("l_again") % "2") and rep.contains(W.tx("v_met") % "1"))
		"hints":
			_expect("hint 1: not met again; hint 2: a new encounter is not a new enemy",
				String(_st["h1"]).contains(W.tx("h_meet") % "0") and rep.contains(W.tx("h_again")) and int(w.trial["hint"]) == 2)
		"early_walk":
			_expect("walking before escaping: refused, still on E", m["pos"] == "E" and msg == W.reason(P.X_NO_STAGE) and (w.trial["acts"] as Array).size() == 1)
		"away_again":
			_expect("challenge again away from E: refused", m["pos"] == "B" and msg == W.reason(P.X_NO_STAGE))
		"a_to_b":
			_expect("A straight to B: refused", m["pos"] == "A" and msg == W.reason(P.X_BAD))
		"countdown":
			_expect("countdown 0: no more walking", m["pos"] == "A" and int(m["countdown"]) == 0 and msg == W.reason(P.X_TIME))
		"resend":
			_expect("the same confirm again: the first result, nothing paid again", msg == W.reason(T.W_REPLAY) and int(m["left"]) == 0
				and int(m["hands"]) == 2)
		"stale":
			_expect("a confirm from an older page: not sent", msg == W.reason(P.X_STALE) and not bool(m["stay"]))
		"swap":
			_expect("another enemy on E: not the original", int(m["inst"]) == 2 and r["gaps"] == [T.G_ENEMY] and rep.contains(W.tx("g_enemy")))
		"save":
			_expect("saved and read back mid-way: still met, nothing walked by itself", r["state"] == T.ST_MET and int(m["steps"]) == 1)
		"zero":
			_expect("no Wits left, nothing stolen this time: the free escape still works (compared only)", m["pos"] == "B" and int(m["left"]) == 0
				and r["state"] == T.ST_COMPARE and rep.contains(w.compare_line()))
		"drop":
			_expect("the first item dropped: compared only, the item gone", not bool(m["got_kept"]) and r["state"] == T.ST_COMPARE
				and rep.contains(W.tx("item_gone")))
		"plain":
			_expect("Marcus caught: no walking after the failed escape", m["pos"] == "E" and msg == W.reason(P.X_NO_STAGE)
				and w.list_text().contains(W.tx("known_plain")))
		"undo":
			_expect("step back: on E after the free escape, replayed from the saved state", m["pos"] == "E" and bool(m["stay"]) and int(m["enc"]) == 2)
		"focus":
			_expect("keyboard: Challenge again stays, the page's choice moves on to the map, B stays, the sample chip stays",
				bool(_st["f1"]) and bool(_st["f3"]) and bool(_st["f4"]))
		"reopen":
			_expect("open again: a fresh start (goal folded, nothing done)", (w.trial["acts"] as Array).is_empty() and not w.trial["goal"])
