## P07-T34 astrologer "two waymarks to node 6" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_waymark.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_waymark.gd -- --table    <- the ways and the A2 checks
##     godot --headless --path . --script res://tools/p07/p07_trial_waymark.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                           <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_waymark.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                           <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_waymark.gd")
const W := preload("res://ui/game/p07_trial_waymark_window.gd")
const STEPS: Array[String] = ["open", "goal", "preview", "far_need", "six", "six_nine", "nine_six", "six_only", "one_only",
	"six_back", "hints", "no_road", "regret_shown", "regret_keep", "regret_route", "resend", "save", "chapter", "stale", "undo",
	"focus", "leave", "reopen", "close"]
const SHOTS: Array[String] = ["open", "preview", "far_need", "six_nine", "six_only", "six_back", "hints", "no_road",
	"regret_shown", "regret_keep", "regret_route", "chapter"]
const SEED := 20261217
const NARROW := Vector2(900, 0)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialWaymarkWindow = null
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
	_opener.text = "P07-T34"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


static func _brief(r: Dictionary) -> String:
	var w: Dictionary = r["walk"]
	return "at %d | steps %d | used %s | time %d | clock %d | left %d | marks %d" % [int(r["here"]), int(w["steps"]), str(w["used"]),
		int(w["time"]), int(r["clock"]), int(r["left"]), (r["markers"] as Array).size()]


static func _orig(r: Dictionary) -> String:
	var o: Dictionary = r["original"]
	return "at %d, time %d, clock %d" % [int(o["here"]), int((o["walk"] as Dictionary)["time"]), int(o["clock"])]


static func _ch(t: Dictionary, id: int, far := false) -> Dictionary:
	return T.set_far(T.choose(t, id)["trial"], far)["trial"]


func _table() -> int:
	print("起点目标：%s" % str(T.result(T.fresh())["targets"]))
	print("起点出路：%s" % str(T.result(T.fresh())["neighbors"]))
	print("")
	print("| way | acts | mine | original (no 04P2) | verdict |")
	print("|---|---|---|---|---|")
	for id in T.ROUTE_ORDER:
		var r := T.route(id)
		print("| %s | %s | %s | %s | %s %s |" % [id, str(T.ROUTES[id]), _brief(r), _orig(r), r["state"], str(r["gaps"])])
	print("")
	print("A2：每一项是「动作 → 结果」")
	var f := T.fresh()
	print("- 9 号不开远引预览：%s；开远引：%s 条边" % [T.preview(_ch(f, 9))["why"], str(T.preview(_ch(f, 9, true))["dist"])])
	print("- 1 号（1 条边）改星：%s" % _brief(T.result(T.confirm(_ch(f, 1))["trial"])))
	print("- 8 号（动过）确认：%s" % T.confirm(_ch(f, 8))["why"])
	print("- 起点直接走 6 号：%s；走到原地：%s" % [T.step(f, 6)["why"], T.step(f, 0)["why"]])
	var six: Dictionary = T.confirm(_ch(f, 6))["trial"]
	print("- 改 6 后同一次确认再发：%s，动作数 %d" % [T.resend(six)["why"], (six["acts"] as Array).size()])
	print("- 改 6 后读回：%s" % _brief(T.result(T.save(six)["trial"])))
	print("- 改 6 后换章：%s" % _brief(T.result(T.next_chapter(six)["trial"])))
	var three := T.route_trial("six_nine")
	print("- 改满两次后再改 5 号：%s" % T.confirm(_ch(three, 5))["why"])
	var rg: Dictionary = T.confirm(_ch(T.fresh(T.SM_REGRET), 6))["trial"]
	print("- 悔棋样本揭晓：%s；保留原类型：%s" % [str(T.result(rg)["pending"].get("types", [])), _brief(T.result(T.keep(rg)["trial"]))])
	print("- 悔棋样本两张都采用后同路：%s，%s" % [_brief(T.route("six_nine", T.SM_REGRET)), T.route("six_nine", T.SM_REGRET)["state"]])
	var y: Dictionary = T.retry(six)["trial"]
	print("- 重开后旧副本回调：%s" % T.callback(y, int(six["gen"]), func(t): return T.step(t, 3))["why"])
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
			_w = P07TrialWaymarkWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t34_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


func _pick(id: int, far: bool) -> void:
	_press(_w.target_keys[id])
	if bool(_w.trial["far"]) != far:
		_press(_w.far_key)


## Through the real keys: ["confirm", id, far] (then take it, with 04S3) / ["step", to]
func _way(steps: Array, sample := T.SM_MAIN) -> void:
	_fresh(sample)
	for st in steps:
		match String(st[0]):
			"confirm":
				_pick(int(st[1]), bool(st[2]))
				_press(_w.act_keys["confirm"])
				if _w.act_keys.has("adopt"):
					_press(_w.act_keys["adopt"])
			"step":
				_press(_w.step_keys[int(st[1])])


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialWaymarkWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"preview":
			_fresh()
			_pick(6, false)
		"far_need":
			_fresh()
			_pick(9, false)
		"six":
			_way([["confirm", 6, false]])
		"six_nine", "nine_six", "six_only", "one_only", "six_back":
			_way(T.ROUTES[step])
		"hints":
			_way(T.ROUTES["six_only"])
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"no_road":
			_way([["confirm", 6, false]])
			_press(_w.step_keys[T.GOAL_AT])
		"regret_shown":
			_fresh(T.SM_REGRET)
			_pick(6, false)
			_press(_w.act_keys["confirm"])
		"regret_keep":
			_fresh(T.SM_REGRET)
			_pick(6, false)
			_press(_w.act_keys["confirm"])
			_press(_w.act_keys["keep"])
		"regret_route":
			_way(T.ROUTES["six_nine"], T.SM_REGRET)
		"resend":
			_way([["confirm", 6, false]])
			_press(_w.move_keys["resend"])
		"save":
			_way([["confirm", 6, false], ["step", 3]])
			_press(_w.move_keys["save"])
		"chapter":
			_way([["confirm", 6, false]])
			_press(_w.move_keys["chapter"])
		"stale":
			_way([["confirm", 6, false]])
			_press(_w.retry_key)
			_press(_w.move_keys["stale"])
		"undo":
			_way(T.ROUTES["six_nine"])
			_press(_w.undo_key)
		"focus":
			_fresh()
			_press(_w.target_keys[6])
			_st["f1"] = _w.focused() == _w.target_keys[6]
			_press(_w.far_key)
			_st["f2"] = _w.focused() == _w.far_key
			_press(_w.far_key)
			_press(_w.act_keys["confirm"])
			_st["f3"] = _w.focused() == _w.step_keys[3] or _w.focused() == _w.step_keys.values()[0]
			_press(_w.step_keys[3])
			_st["f4"] = _w.focused() == _w.step_keys[T.GOAL_AT]
			_press(_w.sample_keys[T.SM_REGRET])
			_st["f5"] = _w.focused() == _w.sample_keys[T.SM_REGRET]
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialWaymarkWindow.open(_host, T.SM_MAIN, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialWaymarkWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialWaymarkWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	var wk: Dictionary = r["walk"]
	var rep := w.report_text()
	var lst := w.list_text()
	var msg := w.message
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: at 0, two changes, no waymark, five targets, the map shows, goal folded",
				w.visible and int(r["here"]) == 0 and int(r["left"]) == 2 and (r["markers"] as Array).is_empty() and w.target_keys.size() == 5
				and w.map_view != null and w.map_view.is_inside_tree() and not w.trial["goal"] and not w.hint_key.visible
				and w.act_keys["confirm"].disabled)
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and lst.contains(W.tx("goal")))
		"preview":
			_expect("6 picked: two edges, chances only, nothing spent", lst.contains(W.tx("tg") % ["6", "2"]) and not w.act_keys["confirm"].disabled
				and int(r["left"]) == 2 and (r["rows"] as Array).is_empty() and lst.contains(W.W.chances_line(T.preview(w.trial)["chances"])))
		"far_need":
			_expect("9 without Far Reach: cannot confirm (exactly three edges)", w.act_keys["confirm"].disabled
				and lst.contains(W.tx("pv_why") % W.reason("needs_far")))
		"six":
			_expect("6 changed from two edges: one waymark, one change left", (r["markers"] as Array).size() == 1
				and int((r["markers"] as Array)[0]["target"]) == 6 and int(r["left"]) == 1)
		"six_nine", "nine_six":
			_expect("%s: 6 in two steps, two different waymarks, time 0: met; original time 2" % step, r["state"] == T.ST_MET
				and int(r["here"]) == 6 and (wk["used"] as Array).size() == 2 and int(wk["time"]) == 0
				and int(r["original"]["walk"]["time"]) == 2 and rep.contains(W.tx("v_met")))
		"six_only":
			_expect("one waymark only: time 1, not met (marks, time)", r["gaps"] == [T.G_MARKS, T.G_TIME] and int(wk["time"]) == 1)
		"one_only":
			_expect("1 is one edge: no waymark at all", r["gaps"] == [T.G_MARKS, T.G_TIME] and (wk["used"] as Array).is_empty())
		"six_back":
			_expect("away and back: the step back uses the waymark, still at 0", r["gaps"] == [T.G_WHERE, T.G_MARKS, T.G_TIME]
				and int(r["here"]) == 0 and (wk["used"] as Array) == [6])
		"hints":
			_expect("hint 1: where / steps / time / waymarks; hint 2: distances step by step", String(_st["h1"]).contains(W.tx("h_short") % ["6", "2", "1", "1"]) and lst.contains(W.tx("marks") % W.tx("none"))
				and rep.contains(W.tx("h_dist") % ["1", "6", "2", "1"]) and int(w.trial["hint"]) == 2)
		"no_road":
			_expect("no road from 0 to 6: refused, nothing moved", msg == W.reason("no_road") and int(r["here"]) == 0
				and (r["markers"] as Array).size() == 1)
		"regret_shown":
			_expect("with Take Back: a single result waits, take or keep", not (r["pending"] as Dictionary).is_empty()
				and w.act_keys.has("adopt") and w.act_keys.has("keep") and (r["markers"] as Array).is_empty())
		"regret_keep":
			_expect("kept the old type: no waymark, the use counts", (r["markers"] as Array).is_empty() and int(r["left"]) == 1
				and (r["pending"] as Dictionary).is_empty())
		"regret_route":
			_expect("Take Back sample, both taken: the same walk, compared only", r["state"] == T.ST_COMPARE and int(wk["time"]) == 0
				and rep.contains(W.tx("r_compare") % ["2", "0", "2"]))
		"resend":
			_expect("the same confirm again: nothing recorded", msg == W.reason(T.W_REPLAY) and (w.trial["acts"] as Array).size() == 1
				and int(r["left"]) == 1)
		"save":
			_expect("read back after a step: at 3, the waymark used stays used", int(r["here"]) == 3 and (r["markers"] as Array).is_empty()
				and (wk["used"] as Array) == [6])
		"chapter":
			_expect("next chapter: the unused waymark lapses", int(r["ch"]) == 2 and (r["markers"] as Array).is_empty()
				and rep.contains(W.tx("l_chapter") % "2"))
		"stale":
			_expect("an older copy's callback: refused, the new copy unchanged", msg == W.reason(T.W_STALE) and (w.trial["acts"] as Array).is_empty()
				and int(r["here"]) == 0)
		"undo":
			_expect("step back: at 3 again, one waymark left", int(r["here"]) == 3 and (r["markers"] as Array).size() == 1)
		"focus":
			_expect("keyboard: target, Far Reach, confirm → a step, step → step to 6, sample chip",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and bool(_st["f4"]) and bool(_st["f5"]))
		"reopen":
			_expect("open again: a fresh start (goal folded, nothing done)", (w.trial["acts"] as Array).is_empty() and not w.trial["goal"])
