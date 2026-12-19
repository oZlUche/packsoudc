## MOD-576：自然同帧样例那一步的真实引擎帧。先按 tests/ui/test_mod_576_arrival_level.gd 的搜索找到样例（章节、种子、完整路径），
## 再分四趟重走：走一步的动画 开 / 关 × 收尾 点第一张牌 / Esc。最后一步用鼠标真点地图上的点（引擎输入），之后每帧记：
## 界面压没压着、选牌开没开、是不是为这一步弹的、叠层、棋子站没站定、这一屏开了几次、焦点、鼠标下面是谁；点牌也是真鼠标，Esc 是真按键。
## 界面看完回地图那一下直接调流程（标在表里）；收起后从经验值管重开也是直接调（标在表里）。
##
##     godot --headless --path . --script res://tools/mod_576_arrival_frames.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/ui/test_mod_576_arrival_level.gd")
const Q := preload("res://core/run/mod_576/mod576_arrival_trace.gd")
## [动画开, 收尾, 讲解看过]：前四趟是老玩家，最后一趟是第一次玩（地图讲解还没看）
const PLAN := [[true, "choose", true], [true, "esc", true], [false, "choose", true], [false, "esc", true], [true, "choose", false]]
const WAIT_MAX := 240

var _frames := 0
var _sample := {}
var _search := {}
var _plan_i := -1
var _game = null
var _flow: GameFlow = null
var _map = null
var _counts := {}
var _log: Array[Dictionary] = []
var _f0 := 0
var _phase := ""
var _wait := 0
var _notes: Array[String] = []
var _results: Array[Dictionary] = []
var _screen := -1
var _clicks := 0


func run() -> void:
	pass


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_search = T.search(root)
		_sample = _search["found"]
		if _sample.is_empty():
			_write()
			return true
		_next_plan()
	elif _frames > 2 and _plan_i < PLAN.size() and _game != null:
		_step_plan()
	return _frames > 2 and (_sample.is_empty() or _plan_i >= PLAN.size())


func _next_plan() -> void:
	_plan_i += 1
	if _plan_i >= PLAN.size():
		GameDirector.fades_allowed = false
		_write()
		return
	var got := T.open(root, false, bool(PLAN[_plan_i][2]))
	_game = got[0]
	_flow = got[1]
	_map = T.replay_to_last(_game, _flow, _sample)
	var fades: bool = PLAN[_plan_i][0]
	GameDirector.fades_allowed = fades
	_flow.settings.ui_fades = fades
	_flow.settings.leave_ground_warn = false     # 设置里关掉「地上还有东西」的提醒：点一下就走
	_counts = T.count_screens(_flow)
	_log = []
	_notes = []
	_clicks = 0
	_f0 = _frames
	_phase = "click_node"
	_wait = 0
	var path: Array = _sample["path"]
	_screen = -1
	_mouse_to(_node_pos(int(path[path.size() - 1])))


func _node_pos(id: int) -> Vector2:
	var view = _map._view
	return view.get_global_transform_with_canvas() * view.to_screen(view.positions()[id])


func _ctl_pos(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


## 画布坐标 → 窗口坐标，发给引擎
func _send(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		var m := ev as InputEventMouse
		m.position = root.get_final_transform() * m.position
		m.global_position = m.position
	Input.parse_input_event(ev)


func _mouse_to(p: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = p
	_send(mv)


func _mouse_button(p: Vector2, down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = down
	b.position = p
	_send(b)


func _key_esc(down: bool) -> void:
	var k := InputEventKey.new()
	k.keycode = KEY_ESCAPE
	k.physical_keycode = KEY_ESCAPE
	k.pressed = down
	Input.parse_input_event(k)


func _snap() -> Dictionary:
	var held: Array = _game.held_screen()
	var pick: bool = _map._level_pick != null
	var focus: Control = _game.get_viewport().gui_get_focus_owner()
	var hover: Control = _game.get_viewport().gui_get_hovered_control()
	if _screen < 0 and GameFlow.is_overlay(_flow.screen):
		_screen = _flow.screen
	var lv := LevelModule.of(_flow.run)
	return {"f": _frames - _f0, "phase": _phase, "held": held.size() == 2, "pick": pick, "arrival": pick and _map._level_pick == _map._arrival_pick,
		"overlay": T.overlay_name(_game), "settling": _map._view.settling(), "shows": int(_counts.get(_screen, 0)) if _screen >= 0 else 0,
		"screen": T.screen_name(_flow.screen), "pending": lv.pending() if lv != null else -1, "focus": _short(focus), "hover": _short(hover)}


func _short(c: Control) -> String:
	if c == null:
		return ""
	var p := String(c.get_path())
	var parts := p.split("/")
	return "/".join(parts.slice(maxi(0, parts.size() - 3)))


func _step_plan() -> void:
	var s := _snap()
	_log.append(s)
	var path: Array = _sample["path"]
	var to := int(path[path.size() - 1])
	var rel := _frames - _f0
	match _phase:
		"click_node":
			if rel == 1:
				_mouse_button(_node_pos(to), true)
			elif rel == 2:
				_mouse_button(_node_pos(to), false)
			elif rel >= 4:
				if _flow.run.travel.current_id != to:
					_notes.append("鼠标没点动（鼠标下是 %s），改用 map.step 走这一步（不是玩家输入）" % s["hover"])
					_map.step(to)
				_phase = "wait_pick"
				_wait = 0
		"wait_pick":
			_wait += 1
			if (s["pick"] and not s["settling"] and _wait >= 6) or _wait > WAIT_MAX:
				_phase = "act"
				_wait = 0
		"act":
			_wait += 1
			var mode: String = PLAN[_plan_i][1]
			if mode == "esc":
				if _wait == 1:
					_key_esc(true)
				elif _wait == 2:
					_key_esc(false)
				elif _wait >= 20:
					_phase = "back"
					_wait = 0
			else:
				if not _click_card():
					if _wait >= 20:
						_phase = "back"
						_wait = 0
		"back":
			_wait += 1
			if _wait == 1 and GameFlow.is_overlay(_flow.screen) and _game.held_screen().is_empty():
				_notes.append("界面按玩家常见选择看完（直接调流程，第 %d 帧）" % rel)
				T.settle(_flow)
			elif _wait == 10:
				if _map._level_pick == null and LevelModule.of(_flow.run).pending() > 0:
					_notes.append("经验值管重开（直接调 show_level_pick，第 %d 帧）" % rel)
					_map.show_level_pick()
				_phase = "reopen"
				_wait = 0
				_clicks = 0
			elif _wait > WAIT_MAX:
				_phase = "reopen"
				_wait = 0
				_clicks = 0
		"reopen":
			_wait += 1
			if not _click_card() and _wait >= 20:
				_finish_plan()


## 选牌开着就用真鼠标点第一张（移过去、按下、松开，各一帧）；返回这一帧还在点
func _click_card() -> bool:
	var panel = _map._level_pick_panel
	if panel == null or panel._cards.get_child_count() == 0:
		return false
	var c: Control = panel._cards.get_child(0)
	var k := _clicks % 4
	if k == 0:
		_mouse_to(_ctl_pos(c))
	elif k == 1:
		_mouse_button(_ctl_pos(c), true)
	elif k == 2:
		_mouse_button(_ctl_pos(c), false)
	_clicks += 1
	if _clicks > 40:
		var note := "点第一张牌 10 次没收（鼠标下是 %s）" % _short(_game.get_viewport().gui_get_hovered_control())
		if not _notes.has(note):
			_notes.append(note)
		return false
	return true


func _finish_plan() -> void:
	var j := Q.judge(_log)
	var s := _snap()
	var path: Array = _sample["path"]
	_results.append({"fades": PLAN[_plan_i][0], "mode": PLAN[_plan_i][1], "seen": PLAN[_plan_i][2], "ok": j[0], "bad": j[1], "log": _log.duplicate(), "notes": _notes.duplicate(),
		"end_screen": s["screen"], "end_pending": s["pending"], "shows": s["shows"], "visited": _flow.run.map.get_node(int(path[path.size() - 1])).is_visited()})
	_game.queue_free()
	_game = null
	T.Support.cleanup(T.PREFIX)
	_next_plan()


## 只写变了的帧
static func _rows_of(frames: Array) -> Array[String]:
	var out: Array[String] = []
	var last := ""
	for fr in frames:
		var key := "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [fr["phase"], fr["held"], fr["pick"], fr["arrival"], fr["overlay"] != "", fr["settling"], fr["shows"], fr["screen"], fr["pending"], fr["hover"]]
		if key == last:
			continue
		last = key
		out.append("| %d | %s | %s | %s | %s | %s | %s | %s | %d | %d | %s | %s |" % [fr["f"], fr["phase"], _yn(fr["held"]), _yn(fr["pick"]), _yn(fr["arrival"]),
			fr["overlay"] if fr["overlay"] != "" else "—", _yn(fr["settling"]), fr["screen"], fr["shows"], fr["pending"], fr["focus"] if fr["focus"] != "" else "—", fr["hover"] if fr["hover"] != "" else "—"])
	return out


static func _yn(b: bool) -> String:
	return "是" if b else "—"


func _write() -> void:
	var md: Array[String] = ["## MOD-576 自然升级时选牌与进点界面：真实引擎帧", ""]
	md.append("搜索范围：章节 %s × 种子 1–%d，每局最多 %d 步（往深走：没走过的邻点里环最深、同环编号小；路上界面按玩家常见选择看完，选牌选第一张）。试了 %d 局 %d 步。" % [
		", ".join(T.CHAPTERS.map(func(c): return String(c))), T.SEEDS, T.MAX_STEPS, _search.get("tried", 0), _search.get("steps", 0)])
	if _sample.is_empty():
		md.append("没找到自然同帧样例；最近反例：%s" % [_search.get("nearest", {})])
		_out(md)
		return
	md.append("样例：章节 %s，种子 %d，路径 %s（第 1 个是入口）。开局那次选牌点第一张。" % [_sample["chapter"], _sample["seed"], _sample["path"]])
	md.append_array(["", "### 路线逐步（动画关着走的搜索）", "", "| 步 | 点 | 环 | 类型 | 经验 前→后 | 等级 前→后 | 欠选 前→后 | 这步来源 | 屏 | 分类 | 走完那一刻 |", "|---|---|---|---|---|---|---|---|---|---|---|"])
	var i := 0
	for row in _sample["rows"]:
		i += 1
		var b: Dictionary = row["before"]
		var a: Dictionary = row["after"]
		md.append("| %d | %d→%d | %d | %s | %s→%s | %d→%d | %d→%d | %s | %s | %s | %s |" % [i, row["from"], row["to"], row["tier"], row["type"], b["xp"], a["xp"], b["level"], a["level"],
			b["pending"], a["pending"], row["gained"], T.screen_name(int(row["screen"])), row["class"], row["outcome"]])
	md.append("")
	md.append("欠选「前」是走这一步之前还欠着的（旧选牌：上一步收尾时都选掉了，所以是 0）；「后」多出来的是本步新升。")
	for r in _results:
		md.append_array(["", "### 动画%s · %s · %s" % ["开" if r["fades"] else "关", "点第一张牌" if r["mode"] == "choose" else "Esc", "老玩家（讲解都看过）" if r["seen"] else "第一次玩（讲解没看）"], ""])
		md.append("判定：%s。结束：%s，欠选 %d，这一屏开了 %d 次，点记成走过 %s。" % ["先后对" if r["ok"] else "；".join(r["bad"]), r["end_screen"], r["end_pending"], r["shows"], _yn(r["visited"])])
		if not (r["notes"] as Array).is_empty():
			md.append("注：%s" % "；".join(r["notes"]))
		md.append_array(["", "| 帧 | 阶段 | 压着 | 选牌 | 为这步弹 | 叠层 | 没站定 | 流程屏 | 开了几次 | 欠选 | 焦点 | 鼠标下 |", "|---|---|---|---|---|---|---|---|---|---|---|---|"])
		md.append_array(_rows_of(r["log"]))
	_out(md)


func _out(md: Array[String]) -> void:
	var text := "\n".join(md) + "\n"
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, text):
			return
		print("写好了 %s（%d 趟）" % [out, _results.size()])
	else:
		print(text)
	finish(0)
