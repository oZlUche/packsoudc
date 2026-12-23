## P07-T38 gardener "lend soil to the cabbage, keep the black bean" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_soil.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_soil.gd -- --table    <- the card's four cells and the A2 tables
##     godot --headless --path . --script res://tools/p07/p07_trial_soil.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                         <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_soil.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                         <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_soil.gd")
const D := preload("res://core/run/faith/p07_trial_soil_deal.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const W := preload("res://ui/game/p07_trial_soil_window.gd")
const STEPS: Array[String] = ["open", "goal", "keep", "keep_wild", "move", "move_wild", "preview", "preview_wild", "cancel",
	"refuse_ore", "refuse_own", "refuse_last", "refuse_walk", "no_card", "again", "resend", "old", "ground", "end", "sell",
	"hints", "deal", "undo", "focus", "leave", "reopen", "close"]
const SHOTS: Array[String] = ["open", "keep", "move", "move_wild", "preview", "preview_wild", "refuse_ore", "no_card", "resend",
	"end", "hints", "deal"]
const SEED := 20261217
const NARROW := Vector2(900, 0)

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _narrow := false
var _host: Control = null
var _opener: Button = null
var _w: P07TrialSoilWindow = null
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
	_opener.text = "P07-T38"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


static func _cell(r: Dictionary) -> String:
	return "%s | %d | %s | target %s held %s | gold %d" % [String(r["state"]), int(r["shield"]), str(r["ids"]),
		String(r["target"].get("id", "")), str(r["bean_held"]), int(r["gold"])]


func _table() -> int:
	print("原样：没亲采 %s；已亲采 %s" % [str(T.original(false)), str(T.original(true))])
	print("")
	print("| 第二笔后 | 没有亲采 | 已亲采黑豆 |")
	print("|---|---|---|")
	var rows := T.table()
	print("| 保留原借地 | %s | %s |" % [_cell(rows[0]), _cell(rows[1])])
	print("| 改借白菜 | %s | %s |" % [_cell(rows[2]), _cell(rows[3])])
	print("")
	print("A2 拒绝（金、目标、盾 前 → 后；动作表不变）")
	print("| case | why | gold | target | shield | acts same |")
	print("|---|---|---|---|---|---|")
	for r in D.refusals():
		print("| %s | %s | %s | %s | %s | %s |" % [r["key"], r["why"], str(r["gold"]), str(r["target"]), str(r["shield"]), str(r["acts"])])
	for wild in [false, true]:
		print("")
		print("A2 读回（%s）" % ("已亲采" if wild else "没亲采"))
		print("| step | why | gold | target | id | held | live | counts | kinds | shield | deal open | chapter |")
		print("|---|---|---|---|---|---|---|---|---|---|---|---|")
		for r in D.timeline(wild):
			print("| %s | %s | %d | %d | %s | %s | %s | %s | %s | %d | %s | %d |" % [r["step"], r["why"], r["gold"], r["uid"], r["id"],
				str(r["held"]), str(r["live"]), str(r["counts"]), str(r["ids"]), r["shield"], str(r["deal_open"]), r["chapter"]])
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
			_w = P07TrialSoilWindow.open(_host, T.PL_CARD, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t38_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


func _fresh(plan := T.PL_CARD) -> void:
	if String(_w.trial["plan"]) != plan:
		_press(_w.plan_keys[plan])
	if not _w.retry_key.disabled:
		_press(_w.retry_key)


func _uid(tag: String) -> int:
	return T.uid_of(_w.trial, tag)


func _chip(tag: String) -> void:
	_press(_w.piece_keys[_uid(tag)])


## The first deal through the real keys: the black bean bought at m1 and given the soil; n2 by hand if [param wild];
## then the cabbage bought (with the iron ore if [param ore])
func _two(wild: bool, ore := false) -> void:
	_fresh()
	_press(_w.trade_keys["bean"])
	_chip("black_bean@shop")
	_press(_w.soil_key)
	if wild:
		_press(_w.trade_keys["wild"])
	_press(_w.trade_keys["ore" if ore else "cab"])


func _way(wild: bool, move: bool) -> void:
	_two(wild)
	if move:
		_chip("cabbage@shop")
		_press(_w.soil_key)
	else:
		_press(_w.keep_key)


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialSoilWindow.open(_host, T.PL_CARD, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"keep":
			_way(false, false)
		"keep_wild":
			_way(true, false)
		"move":
			_way(false, true)
		"move_wild":
			_way(true, true)
		"preview":
			_two(false)
			_chip("cabbage@shop")
			_st["pv"] = _w.list_text()
		"preview_wild":
			_two(true)
			_chip("cabbage@shop")
			_st["pv"] = _w.list_text()
		"cancel":
			_press(_w.cancel_key)
		"refuse_ore":
			_two(false, true)
			_chip("iron_ore@shop")
			_press(_w.soil_key)
		"refuse_own":
			_two(false)
			_chip("black_bean@own")
			_press(_w.soil_key)
		"refuse_last":
			_two(false)
			_chip("black_bean@shop")
			_press(_w.soil_key)
		"refuse_walk":
			_two(false)
			_press(_w.trade_keys["walk"])
			_chip("cabbage@shop")
			_press(_w.soil_key)
		"no_card":
			_fresh(T.PL_NONE)
			_press(_w.trade_keys["bean"])
			_chip("black_bean@shop")
			_press(_w.soil_key)
		"again":
			_fresh()
			_press(_w.trade_keys["bean"])
			_chip("black_bean@shop")
			_press(_w.soil_key)
			_press(_w.trade_keys["ore"])
			_chip("cabbage@shop")
			_press(_w.soil_key)
			_chip("iron_ore@shop")
			_press(_w.soil_key)
		"resend":
			_way(true, true)
			_press(_w.resend_key)
		"old":
			_st["cid"] = _w.last_soil()
			_press(_w.undo_key)
			_w.resend(String(_st["cid"]))
		"ground":
			_way(true, true)
			var cab := _uid("cabbage@shop")
			_chip("cabbage@shop")
			_press(_w.drop_key)
			_st["down"] = int(_w.result()["shield"])
			_press(_w.piece_keys[cab])
			_press(_w.pick_key)
		"end":
			_way(true, true)
			_press(_w.trade_keys["end"])
		"sell":
			_press(_w.undo_key)
			_chip("cabbage@shop")
			_press(_w.sell_key)
		"hints":
			_way(false, false)
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"deal":
			_fresh()
			_press(_w.deal_key)
		"undo":
			_press(_w.deal_key)
			_way(true, true)
			_press(_w.undo_key)
		"focus":
			_fresh()
			_press(_w.trade_keys["bean"])
			_st["f1"] = _w.focused() == _w.trade_keys["bean"]
			var u := _uid("black_bean@shop")
			_press(_w.piece_keys[u])
			_st["f2"] = _w.focused() == _w.piece_keys[u]
			_press(_w.soil_key)
			_st["f3"] = _w.focused() == _w.resend_key
			_press(_w.plan_keys[T.PL_NONE])
			_st["f4"] = _w.focused() == _w.plan_keys[T.PL_NONE]
			_press(_w.plan_keys[T.PL_CARD])
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialSoilWindow.open(_host, T.PL_CARD, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialSoilWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialSoilWindow).is_closed()) and _opener.has_focus())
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
			_expect("window open: 06S3 held, 20 gold, nothing counts, no target, goal folded",
				w.visible and int(r["gold"]) == 20 and int(r["shield"]) == 0 and tg.is_empty() and rep.contains(W.tx("r_target_none"))
				and not w.trial["goal"] and not w.hint_key.visible and w.piece_keys.size() == 3)
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal")))
		"keep":
			_expect("keep, no n2: the black bean 3, gold 16, not yet (cabbage)", int(r["shield"]) == 3 and int(r["gold"]) == 16
				and String(tg["id"]) == "black_bean" and r["gaps"] == [T.G_CABBAGE, T.G_SHIELD] and rep.contains(W.tx("g_cabbage")))
		"keep_wild":
			_expect("keep, n2 by hand: one kind once, 3", int(r["shield"]) == 3 and r["ids"] == ["black_bean"] and int(r["gold"]) == 16)
		"move":
			_expect("move, no n2: the bean lapses, the cabbage 3, the bought bean still held", int(r["shield"]) == 3 and r["ids"] == ["cabbage"]
				and String(tg["id"]) == "cabbage" and rep.contains(W.tx("g_bean")) and _held("black_bean", "shop"))
		"move_wild":
			_expect("move, n2 by hand: 6, met", int(r["shield"]) == 6 and r["state"] == T.ST_MET and rep.contains(W.tx("v_met") % "6")
				and int(r["gold"]) == 16 and _held("black_bean", "shop"))
		"preview":
			var pv := String(_st["pv"])
			_expect("preview, no n2: the bought bean lapses, the bean kind stops counting, apart; nothing changed",
				pv.contains(W.tx("pv_lose") % W.item("black_bean")) and pv.contains(W.tx("pv_gain") % W.item("cabbage"))
				and pv.contains(W.tx("pv_shield") % ["3", "3"]) and int(r["gold"]) == 16 and String(tg["id"]) == "black_bean")
		"preview_wild":
			var pv := String(_st["pv"])
			_expect("preview, n2 by hand: the bought bean lapses, no kind stops counting, 3 → 6",
				pv.contains(W.tx("pv_lose") % W.tx("none")) and pv.contains(W.tx("pv_shield") % ["3", "6"]) and String(tg["id"]) == "black_bean")
		"cancel":
			_expect("cancel: nothing spent, the target stays, the deal still open, the 2 gold of the deal not refunded",
				int(w.trial["sel"]) == 0 and int(r["gold"]) == 16 and String(tg["id"]) == "black_bean" and bool(r["deal_open"]))
		"refuse_ore":
			_expect("the iron ore of the same deal: refused, nothing changed", msg == W.reason(R.X_NOT_PLANT) and String(tg["id"]) == "black_bean" and acts == 3)
		"refuse_own":
			_expect("the black bean brought along: refused", msg == W.reason(R.X_NOT_HERE) and String(tg["id"]) == "black_bean" and acts == 3)
		"refuse_last":
			_expect("the black bean of the deal before: refused", msg == W.reason(R.X_NOT_HERE) and acts == 3)
		"refuse_walk":
			_expect("walked away, then the soil: refused", msg == W.reason(R.X_NO_EVENT) and String(tg["id"]) == "black_bean" and acts == 4)
		"no_card":
			_expect("no card: refused, the deal's 2 gold stays spent", msg == W.reason(R.X_NOT_HELD) and tg.is_empty() and int(r["gold"]) == 18)
		"again":
			_expect("the soil again on the same deal: refused", msg == W.reason(R.X_USED) and String(tg["id"]) == "cabbage" and acts == 4)
		"resend":
			_expect("the same soil again: the first result", msg == W.reason(T.W_REPLAY) and acts == 5 and int(r["shield"]) == 6)
		"old":
			_expect("a soil sent before the step back: refused", msg == W.reason(T.W_OLD) and acts == 4 and String(tg["id"]) == "black_bean")
		"ground":
			_expect("put down 3, picked up 6 (the same piece)", int(_st["down"]) == 3 and int(r["shield"]) == 6 and bool(tg["held"]))
		"end":
			_expect("chapter's end: the soil was this chapter's; 0", int(r["chapter"]) == 2 and not bool(tg["live"]) and int(r["shield"]) == 0
				and rep.contains(W.tx("t_old")))
		"sell":
			_expect("sold after the undo: the cabbage gone, 3, 17 gold", int(r["chapter"]) == 1 and int(r["shield"]) == 3 and int(r["gold"]) == 17
				and not bool(tg["held"]))
		"hints":
			_expect("hint 1: the cabbage, 3 short; hint 2: the sources", String(_st["h1"]).contains(W.tx("h_cabbage"))
				and String(_st["h1"]).contains(W.tx("h_shield") % "3") and rep.contains(W.tx("h_src_soil")) and rep.contains(W.tx("h_src_one"))
				and int(w.trial["hint"]) == 2)
		"deal":
			_expect("When does a deal end: 6 refusals and two timelines", w.deal_lines().size() == 1 + 6 + 2 * D.timeline(false).size()
				and rep.contains(W.tx("a_ore")) and rep.contains(W.tx("s_retry")))
		"undo":
			_expect("step back: the last soil undone, the target back on the bean", acts == 4 and String(tg["id"]) == "black_bean" and not w.deal_open)
		"focus":
			_expect("keyboard: trade key, piece chip, soil moves to resend, plan chip keep the focus",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and bool(_st["f4"]))
		"reopen":
			_expect("open again: a fresh start (goal folded, nothing done)", acts == 0 and not w.trial["goal"])


func _held(id: String, src: String) -> bool:
	for p in _w.result()["pieces"]:
		if String(p["id"]) == id and String(p["src"]) == src and bool(p["held"]):
			return true
	return false
