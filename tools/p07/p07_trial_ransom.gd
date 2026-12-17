## P07-T20 "keep the valuable one when begging" (practice window, nothing is saved):
##     godot --path . --script res://tools/p07/p07_trial_ransom.gd                          <- the window by hand; close it to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_ransom.gd -- --table    <- every way: scale, preview, receipt, copy, verdict
##     godot --headless --path . --script res://tools/p07/p07_trial_ransom.gd -- --replay [--lang=zh|en] [--narrow]
##                                                                                           <- auto replay through the real keys
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_ransom.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                                           <- same replay, one screenshot per step in [constant SHOTS]
## --narrow gives the window a 900 px wide room (it keeps its shape and shrinks). Text size: PACKSDC_TEXT_SIZE.
## Exit 0 = every step matched. The replay ends by checking that the item uid counter, the global random stream and
## every file under user:// are untouched.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_ransom.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")
const SR := preload("res://tools/p07/p07_escape_odds.gd")
const W := preload("res://ui/game/p07_trial_ransom_window.gd")
const A := T.KEY_A
const B := T.KEY_B
const STEPS: Array[String] = ["open", "goal", "b_only", "b_haggle", "a_plain", "a_haggle", "both", "preview", "stale",
	"c39", "zero", "p2", "gap1", "same", "again_on", "resend", "locked", "hints", "undo", "focus", "leave", "reopen", "close"]
const SHOTS: Array[String] = ["open", "b_only", "a_plain", "a_haggle", "both", "stale", "c39", "p2", "gap1", "same",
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
var _w: P07TrialRansomWindow = null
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
	_opener.text = "P07-T20"
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


const DEAL := [["ask"], ["confirm"]]


## The table's ways: [name, sample, acts]
static func cases() -> Array:
	return [
		["只交 B，不讨价", T.S_PLAIN, [["put", B]] + DEAL],
		["只交 B，想开讨价", T.S_PLAIN, [["put", B], ["haggle"]] + DEAL],
		["只交 A，不讨价", T.S_PLAIN, [["put", A]] + DEAL],
		["只交 A，讨价", T.S_PLAIN, [["put", A], ["haggle"]] + DEAL],
		["两件都交", T.S_PLAIN, [["put", A], ["put", B]] + DEAL],
		["空托盘", T.S_PLAIN, DEAL],
		["只交 A 讨价后重发、读回、新请求", T.S_PLAIN, [["put", A], ["haggle"]] + DEAL + [["resend"], ["reload"], ["new"]]],
		["报价后改盘再确认", T.S_PLAIN, [["put", A], ["ask"], ["put", B], ["confirm"], ["cancel"]]],
		["钱包 39：只交 A 不讨价，再开讨价", T.S_C39, [["put", A]] + DEAL + [["haggle"]] + DEAL],
		["没有余量：只交 B", T.S_ZERO, [["put", B]] + DEAL],
		["没有余量：只交 A 想讨价", T.S_ZERO, [["put", A], ["haggle"]] + DEAL],
		["开价 2：空托盘想讨价", T.S_P2, [["haggle"]] + DEAL],
		["只差一点：A 66 讨价", T.S_GAP1, [["put", A], ["haggle"]] + DEAL],
		["两件同价：先 A 后 B，再调换", T.S_SAME, [["put", A], ["put", B], ["swap"]]],
		["两件同价：取回 A 再放", T.S_SAME, [["put", A], ["put", B], ["off", A], ["put", A], ["put", A]]],
	]


static func step_of(t: Dictionary, a: Array) -> Dictionary:
	match String(a[0]):
		"put":
			return T.put(t, String(a[1]))
		"off":
			return T.take_off(t, String(a[1]))
		"swap":
			return T.swap(t)
		"haggle":
			return T.haggle(t)
		"ask":
			return T.ask(t)
		"cancel":
			return T.cancel(t)
		"confirm":
			return T.confirm(t)
		"resend":
			return T.resend(t)
		"reload":
			return T.read_back(t)
		"new":
			return T.send_new(t)
	return {"ok": false, "why": "bad", "trial": t}


func _table() -> int:
	print("| way | act | refused | scale | haggle | goods | neg | credit | need | saves | pay | wits use | over | sent | wallet | wits | dealt | verdict | gaps |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for c in cases():
		var t := T.fresh(String(c[1]))
		for a in c[2]:
			var r := step_of(t, a)
			if bool(r["ok"]):
				t = r["trial"]
			var res := T.result(t)
			var p: Dictionary = res["preview"]
			var sent := ""
			if not (res["log"] as Array).is_empty() and String(a[0]) in ["confirm", "resend", "reload", "new"] and bool(r["ok"]):
				var row: Dictionary = (res["log"] as Array).back()
				sent = "%s %s%s" % [row["req"], "ok" if bool(row["ok"]) else String(row["why"]), " (replay)" if bool(row["replay"]) else ""]
			print("| %s | %s | %s | %s | %s | %d | %s | %d | %d | %d | %d | %d | %d | %s | %d | %d | %s | %s | %s |" % [c[0],
				" ".join(PackedStringArray((a as Array).map(func(x): return str(x)))), r["why"], ", ".join(PackedStringArray(res["tray"])),
				"on" if bool(res["haggle_on"]) else "off", int(p["items"]),
				("%s +%d" % [p["top_key"], int(p["neg_extra"])]) if String(p["top_key"]) != "" else "", int(p["credit"]),
				int(p["need_plain"]), int(p["savings"]), int(p["coins"]), int(p["use"]), int(p["waste"]), sent, int(res["coins"]),
				int(res["left"]), ("%s → %s" % [res["req"], ", ".join(PackedStringArray(res["given"]))]) if bool(res["dealt"]) else "",
				res["state"], ", ".join(PackedStringArray(res["gaps"]))])
	print("")
	print("原样副本（每个样本各一份，只交 B、不讨价，请求 %s）：" % T.ORIGINAL_REQ)
	for s in T.SAMPLE_KEYS:
		var o: Dictionary = T.result(T.fresh(s))["original"]
		print("- %s：dealt %s · credit %d · pay %d · wallet %d · wits %d · %s" % [s, o["dealt"], int(o["credit"]), int(o["pay"]),
			int(o["coins"]), int(o["left"]), o["state"]])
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
			_w = P07TrialRansomWindow.open(_host, T.S_PLAIN, NARROW if _narrow else Vector2.ZERO)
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
		var path := "%s/p07_t20_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, STEPS[_i]]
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


func _deal() -> void:
	_press(_w.ask_key)
	_press(_w.confirm_key)


func _fresh(sample := T.S_PLAIN) -> void:
	if String(_w.trial["sample"]) != sample:
		_press(_w.sample_keys[sample])
	if not (_w.trial["acts"] as Array).is_empty():
		_press(_w.retry_key)


func _do(step: String) -> void:
	match step:
		"open":
			_opener.grab_focus()
			_w = P07TrialRansomWindow.open(_host, T.S_PLAIN, NARROW if _narrow else Vector2.ZERO)
		"goal":
			_press(_w.try_key)
		"b_only":
			_press(_w.put_keys[B])
			_deal()
		"b_haggle":
			_fresh()
			_press(_w.put_keys[B])
			_press(_w.haggle_key)
			_st["msg"] = _w.message
			_deal()
		"a_plain":
			_fresh()
			_press(_w.put_keys[A])
			_deal()
		"a_haggle":
			_fresh()
			_press(_w.put_keys[A])
			_press(_w.haggle_key)
			_deal()
		"both":
			_fresh()
			_press(_w.put_keys[A])
			_press(_w.put_keys[B])
			_st["neg"] = _w.report_text()
			_deal()
		"preview":
			_fresh()
			_press(_w.put_keys[A])
			_press(_w.haggle_key)
		"stale":
			_press(_w.ask_key)
			_st["quote"] = _w.list_text()
			_press(_w.put_keys[B])
		"c39":
			_fresh(T.S_C39)
			_press(_w.put_keys[A])
			_deal()
			_st["short"] = _w.result().duplicate(true)
			_press(_w.haggle_key)
			_deal()
		"zero":
			_fresh(T.S_ZERO)
			_press(_w.put_keys[A])
			_press(_w.haggle_key)
			_st["msg"] = _w.message
			_press(_w.put_keys[A])
			_press(_w.put_keys[B])
			_deal()
		"p2":
			_fresh(T.S_P2)
			_press(_w.haggle_key)
			_st["msg"] = _w.message
			_deal()
		"gap1":
			_fresh(T.S_GAP1)
			_press(_w.put_keys[A])
			_press(_w.haggle_key)
		"same":
			_fresh(T.S_SAME)
			_press(_w.put_keys[A])
			_press(_w.put_keys[B])
			_st["first"] = String(_w.result()["preview"]["top_key"])
			_press(_w.swap_key)
		"again_on":
			_press(_w.put_keys[B])
			_press(_w.put_keys[B])
		"resend":
			_fresh()
			_press(_w.put_keys[A])
			_press(_w.haggle_key)
			_deal()
			_press(_w.resend_key)
			_press(_w.read_key)
			_press(_w.new_key)
		"locked":
			_press(_w.put_keys[B])
		"hints":
			_fresh()
			_press(_w.put_keys[B])
			_deal()
			_press(_w.hint_key)
			_st["h1"] = _w.report_text()
			_press(_w.hint_key)
		"undo":
			_press(_w.undo_key)
			_press(_w.undo_key)
		"focus":
			_fresh()
			_press(_w.put_keys[A])
			_st["f1"] = _w.focused() == _w.put_keys[A]
			_press(_w.haggle_key)
			_st["f2"] = _w.focused() == _w.haggle_key
			_press(_w.ask_key)
			_st["f3"] = _w.focused() == _w.confirm_key
			_press(_w.confirm_key)
			_st["f4"] = _w.focused() == _w.resend_key
		"leave":
			_st["old"] = _w
			_press(_w.back_key)
		"reopen":
			_w = P07TrialRansomWindow.open(_host, T.S_PLAIN, NARROW if _narrow else Vector2.ZERO)
		"close":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			_w._handle(ev)
	print("STEP %02d %s" % [_i + 1, step])


func _check(step: String) -> void:
	if step == "close":
		var gone: Variant = _w
		_expect("Esc closes it, focus back on the opener", (not is_instance_valid(gone) or (gone as P07TrialRansomWindow).is_closed()) and _opener.has_focus())
		return
	if step == "leave":
		var old: Variant = _st["old"]
		_expect("Back: the window goes, focus back on the opener",
			(not is_instance_valid(old) or (old as P07TrialRansomWindow).is_closed()) and _opener.has_focus())
		return
	var w := _w
	var r := w.result()
	match step:
		"open":
			if _narrow:
				_expect("narrow room: window %d px wide ≤ 900" % w.size.x, w.size.x <= 900)
			_expect("window open: 100 asked, 40 gold, 1 Wits, empty scale, goal folded; the original copy listed",
				w.visible and int(r["price"]) == 100 and int(r["coins"]) == 40 and int(r["left"]) == 1 and (r["tray"] as Array).is_empty()
				and not w.trial["goal"] and not w.hint_key.visible and w.report_text().contains(w.original_line()))
		"goal":
			_expect("Try it: the goal line shows", w.trial["goal"] and w.list_text().contains(W.tx("goal") % W.good_name(B)))
		"b_only":
			_expect("B alone: counts 105, pays 0, Wits kept, B lost", int(r["credit"]) == 105 and int(r["pay"]) == 0 and int(r["left"]) == 1
				and r["gaps"] == [T.G_LOST] and w.report_text().contains(w.verdict_line()))
		"b_haggle":
			_expect("B alone: Haggle refused (covered), the same deal", String(_st["msg"]) == M.text(M.H_COVERED, _lang)
				and int(r["pay"]) == 0 and int(r["left"]) == 1 and r["gaps"] == [T.G_LOST])
		"a_plain":
			_expect("A alone, no haggle: 60, pays 40, B kept", int(r["credit"]) == 60 and int(r["pay"]) == 40 and int(r["coins"]) == 0
				and r["gaps"] == [T.G_PAID] and r["fate"][B] == "kept")
		"a_haggle":
			_expect("A alone, haggle: pays 0, Wits 0, met; the fate from the receipt", r["state"] == T.ST_MET and int(r["left"]) == 0
				and int(r["coins"]) == 40 and w.report_text().contains(w.fate_line(r)))
		"both":
			_expect("both: 145, Negotiation on B only, B lost", int(r["credit"]) == 145 and r["gaps"] == [T.G_LOST]
				and String(_st["neg"]).contains(W.tx("r_neg") % [W.good_name(B), "35"]))
		"preview":
			_expect("the preview: price 100, goods 40, +20, owed 40, Haggle saves 40, pay 0, 1 Wits; nothing booked",
				not bool(r["dealt"]) and int(r["left"]) == 1 and w.report_text().contains(W.tx("r_haggle_on") % ["40", "40"])
				and w.report_text().contains(W.tx("r_pay") % ["0", "1"]) and r["state"] == T.ST_NONE)
		"stale":
			_expect("a quote, then a changed scale: stale, Confirm off (Haggle switched off by the change)",
				String(_st["quote"]).contains(W.tx("ask") % ["0", "1"]) and bool(r["stale"]) and w.confirm_key.disabled
				and not bool(r["haggle_on"]) and w.list_text().contains(W.tx("ask_stale")))
		"c39":
			var s: Dictionary = _st["short"]
			_expect("wallet 39: A alone refused (r1, both goods and the Wits stay), then with Haggle dealt as r2",
				not bool(s["dealt"]) and int(s["coins"]) == 39 and int(s["left"]) == 1 and String(s["log"][0]["why"]) == M.X_SHORT
				and bool(r["dealt"]) and String(r["req"]) == "r2" and int(r["pay"]) == 0 and r["state"] == T.ST_MET
				and w.report_text().contains(w.log_lines()[0]))
		"zero":
			_expect("no Wits: no Haggle, B still deals", String(_st["msg"]) == M.text(M.H_NO_LEFT, _lang) and bool(r["dealt"])
				and r["given"] == [B] and int(r["pay"]) == 0)
		"p2":
			_expect("asking 2: 40% rounds to 0, no saving; pays 2 and keeps the Wits", String(_st["msg"]) == M.text(M.H_NO_SAVING, _lang)
				and int(r["pay"]) == 2 and int(r["left"]) == 1)
		"gap1":
			_expect("1 short: Haggle on saves only 1 (40 by the price)", int(r["preview"]["need_plain"]) == 1 and int(r["preview"]["savings"]) == 1
				and int(r["preview"]["coins"]) == 0 and w.report_text().contains(W.tx("r_haggle_on") % ["40", "1"]))
		"same":
			_expect("equal values: Negotiation on the first put (A), a swap moves it to B", String(_st["first"]) == A
				and String(r["preview"]["top_key"]) == B and r["tray"] == [B, A])
		"again_on":
			_expect("take B back and put it again: it goes last", r["tray"] == [A, B] and String(r["preview"]["top_key"]) == A)
		"resend":
			var rows: Array = r["log"]
			_expect("send again and read back: the first deal back; a new request refused; nothing twice",
				rows.size() == 4 and bool(rows[1]["replay"]) and bool(rows[2]["replay"]) and String(rows[3]["why"]) == M.X_DONE
				and int(r["left"]) == 0 and int(r["coins"]) == 40 and r["given"] == [A])
		"locked":
			_expect("after the deal the scale is locked: only a reopen", w.put_keys[B].disabled and r["tray"] == [A])
		"hints":
			_expect("hint 1 says B was handed; hint 2 explains both cards",
				String(_st["h1"]).contains(W.tx("h_lost") % W.good_name(B)) and int(w.trial["hint"]) == 2
				and w.report_text().contains(W.tx("h_neg") % "50"))
		"undo":
			_expect("undo the confirm and the ask: back to B on the scale", not bool(r["dealt"]) and r["tray"] == [B]
				and (r["log"] as Array).is_empty())
		"focus":
			_expect("keyboard: the good's key, then Haggle, then Confirm, then Send again",
				bool(_st["f1"]) and bool(_st["f2"]) and bool(_st["f3"]) and bool(_st["f4"]))
		"reopen":
			_expect("open again: a fresh start (goal folded)", (w.trial["acts"] as Array).is_empty() and not w.trial["goal"]
				and r["state"] == T.ST_NONE)
