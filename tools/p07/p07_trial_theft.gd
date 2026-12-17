## P07-T19 trial "take two, leave the salve for after the fight" (nothing is saved, no real loot, no real run):
##     godot --path . --script res://tools/p07/p07_trial_theft.gd                  <- open the trial, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_theft.gd -- --table
##                                                                             <- A1: seeds, the E1 branch table, the routes compared (markdown)
##     godot --headless --path . --script res://tools/p07/p07_trial_theft.gd -- --replay [--lang=zh|en]
##                                                                             <- A2: auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_theft.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                             <- same replay, one screenshot per step (narrow: 1280x1000)
## Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Exit 0 = the tables were written (or the replay matched) and the item uid counter, the global random stream and
## every file under user:// (logs and caches left out) are as before.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_theft.gd")
const R := preload("res://core/run/faith/p07_theft_pool_practice.gd")
const W := preload("res://ui/game/p07_trial_theft_window.gd")
const L := preload("res://tools/p07/p07_theft_pool.gd")

const SEED := 20261217
## [step, what is expected afterwards]
const ROUTE: Array = [
	["open", "goal folded, steal focused"], ["goal", "goal unfolded"], ["steal", "two shown, 2 left"], ["pick11", "#11 taken"],
	["steal", "second steal landed"], ["pick12", "#12 taken"], ["win", "done, 1 left"], ["retry", "verdict cleared, 3 left"],
	["one", "one take then the win: not yet"], ["hint", "first hint"], ["hint", "second hint"], ["e3", "E3: empty, nothing paid"],
	["win", "E3: loot intact"], ["back", "closed by the pad's back"],
]

var _shot := ""
var _replay := false
var _lang := "zh"
var _tier := "medium"
var _narrow := false
var _host: Control = null
var _w: P07TrialTheftWindow = null
var _opened := false
var _frames := 0
var _i := 0
var _bad := 0
var _uid0 := 0
var _rand0 := 0
var _files0 := {}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		_window(opts)
		return
	var files := L.user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := L.user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _names(uids: Array, which := "E1") -> String:
	var out: Array = []
	for u in uids:
		for row in R.LOOT[which]:
			if int(row[1]) == int(u):
				out.append("%s #%d" % [Names.of(R.item_def(String(row[0])), "zh"), int(u)])
	return "、".join(out) if not out.is_empty() else "—"


static func _verdict(t: P07TrialTheft) -> String:
	var v := t.verdict
	return "%s（%s）" % ["达成" if bool(v["ok"]) else "未达成", ", ".join(v["gaps"]) if not (v["gaps"] as Array).is_empty() else "无缺口"]


static func table() -> String:
	var out := PackedStringArray()
	out.append("## P07-T19 A1 · E1 眼力两手分支表")
	out.append("")
	var seeds := {}
	for w in R.ENEMIES:
		seeds[w] = R.find_seed(w)
	out.append("样本种子（L2-15 `find_seed`）：E1 `%d`，E2 `%d`，E3 `%d`。初始机会 3，开眼力，无踩点、洞察、暗记。" % [seeds["E1"], seeds["E2"], seeds["E3"]])
	out.append("")
	out.append("| # | 第 1 手给 | 拿 | 第 2 手给 | 拿 | 剩余机会 | 战后战利品 | 判定 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
	var i := 0
	for b in T.branches("E1"):
		i += 1
		out.append("| %d | %s | %s | %s | %s | %d | %s | %s |" % [i, _names(b["offers"][0]), _names([b["picks"][0]]), _names(b["offers"][1]),
			_names([b["picks"][1]]), int(b["left"]), _names(b["won"]), ("达成" if bool(b["ok"]) else "未达成（%s）" % ", ".join(b["gaps"]))])
	out.append("")
	out.append("## 对照（同条件，各自新副本）")
	out.append("")
	out.append("| 路线 | 步骤 | 付费 | 保留 | 丢掉 | 战后战利品 | 判定 | 一级提示 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
	var routes := [
		["原样直接获胜", "E1", [["finish"]]],
		["两把剑（达成）", "E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["finish"]]],
		["拿到伤药后再取剑", "E1", [["steal"], ["pick", 13], ["steal"], ["pick", 11], ["finish"]]],
		["只拿一件就结算", "E1", [["steal"], ["pick", 11], ["finish"]]],
		["取两件后丢一件", "E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["drop", 12], ["finish"]]],
		["第三手失手转迎战", "E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["steal"], ["finish"]]],
		["E3 查空后获胜", "E3", [["steal"], ["finish"]]],
	]
	for r in routes:
		var t := T.route(String(r[1]), r[2])
		var steps: Array = (r[2] as Array).map(func(s): return " ".join((s as Array).map(func(x): return str(x))))
		out.append("| %s | %s | %d | %d | %d | %s | %s | %s |" % [r[0], " → ".join(steps), int(t.verdict["paid"]), int(t.verdict["kept"]),
			int(t.verdict["dropped"]), _names(t.practice.won_loot.map(func(x): return int(x["uid"])), String(r[1])), _verdict(t),
			"；".join(T.hint_lines(t.verdict)) if not bool(t.verdict["ok"]) else "—"])
	out.append("")
	out.append("## 判题事件（达成路线）")
	out.append("")
	var good := T.route("E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["finish"]])
	for line in good.practice.log_lines:
		out.append("- `%s`" % JSON.stringify(line))
	for row in good.verdict["rows"]:
		out.append("- %s：%s" % [_names([row["uid"]]), T.row_text(row)])
	return "\n".join(out)


#region replay
func _window(opts: Dictionary) -> void:
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
	_narrow = opts.has("narrow")
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1280, 1000) if _narrow else Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = L.user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07TrialTheftWindow.open(_host)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


func _mute(quiet: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not quiet)


func tick(_delta: float) -> bool:
	if _host == null:
		return false
	if not _opened:
		_opened = true
		_open()
		return false
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= ROUTE.size():
			_end()
			return true
		_do(_i)
		if _shot == "" or String(ROUTE[_i][0]) == "back":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < ROUTE.size():
		var path := "%s/p07_t19_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, String(ROUTE[_i][0])]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), L.user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", ROUTE.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


static func _press(b: Button) -> bool:
	if b == null or not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


func _do(i: int) -> void:
	var step := String(ROUTE[i][0])
	print("%02d %s · %s" % [i + 1, step, String(ROUTE[i][1])])
	var trial_ := _w.trial
	match step:
		"open":
			_expect("goal folded, steal key focused", not _w.goal_open and _w.steal_key.has_focus())
		"goal":
			_expect("goal unfolded", _press(_w.goal_key) and _w.list_text().contains(T.text("goal", W.lang())))
		"steal":
			_expect("a steal landed", _press(_w.steal_key) and not trial_.offer().is_empty())
		"pick11":
			_expect("#11 taken, 2 left", _press(_w.offer_keys.get(trial_.key_of(11))) and trial_.practice.left == 2)
		"pick12":
			_expect("#12 taken, 1 left", _press(_w.offer_keys.get(trial_.key_of(12))) and trial_.practice.left == 1)
		"win":
			_expect("settled", _press(_w.win_key) and trial_.settled())
			if trial_.enemy == "E1":
				_expect("E1: done", bool(trial_.verdict["ok"]))
			else:
				_expect("E3: the loot intact", trial_.practice.won_loot.size() == 3)
		"retry":
			_expect("retry: no verdict, 3 left", _press(_w.retry_key) and not trial_.settled() and trial_.practice.left == 3)
		"one":
			_expect("one take then the win: not yet", _press(_w.steal_key) and _press(_w.offer_keys.get(trial_.key_of(11))) and _press(_w.win_key)
				and not bool(trial_.verdict["ok"]))
		"hint":
			var lv := trial_.hint_level
			_expect("hint level %d" % (lv + 1), _press(_w.hint_key) and trial_.hint_level == lv + 1)
		"e3":
			_expect("E3: empty, nothing paid", _press(_w.sample_keys["E3"]) and _press(_w.steal_key) and _w.trial.practice.left == 3)
		"back":
			var ev := InputEventAction.new()
			ev.action = "ui_cancel"
			ev.pressed = true
			_w.call("_input", ev)
			_expect("closed by the pad's back", _w.is_closed())
#endregion
