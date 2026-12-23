## P07-T22 trial "which two attacks set off the sure dodge" (nothing is saved, no real fight, no real run):
##     godot --path . --script res://tools/p07/p07_trial_dodge.gd                  <- open the trial, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_dodge.gd -- --table
##                                                                             <- A1/A2: every sample on both plans, receipts and differences (markdown)
##     godot --headless --path . --script res://tools/p07/p07_trial_dodge.gd -- --replay [--lang=zh|en]
##                                                                             <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_dodge.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                             <- same replay, one screenshot per step (narrow: 1280x1000)
## Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Exit 0 = the tables were written (or the replay matched) and the item uid counter, the global random stream and
## every file under user:// (logs and caches left out) are as before.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_dodge.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const W := preload("res://ui/game/p07_trial_dodge_window.gd")

const SEED := 20261222
## [step, what is expected afterwards]
const ROUTE: Array = [
	["open", "goal folded, no plan"], ["goal", "goal unfolded"], ["guess", "B and D guessed"], ["feint", "feint chosen"],
	["next", "A revealed"], ["next", "B revealed: sure dodge"], ["resend", "B again: same receipt"], ["all", "done"],
	["plain", "plain fight chosen"], ["all", "not yet"], ["hint", "first hint"], ["hint", "second hint"],
	["sample_split", "split B revealed: comparison"], ["sample_low", "6/10: 2 short"], ["back", "closed by the pad's back"],
]

var _shot := ""
var _replay := false
var _lang := "zh"
var _tier := "medium"
var _narrow := false
var _host: Control = null
var _w: P07TrialDodgeWindow = null
var _opened := false
var _frames := 0
var _i := 0
var _bad := 0
var _uid0 := 0
var _rand0 := 0
var _files0 := {}


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		out[dir.path_join(f)] = FileAccess.get_md5(dir.path_join(f))
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		_window(opts)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func table() -> String:
	var out := PackedStringArray()
	out.append("## P07-T22 逐步回执")
	out.append("")
	out.append("安德烈乌斯 01S4、借势 1 份、开场 1 层、耐力 4/10，无躲藏、识破、补层。损失为原防御后的输入，三段合成一次出手；可闪事件的取样固定在事件上（原题 99），必闪与跳过的事件不掷。")
	for which in T.SAMPLES:
		out.append("")
		out.append("### %s%s" % [T.text("s_" + which), "（只作对照）" if which in T.COMPARE_ONLY else ""])
		out.append("")
		out.append("| 事件 | 类型 · 段 · 输入损失 · 取样 | 普通开战 | 假退 |")
		out.append("| --- | --- | --- | --- |")
		var p := T.open(which)
		p.choose(T.PLAN_PLAIN)
		p.run_all()
		var f := T.open(which)
		f.choose(T.PLAN_FEINT)
		f.run_all()
		for i in f.receipts.size():
			var ev: Dictionary = f.events[i]
			out.append("| %s `%s` | %s · %d · %d · %s | %s | %s |" % [ev["name"], ev["id"], ev["kind"], int(ev["segments"]), int(ev["loss"]), str(ev["roll"]) if int(ev["roll"]) >= 0 else "—",
				_cell(p.receipts[i]["mine"]), _cell(f.receipts[i]["mine"])])
		out.append("")
		for pair in [["普通开战", p], ["假退", f]]:
			var v: Dictionary = pair[1].verdict
			out.append("- %s：%s；扣 %d，实回 %d，剩 %d 层、必闪 %d；缺口 %s；一级提示：%s" % [pair[0], "对照" if bool(v["compare"]) else ("达成" if bool(v["ok"]) else "未达成"),
				int(v["lost"]), int(v["regain"]), int(v["layers"]), int(v["sure_left"]), JSON.stringify(v["gaps"]), "；".join(T.hint_lines(v)) if not bool(v["ok"]) else "—"])
		out.append("- 差集（假退对普通开战）：%s" % JSON.stringify(f.verdict["diff"]))
	return "\n".join(out)


static func _cell(r: Dictionary) -> String:
	var roll := " 取样 %d/%d%%" % [int(r["roll"]), int(r["pct"])] if int(r["roll"]) >= 0 else ""
	return "%s%s，扣 %d，+%d 耐力，层 %d→%d，必闪 %d→%d" % [D.text(String(r["src"])), roll, int(r["loss"]), int(r["stamina"]), int(r["layers_before"]),
		int(r["layers_after"]), int(r["sure_before"]), int(r["sure_after"])]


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
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07TrialDodgeWindow.open(_host)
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
		var path := "%s/p07_t22_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, String(ROUTE[_i][0])]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", ROUTE.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


static func _press(b: Variant) -> bool:
	if b == null or not is_instance_valid(b) or (b as Button).disabled:
		return false
	(b as Button).pressed.emit()
	return true


func _do(i: int) -> void:
	var step := String(ROUTE[i][0])
	print("%02d %s · %s" % [i + 1, step, String(ROUTE[i][1])])
	var tr_ := _w.trial
	match step:
		"open":
			_expect("goal folded, no plan, the feint key focused", not _w.goal_open and tr_.plan == "" and _w.plan_keys[T.PLAN_FEINT].has_focus())
		"goal":
			_expect("goal unfolded", _press(_w.goal_key) and _w.list_text().contains(T.text("goal", W.lang())))
		"guess":
			_expect("B and D guessed", _press(_w.guess_keys["B"]) and _press(_w.guess_keys["D"]) and tr_.guess == ["B", "D"])
		"feint":
			_expect("feint chosen", _press(_w.plan_keys[T.PLAN_FEINT]) and tr_.plan == T.PLAN_FEINT)
		"plain":
			_expect("plain fight chosen, old verdict gone", _press(_w.plan_keys[T.PLAN_PLAIN]) and tr_.verdict.is_empty())
		"next":
			var c := tr_.cursor
			_expect("one more revealed", _press(_w.next_key) and tr_.cursor == c + 1)
		"resend":
			var st: int = tr_.mine["stamina"]
			_expect("same receipt, nothing twice", _press(_w.resend_key) and int(tr_.mine["stamina"]) == st and _w.message == W.tx("m_replay"))
		"all":
			_expect("all revealed", _press(_w.all_key) and tr_.done())
			_expect("feint done / plain not yet", bool(tr_.verdict["ok"]) == (tr_.plan == T.PLAN_FEINT))
		"hint":
			var lv := tr_.hint_level
			_expect("hint level %d" % (lv + 1), _press(_w.hint_key) and tr_.hint_level == lv + 1)
		"sample_split":
			for _k in 3:
				_press(_w.sample_key)
			_expect("split B, comparison only", tr_.sample == "split_b" and _press(_w.plan_keys[T.PLAN_FEINT]) and _press(_w.all_key) and bool(tr_.verdict["compare"]))
		"sample_low":
			for _k in 3:
				_press(_w.sample_key)
			_expect("6/10: 2 short", tr_.sample == "low_stamina" and _press(_w.plan_keys[T.PLAN_FEINT]) and _press(_w.all_key) and int(tr_.verdict["short"]) == 2)
			_press(_w.hint_key)
		"back":
			var ev := InputEventAction.new()
			ev.action = "ui_cancel"
			ev.pressed = true
			_w.call("_input", ev)
			_expect("closed by the pad's back", _w.is_closed())
#endregion
