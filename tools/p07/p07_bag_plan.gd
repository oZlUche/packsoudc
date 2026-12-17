## MOD-02 the bag's plan for the Sun's carry and the Hunt's split (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_bag_plan.gd                  <- open the panel, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_bag_plan.gd -- --replay [--lang=zh|en]
##                                                                               <- auto replay through the panel, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_bag_plan.gd -- --replay --shot=<dir> [--lang=zh|en] [--size=1280x1000]
##                                                                               <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_bag_plan.gd -- --table
##                                                                               <- A1's table (markdown) on stdout
## Every row resolves the constructed trip's fights ([P07BagPlanPractice]) with one bag intent through [P07BagPlan].
## Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = the table was written / every replay step matched, and
## the item uid counter, the global random stream and every file under user:// (logs and caches left out) are as
## before; the replay also checks the opener gets its focus back.
extends CliTool

const B := preload("res://core/run/p07/p07_bag_plan.gd")
const R := preload("res://core/run/p07/p07_bag_plan_practice.gd")

const W := preload("res://ui/game/p07_bag_plan_window.gd")

const SEED := 20261228
const S1 := R.UID_FIRST + 1
const S2 := R.UID_FIRST + 2
const STEPS: Array[String] = ["start", "choose_kb", "meet1", "start1", "meet2", "change", "start2", "meet3", "start3",
	"retry", "swap", "undo", "hunt", "marks", "hunt_meet1", "hunt_start1", "hunt_meet2", "hunt_change", "alt", "hunt_start2",
	"save", "close", "reopen", "pad_back"]

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _size := Vector2i(1600, 900)
var _replay := false
var _w: P07BagPlanWindow = null
var _opened := false
var _host: Control = null
var _opener: Button = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}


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
	UiText.lang = "zh"
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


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


static func _cell(row: Dictionary) -> String:
	return "%s（%s）" % [B.line(row), B.text(String(row["source"]))]


static func table() -> String:
	var out: Array[String] = []
	var cases := [
		["日神 · 不指定", R.SUN, func(s): return s],
		["日神 · 指定第二把短剑", R.SUN, func(s): return R.want_sun(s, R.UID_FIRST + 2)["state"]],
		["日神 · 指定弩", R.SUN, func(s): return R.want_sun(s, R.UID_FIRST + 3)["state"]],
		["狩猎 · 不指定", R.HUNT, func(s): return s],
		["狩猎 · 副目标偏好 节奏 > 恢复", R.HUNT, func(s): return R.toggle_mark(R.toggle_mark(s, "tempo", true)["state"], "regen", true)["state"]],
		["狩猎 · 主目标偏好 恢复，副目标 护甲", R.HUNT, func(s): return R.toggle_mark(R.toggle_mark(s, "regen", false)["state"], "armor", true)["state"]],
	]
	out.append("| 预设 | 未遇敌 | 第 1 场 | 第 2 场 | 第 3 场 |")
	out.append("|---|---|---|---|---|")
	for c in cases:
		var s: Dictionary = (c[2] as Callable).call(R.fresh(String(c[1])))
		var cells: Array[String] = [_cell(B.row_of(R.resolved(s), String(c[1])))]
		for _k in R.FIGHTS.size():
			s = R.meet(s)["state"]
			cells.append(_cell(B.row_of(R.resolved(s), String(c[1]))))
			s = R.start(s)["state"]
		out.append("| %s | %s |" % [c[0], " | ".join(cells)])
	out.append("\n每场只需一次确认开战，额外必点 0；所有行花费 0。")
	return "\n".join(out)


#region window and replay
func _window(opts: Dictionary) -> void:
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var wh := String(opts.get("size", "")).split("x")
	if wh.size() == 2 and wh[0].is_valid_int() and wh[1].is_valid_int():
		_size = Vector2i(int(wh[0]), int(wh[1]))
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = _size
	if _size != Vector2i(1600, 900):
		_tier += "_%dx%d" % [_size.x, _size.y]
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	_opener = Button.new()
	_opener.text = "MOD-02"
	_opener.focus_mode = Control.FOCUS_ALL
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_opener.grab_focus()
	_w = P07BagPlanWindow.open(_host)
	_fit()
	_expect("window has a real size before any key (%s, %s), its transform is invertible" % [_w.size, _w.get_final_transform()], _keys_ok())
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if not _opened:
		_opened = true
		root.size = _size
		_uid0 = ItemInstance._next_uid
		_files0 = user_files()
		if _replay:
			_mute(true)
		seed(SEED)
		_rand0 = randi()
		seed(SEED)
		_open()
		return false
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= STEPS.size():
			_end()
			return true
		_do(STEPS[_i])
		if _shot == "" or STEPS[_i] == "pad_back":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/mod02_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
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


func _press(nm: String) -> void:
	var b := _w.find_key(nm)
	if b != null and is_instance_valid(b) and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen and enabled" % nm, false)


## QA-Trial-Viewport MOD-02 (local copy of the shared rule, 推进/验证方式.md#window-input): under --headless the
## engine leaves a popup_centered sub-window at 1x1, so the scaled content transform is singular and push_input
## reports det == 0. Only headless and only a degenerate window gets the size open() asked for; a real size is kept.
func _fit() -> void:
	if _keys_ok() or DisplayServer.get_name() != "headless":
		return
	var avail := Vector2(_host.get_viewport().get_visible_rect().size)
	var d := Vector2(W.DESIGN)
	_w.size = Vector2i(d * minf(1.0, minf(avail.x / d.x, avail.y / d.y) * 0.94))
	_w.position = Vector2i((avail - Vector2(_w.size)) * 0.5)


## Keys only go in through a real-sized window with an invertible transform
func _keys_ok() -> bool:
	return _w.size.x > 1 and _w.size.y > 1 and _w.get_final_transform().determinant() != 0.0


func _key(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		_w.push_input(ev)


func _focus_name() -> String:
	var f := _w.gui_get_focus_owner()
	return String(f.get_meta("key", "")) if f != null and f.has_meta("key") else ""


func _row(a: String) -> Dictionary:
	return B.row_of(R.resolved(_w.state), a)


func _last(a: String) -> Dictionary:
	var log_: Array = _w.state["log"]
	return B.row_of(log_[log_.size() - 1]["rows"], a) if not log_.is_empty() else {}


func _print_right() -> void:
	for line in _w.report_text().split("\n"):
		print("     ", line)


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_expect("opens on the Sun, nothing chosen, no foe yet: the plan is only kept", _w.state == R.fresh()
				and _row(B.SUN)["why"] == B.W_NO_BATTLE and _focus_name() == "meet")
		"choose_kb":
			_w.find_key("choose:%d" % S2).grab_focus()
			_key("ui_accept")
			_expect("sword #2 chosen by the keyboard, focus kept", int(_w.state["intents"]["sun"]["uid"]) == S2 and _focus_name() == "choose:%d" % S2)
		"meet1":
			_press("meet")
			_expect("fight 1: the bag's sword #2", _row(B.SUN)["use"] and _row(B.SUN)["source"] == B.SRC_BAG and _focus_name() == "start")
		"start1":
			_press("start")
			_expect("started with one confirm, locked from the bag", _last(B.SUN)["source"] == B.SRC_BAG and int(_w.state["log"][0]["clicks"]) == 1)
		"meet2":
			_press("meet")
			_expect("fight 2: the same plan again, nothing to set", _row(B.SUN)["source"] == B.SRC_BAG)
		"change":
			_press("use:%d" % S1)
			_expect("this fight only: sword #1", int(_row(B.SUN)["value"]["uid"]) == S1 and _row(B.SUN)["source"] == B.SRC_OVERRIDE)
		"start2":
			_press("start")
			_expect("fight 2 locked with the change; the change is gone after", _last(B.SUN)["source"] == B.SRC_OVERRIDE and _w.state["override"] == {})
		"meet3":
			_press("meet")
			_print_right()
			_expect("fight 3: the night never comes, the original rule, said why", not _row(B.SUN)["use"] and _row(B.SUN)["why"] == "always_day")
		"start3":
			_press("start")
			_expect("fight 3 starts straight away; three fights done, three confirms", (_w.state["log"] as Array).size() == 3
				and _w.find_key("meet") == null and _w.list_text().contains(W.tx("g_fight_done")))
		"retry":
			_w.reset()
			_expect("retry: a fresh bag and trip", _w.state == R.fresh())
		"swap":
			_press("choose:%d" % S2)
			_press("swap:%d" % S2)
			_press("meet")
			_expect("swapped for a same-named sword: not used, said why", not _row(B.SUN)["use"] and _row(B.SUN)["why"] == B.W_GONE)
		"undo":
			_press("start")
			_press("choose:%d" % S1)
			_press("clear")
			_press("undo")
			_expect("cleared then undone: sword #1 again", int(_w.state["intents"]["sun"]["uid"]) == S1)
		"hunt":
			_press("faith:hunt")
			_expect("faith changed: the Sun's plan kept, not used", _row(B.SUN)["why"] == B.W_LOCKED and int(_w.state["intents"]["sun"]["uid"]) == S1)
		"marks":
			_w.reset()
			_press("faith:hunt")
			_press("main:regen")
			_press("second:armor")
			_press("second:tempo")
			_expect("main regen; seconds armor then tempo", _w.state["intents"]["hunt"] == {"mains": ["regen"], "seconds": ["armor", "tempo"]})
		"hunt_meet1":
			_press("meet")
			_expect("fight 1: regen first, armor second", _row(B.HUNT)["value"] == {"main": "regen", "second": "armor"})
		"hunt_start1":
			_press("start")
		"hunt_meet2":
			_press("meet")
			_expect("fight 2: the golem has no regen: the original rule", _row(B.HUNT)["why"] == B.W_NO_MARK)
		"hunt_change":
			_press("split:armor:tempo")
			_expect("this fight: armor, then tempo", _row(B.HUNT)["value"] == {"main": "armor", "second": "tempo"})
		"alt":
			_press("alt")
			_print_right()
			_expect("another foe here: the change no longer counts; regen then tempo from the bag", _row(B.HUNT)["value"] == {"main": "regen", "second": "tempo"}
				and _row(B.HUNT)["source"] == B.SRC_BAG)
		"hunt_start2":
			_press("start")
			_expect("locked from the bag", _last(B.HUNT)["source"] == B.SRC_BAG)
		"save":
			var before: Dictionary = _w.state.duplicate(true)
			_press("save")
			_expect("saved and read back: nothing changes", _w.state == before)
		"close":
			if _w != null and not _w.is_closed():
				_w.close_window()
				_expect("closed: the opener has its focus back", _opener.has_focus())
		"reopen":
			_open()
			_expect("reopened: a fresh start", _w.state == R.fresh() and _w.refused == "")
		"pad_back":
			_key("ui_cancel")
			_expect("the pad's back closes it; the opener has its focus back", _w.is_closed() and _opener.has_focus())
#endregion
