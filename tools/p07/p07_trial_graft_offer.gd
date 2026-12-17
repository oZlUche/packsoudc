## P07-T39 gardener "give up one fresh crop" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_graft_offer.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_graft_offer.gd -- --table    <- the card's rows and the A2 tables
##     godot --headless --path . --script res://tools/p07/p07_trial_graft_offer.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                         <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_graft_offer.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                         <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_graft_offer.gd")
const S := preload("res://core/run/faith/p07_trial_graft_offer_swap.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const W := preload("res://ui/game/p07_trial_graft_offer_window.gd")
const STEPS: Array[String] = ["open", "goal", "none", "use", "own", "same", "aim_fresh", "preview", "cancel", "swap", "plain",
	"counted", "again", "resend", "old", "end", "hints", "cost", "undo", "focus", "leave", "reopen", "close"]
const SHOTS: Array[String] = ["open", "none", "use", "own", "same", "preview", "swap", "plain", "resend", "end", "hints", "cost"]
const SEED := 20261217
const NARROW := Vector2(900, 0)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialGraftOfferWindow = null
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
	_opener.text = "P07-T39"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _table() -> int:
	print("原样：n2 后 %s；n2、n1 后 %s" % [str(T.original(["n2"])), str(T.original(["n2", "n1"]))])
	print("")
	print("| 决定 | 拒绝 | 盾 | 计入 | 交出 | 剩新豆 | 判定 | 机会还在 |")
	print("|---|---|---|---|---|---|---|---|")
	for r in T.table():
		print("| %s | %s | %d | %s | %s | %d | %s | %s |" % [r["key"], r["why"], r["shield"], str(r["ids"]), str(r["given"]), r["fresh_left"], r["state"], str(r["chance"])])
	var sw := S.swap()
	print("")
	print("A2 n1 后：%s" % str(sw["before"]))
	print("A2 预览：%s" % str(sw["preview"]))
	print("A2 确认：%s" % str(sw["confirm"]))
	print("A2 取消：%s" % str(sw["cancel"]))
	print("")
	print("A2 拒绝（实物、目标、盾 前 → 后；动作表不变；机会还在）")
	print("| case | why | counts | target | shield | acts same | chance |")
	print("|---|---|---|---|---|---|---|")
	for r in S.refusals():
		print("| %s | %s | %s | %s | %s | %s | %s |" % [r["key"], r["why"], str(r["counts"]), str(r["target"]), str(r["shield"]), str(r["acts"]), str(r["chance"])])
	print("")
	print("A2 读回")
	print("| step | why | shield | kinds | target | id | target held | live | counts | held | given | all | chapter |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r in S.timeline():
		print("| %s | %s | %d | %s | %d | %s | %s | %s | %s | %d | %d | %d | %d |" % [r["step"], r["why"], r["shield"], str(r["ids"]), r["uid"], r["id"],
			str(r["held_t"]), str(r["live"]), str(r["counts"]), r["held"], r["given"], r["all"], r["chapter"]])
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
			_w = P07TrialGraftOfferWindow.open(_host, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t39_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


func _fresh() -> void:
	if not _w.retry_key.disabled:
		_press(_w.retry_key)


func _chip(uid: int) -> void:
	_press(_w.piece_keys[uid])


## n2 by hand, then (when [param give] > 0) choose [param give] and [param aim] and swap
func _a1(give: int, aim: int) -> void:
	_fresh()
	_press(_w.route_keys["wild"])
	if give > 0:
		_chip(give)
		_chip(aim)
		_press(_w.graft_key)


func _n1() -> void:
	_a1(4, 3)
	_press(_w.route_keys["next"])


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialGraftOfferWindow.open(_host, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"none":
			_a1(0, 0)
			_press(_w.route_keys["skip"])
		"use":
			_a1(4, 3)
		"own":
			_a1(1, 3)
		"same":
			_a1(4, 1)
		"aim_fresh":
			_a1(4, 5)
		"preview":
			_n1()
			_chip(8)
			_chip(2)
			_st["pv"] = _w.list_text()
		"cancel":
			_press(_w.cancel_key)
		"swap":
			_n1()
			_chip(8)
			_chip(2)
			_press(_w.graft_key)
		"plain":
			_a1(4, 3)
			_press(_w.route_keys["plain"])
			_st["skip_off"] = _w.route_keys["skip"].disabled
			_chip(7)
			_chip(2)
			_press(_w.graft_key)
		"counted":
			_n1()
			_chip(8)
			_chip(3)
			_press(_w.graft_key)
		"again":
			_n1()
			_chip(8)
			_chip(2)
			_press(_w.graft_key)
			_chip(7)
			_chip(1)
			_press(_w.graft_key)
		"resend":
			_press(_w.resend_key)
		"old":
			_st["cid"] = _w.last_graft()
			_press(_w.undo_key)
			_w.resend(String(_st["cid"]))
		"end":
			_n1()
			_chip(8)
			_chip(2)
			_press(_w.graft_key)
			_press(_w.route_keys["end"])
		"hints":
			_a1(0, 0)
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"cost":
			_fresh()
			_press(_w.cost_key)
		"undo":
			_press(_w.cost_key)
			_a1(4, 3)
			_press(_w.undo_key)
		"focus":
			_fresh()
			_press(_w.route_keys["wild"])
			_st["f1"] = _w.focused() == _w.route_keys["wild"]
			_chip(4)
			_st["f2"] = _w.focused() == _w.piece_keys[4]
			_chip(3)
			_press(_w.graft_key)
			_st["f3"] = _w.focused() == _w.resend_key
			_press(_w.cost_key)
			_st["f4"] = _w.focused() == _w.cost_key
			_press(_w.cost_key)
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialGraftOfferWindow.open(_host, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialGraftOfferWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialGraftOfferWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	var tg: Dictionary = r["target"]
	var rep := w.report_text()
	var msg := w.message
	var acts := (w.trial["acts"] as Array).size()
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: 06S4 held, three pieces, nothing counts, no target, goal folded",
				w.visible and int(r["shield"]) == 0 and tg.is_empty() and r["held"] == [T.S4] and w.piece_keys.size() == 3
				and not w.trial["goal"] and not w.hint_key.visible)
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal")))
		"none":
			_expect("n2 unused: one kind, 3, the pear missing", int(r["shield"]) == 3 and r["gaps"] == [T.G_PEAR, T.G_SHIELD] and rep.contains(W.tx("g_pear")))
		"use":
			_expect("a fresh black bean for the pear: 6, met, one given", int(r["shield"]) == 6 and r["state"] == T.ST_MET
				and (r["given"] as Array).size() == 1 and int(tg["uid"]) == 3 and rep.contains(W.tx("v_met")))
		"own":
			_expect("the brought black bean as the cost: refused, nothing given, the chance stays", msg == W.reason(R.X_NOT_HERE)
				and (r["given"] as Array).is_empty() and not bool(r["harvest_used"]) and acts == 1)
		"same":
			_expect("a black bean as the target: refused", msg == W.reason(R.X_SAME) and acts == 1 and not bool(r["harvest_used"]))
		"aim_fresh":
			_expect("a fresh bean as the target: refused", msg == W.reason(R.X_NOT_HERE) and acts == 1)
		"preview":
			var pv := String(_st["pv"])
			_expect("preview at n1: the datura given, the pear stops counting, the pomelo new, apart; 12 → 9; nothing changed",
				pv.contains(W.tx("pv_give") % W.piece_name(w._piece(8))) and pv.contains(W.tx("pv_lapse") % W.piece_name(w._piece(3)))
				and pv.contains(W.tx("pv_aim") % W.piece_name(w._piece(2))) and pv.contains(W.tx("pv_shield") % ["12", "9"]) and int(r["shield"]) == 12)
		"cancel":
			_expect("cancel: 12 stays, the pear still the target", int(r["shield"]) == 12 and int(tg["uid"]) == 3 and (w.trial["sel"] as Array).is_empty())
		"swap":
			_expect("swap confirmed: 9, the datura given, the pear held but not counted", int(r["shield"]) == 9 and int(tg["uid"]) == 2
				and (r["given"] as Array).size() == 2 and bool(w._piece(3)["held"]) and not bool(w._piece(3)["counts"]) and rep.contains(W.tx("v_met")))
		"plain":
			_expect("o1 opens no harvest: the leave key is off, a swap is refused", bool(_st["skip_off"]) and msg == W.reason(R.X_NO_EVENT) and acts == 3)
		"counted":
			_expect("the pear (counted already) as the target: refused", msg == W.reason(R.X_COUNTED) and int(r["shield"]) == 12 and acts == 3)
		"again":
			_expect("a second swap on the same harvest: refused", msg == W.reason(R.X_USED) and int(r["shield"]) == 9 and acts == 4)
		"resend":
			_expect("the same swap again: the first result", msg == W.reason(T.W_REPLAY) and acts == 4 and int(r["shield"]) == 9)
		"old":
			_expect("a swap sent before the step back: refused", msg == W.reason(T.W_OLD) and acts == 3 and int(r["shield"]) == 12)
		"end":
			_expect("chapter's end: nothing carries over, 0", int(r["chapter"]) == 2 and int(r["shield"]) == 0 and not bool(tg["live"]) and rep.contains(W.tx("t_old")))
		"hints":
			_expect("hint 1: the pear; hint 2: what can be given and aimed", String(_st["h1"]).contains(W.tx("h_pear"))
				and rep.contains(W.tx("h_give")) and rep.contains(W.tx("h_aim")) and int(w.trial["hint"]) == 2)
		"cost":
			_expect("The cost of a second swap: preview, confirm, cancel, 6 refusals and the read backs",
				w.cost_lines().size() == 5 + 6 + S.timeline().size() and rep.contains(W.tx("a_counted")) and rep.contains(W.tx("s_retry")))
		"undo":
			_expect("step back: the swap undone, the bean back", acts == 1 and tg.is_empty() and not w.cost_open)
		"focus":
			_expect("keyboard: route key, piece chip, swap moves to resend, comparison key keep the focus",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and bool(_st["f4"]))
		"reopen":
			_expect("open again: a fresh start (goal folded, nothing done)", acts == 0 and not w.trial["goal"])
