## P07-T25 trial "get the dodge back before the attack" (nothing is saved, no real fight, no real run):
##     godot --path . --script res://tools/p07/p07_trial_restack.gd                  <- open the trial, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_trial_restack.gd -- --table
##                                                                             <- A1/A2: every sample on both choices, event receipts and state differences (markdown)
##     godot --headless --path . --script res://tools/p07/p07_trial_restack.gd -- --replay [--lang=zh|en]
##                                                                             <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_restack.gd -- --replay --shot=<dir> [--lang=zh|en] [--narrow]
##                                                                             <- same replay, one screenshot per step (narrow: 1280x1000)
## Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Exit 0 = the tables were written (or the replay matched) and the item uid counter, the global random stream and
## every file under user:// (logs and caches left out) are as before.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_restack.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const W := preload("res://ui/game/p07_trial_restack_window.gd")

const SEED := 20261222
## [step, what is expected afterwards]
const ROUTE: Array = [
	["open", "first wave played, no choice, focus on wait"], ["goal", "goal unfolded"], ["now", "attack now chosen"], ["next", "39 played"],
	["all", "not yet"], ["hint", "first hint"], ["hint", "second hint"], ["undo", "back to the snapshot after 1.5 s"],
	["wait", "wait chosen"], ["all", "done"], ["resend", "same receipt"], ["variant", "4.0 s as a call: no second refill"],
	["hide", "free practice"], ["four", "four refills in a row"], ["back", "closed by the pad's back"],
]

var _shot := ""
var _replay := false
var _lang := "zh"
var _tier := "medium"
var _narrow := false
var _host: Control = null
var _w: P07TrialRestackWindow = null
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
	out.append("## P07-T25 事件表与状态差异")
	out.append("")
	out.append("固定输入：时刻为十分之一秒，取样固定在事件上（1.5 秒取 0，5.1 秒取 20，样本「最后取样 9」取 9），来袭若命中实损 6。实际运算：每条事件逐笔调 L2-17 `mine` / `foe`，概率由 `chance` 读。")
	for which in T.SAMPLES:
		var routes := [T.ROUTE_WAIT] if which == "four" else [T.ROUTE_NOW, T.ROUTE_WAIT]
		for r in routes:
			var x := T.open(which)
			x.choose(r)
			x.run_all()
			out.append("")
			out.append("### %s · %s%s" % [T.text("s_" + which), T.text(r), "（只作对照）" if x.compare_only() else ""])
			out.append("")
			out.append("| 编号 | 事件 | 实付 · 归属 | 计数 | 触发 | 冷却到 | 层数 | 概率 · 取样 · 结果 · 损失 |")
			out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
			for rc in x.receipts:
				var ev: Dictionary = rc["ev"]
				var res: Dictionary = rc["res"]
				if String(ev["side"]) == "me":
					out.append("| `%s` | %s | %s · %s | %s | %s | %s | %d→%d | — |" % [ev["id"], T.event_line(ev), "实付" if bool(ev["paid"]) else "未付", ev["kind"],
						("是 3/3" if bool(res["rat_fired"]) else "是 %d/3" % int(rc["count"])) if bool(res["counted"]) else "否", "是" if bool(res["rat_fired"]) else "—", T.sec(int(rc["cool"])) if int(rc["cool"]) >= 0 else "—",
						int(res["layers_before"]), int(res["layers_after"])])
				else:
					out.append("| `%s` | %s | 敌方 | — | — | %s | %d→%d | %d%% · %d · %s · %d |" % [ev["id"], T.event_line(ev), T.sec(int(rc["cool"])) if int(rc["cool"]) >= 0 else "—",
						int(res["layers_before"]), int(res["layers_after"]), int(res["pct"]), int(res["roll"]), D.text(String(res["src"])), int(res["loss"])])
			var v: Dictionary = x.verdict
			out.append("")
			out.append("- 判定：%s；补层 %s；最后 %d 层；缺口 %s；一级提示：%s" % ["对照" if bool(v["compare"]) else ("达成" if bool(v["ok"]) else "未达成"), JSON.stringify(v["fired"]),
				int(v["layers"]), JSON.stringify(v["gaps"]), "；".join(T.hint_lines(v)) if not bool(v["ok"]) and not bool(v["compare"]) else "—"])
	out.append("")
	out.append("### 4.0 秒那一击换出手（等 0.1 秒）")
	out.append("")
	out.append("| 出手 | 4.0 秒计数 | 补层 | 判定 |")
	out.append("| --- | --- | --- | --- |")
	for v2 in T.VARIANTS:
		var y := T.open("base")
		y.choose(T.ROUTE_WAIT)
		y.set_variant(v2)
		y.run_all()
		out.append("| %s | %s | %s | %s |" % [T.text("v_" + v2), "是" if bool(y.receipts[4]["res"]["counted"]) else "否", JSON.stringify(y.verdict["fired"]), "达成" if bool(y.verdict["ok"]) else "未达成"])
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
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07TrialRestackWindow.open(_host)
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
		var path := "%s/p07_t25_%s_%s%s_%02d_%s.png" % [_shot, _lang, _tier, "_narrow" if _narrow else "", _i + 1, String(ROUTE[_i][0])]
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
			_expect("first wave played, focus on wait", tr_.cursor == 4 and tr_.route == "" and _w.plan_keys[T.ROUTE_WAIT].has_focus())
		"goal":
			_expect("goal unfolded", _press(_w.goal_key) and _w.list_text().contains(T.text("goal", W.lang())))
		"now", "wait":
			_expect("%s chosen" % step, _press(_w.plan_keys[step]) and tr_.route == step)
		"next":
			_expect("one attack played", _press(_w.next_key) and tr_.cursor == 5)
		"all":
			_expect("all played", _press(_w.all_key) and tr_.done())
			_expect("wait done / now not yet", bool(tr_.verdict["ok"]) == (tr_.route == T.ROUTE_WAIT))
		"hint":
			var lv := tr_.hint_level
			_expect("hint level %d" % (lv + 1), _press(_w.hint_key) and tr_.hint_level == lv + 1)
		"undo":
			_expect("undo the choice", _press(_w.undo_key) and tr_.route == "" and tr_.cursor == 4)
		"resend":
			var lost: int = tr_.state["lost"]
			_expect("same receipt, nothing changes", _press(_w.resend_key) and int(tr_.state["lost"]) == lost and _w.message == W.tx("m_replay"))
		"variant":
			_press(_w.retry_key)
			for _k in 3:
				_press(_w.variant_key)
			_expect("4.0 s as a call: one refill only", tr_.variant == D.M_CALL and _press(_w.all_key) and (tr_.verdict["fired"] as Array).size() == 1)
		"hide":
			_expect("goal hidden: free practice", _press(_w.hide_key) and not tr_.goal_shown and _w.hint_key == null)
		"four":
			_press(_w.hide_key)
			for _k in 4:
				_press(_w.sample_key)
			_expect("four refills in a row", tr_.sample == "four" and _press(_w.all_key) and (tr_.verdict["fired"] as Array).size() == 4)
		"back":
			var ev := InputEventAction.new()
			ev.action = "ui_cancel"
			ev.pressed = true
			_w.call("_input", ev)
			_expect("closed by the pad's back", _w.is_closed())
#endregion
