## MOD-579：窗口变动时进图布局与第一帧可操作区域，真实窗口逐帧。要有窗口：
##
##     xvfb-run -a -s "-screen 0 2560x1600x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_579_layout_frames.gd -- [--out=路径.md]
##
## 每一趟：先把窗口设成起始尺寸（Window.size，引擎改 OS 窗口并发 size_changed），开游戏、选章节、指定种子出发（出发那一帧记第 0 帧），
## 按计划在某几帧改窗口尺寸；每帧记窗口、根视口、可见画布、地图视图、安全区、缩放、平移、等不等尺寸，鼠标每帧移到第一个出生点上
## （真实输入事件），看地图有没有接到（悬停到那个点）。稳定后逐个出生点探一次鼠标下是谁，再真点第一个出生点，逐个探可走的邻点。
## 改过尺寸的趟和同尺寸固定启动的趟比稳定后的结果。
extends CliTool

const Q := preload("res://core/run/mod_579/mod579_layout_log.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_579"
const SEED := 31
const SETTLE := 240
const SMALL := Vector2i(1280, 720)
const MID := Vector2i(1600, 900)
const BASE := Vector2i(1920, 1200)
## 名字、章节、起始分辨率（设置里的档位）、走一步动画（转场）开不开、{第几帧: 动作}、对照哪一趟。
## 动作：Vector2i = 设置里换档（同设置屏 set_resolution：改 settings.resolution 再 WindowSetup.apply）；
## "f11" = 真按 F11（导演的切全屏）；["win", 尺寸] = 直接设窗口尺寸（游戏自己不会这样，只用来造先宽后高）
const PLAN := [
	["F0 自由 固定 1920×1200 动画开", &"free_mode", BASE, true, {}, ""],
	["F1 自由 固定 1280×720 动画开", &"free_mode", SMALL, true, {}, ""],
	["F2 自由 选出生点前（开局屏预览页）换两次档 →1600×900→1280×720", &"free_mode", BASE, true, {"pre": [MID, SMALL]}, "F1"],
	["F3 自由 转场中换档（出发后第 3 帧 →1280×720）", &"free_mode", BASE, true, {3: SMALL}, "F1"],
	["F4 自由 固定 1280×720 动画关", &"free_mode", SMALL, false, {}, ""],
	["F5 自由 动画关直接进图，第 1 帧换档 →1280×720", &"free_mode", BASE, false, {1: SMALL}, "F4"],
	["F6 自由 动画关，直接设窗口先宽（第 1 帧 1280×1200）后高（第 2 帧 1280×720）", &"free_mode", BASE, false, {1: ["win", Vector2i(1280, 1200)], 2: ["win", SMALL]}, "F4"],
	["F7 自由 进图后按 F11 全屏、再按 F11 回窗口", &"free_mode", BASE, true, {SETTLE - 120: "f11", SETTLE - 60: "f11"}, "F0"],
	["F8 自由 进图稳定后换档 →1280×720", &"free_mode", BASE, true, {SETTLE - 60: SMALL}, "F1"],
	["L0 格阵 固定 1280×720", &"clockwork_hourglass", SMALL, true, {}, ""],
	["L1 格阵 转场中换档（出发后第 3 帧 →1280×720）", &"clockwork_hourglass", BASE, true, {3: SMALL}, "L0"],
	["L2 格阵 选出生点前（开局屏预览页）换两次档 →1600×900→1280×720", &"clockwork_hourglass", BASE, true, {"pre": [MID, SMALL]}, "L0"],
	["L3 格阵 固定 1280×720 动画关", &"clockwork_hourglass", SMALL, false, {}, ""],
	["L4 格阵 动画关直接进图，第 1 帧换档 →1280×720", &"clockwork_hourglass", BASE, false, {1: SMALL}, "L3"],
]


var _frames := 0
var _i := -1
var _phase := ""
var _pf := 0
var _game = null
var _flow: GameFlow = null
var _map = null
var _d := 0
var _log: Array[Dictionary] = []
var _events: Array[String] = []
var _resizes: Array = []
var _target := -1
var _sweep_ids: Array = []
var _sweep_k := 0
var _cur := {}
var _results: Array[Dictionary] = []
var _root_hooked := false


func run() -> void:
	pass


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames < 2:
		return false
	if not _root_hooked:
		_root_hooked = true
		root.size_changed.connect(func(): _events.append("第 %d 帧 根窗口 size_changed：窗口 %s，可见画布 %s" % [_frames - _d, root.size, root.get_visible_rect().size]))
	if _i < 0:
		_next()
	elif _i < PLAN.size():
		_step()
	return _i >= PLAN.size()


func _next() -> void:
	_i += 1
	var only := String(split_args(OS.get_cmdline_user_args())["opts"].get("only", ""))
	while _i < PLAN.size() and only != "" and not String(PLAN[_i][0]).begins_with(only + " "):
		_i += 1
	if _i >= PLAN.size():
		root.size = BASE
		_write()
		return
	_d = _frames + 26     # 出发前的事件按出发那一帧记负数
	_notes_pre = []
	_phase = "prep"
	_pf = 0
	_log = []
	_events = []
	_resizes = []
	_cur = {}
	_map = null


func _open() -> void:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	_game = load(GAME).instantiate()
	_game.save_path = String(p["run"])
	_game.meta_path = String(p["meta"])
	_game.settings_path = String(p["settings"])
	root.add_child(_game)
	_flow = _game.flow
	for gch in _flow.chapters:
		if gch.grants_unlock != &"":
			_flow.meta.grant_unlock(gch.grants_unlock)
		_flow.meta.grant_unlock(StringName("main:" + String(gch.id)))     # 正式主图（格阵）开图
	Support.pass_tutorials(_flow)
	_flow.settings.window_mode = WindowSetup.WINDOWED
	_flow.settings.resolution = PLAN[_i][2]
	WindowSetup.apply(_flow.settings, root)     # 起始档：开局屏上就是这个尺寸（出发前等几帧）
	var dir := DirAccess.open(CoachOverlay.DIR)
	for f in dir.get_files():
		if f.ends_with(".json") and not _flow.meta.coach_seen.has(f.get_basename()):
			_flow.meta.coach_seen.append(f.get_basename())     # 老玩家：讲解层都看过，不挡鼠标
	var fades: bool = PLAN[_i][3]
	GameDirector.fades_allowed = fades
	_flow.settings.ui_fades = fades
	_flow.screen_changed.connect(func(s: int, _p: Dictionary): _events.append("第 %d 帧 流程换屏 %s" % [_frames - _d, GameFlow.Screen.find_key(s)]))


## 开局屏：指定种子、选章节，翻到最后一页（地图预览那页，玩家按「出发」的地方）
func _setup_page() -> void:
	_flow.next_run_seed = SEED
	_flow.new_run()
	var setup = _game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == PLAN[_i][1]:
			setup.choose_chapter(gi)
	setup.show_page(setup.last_page())


var _notes_pre: Array[String] = []


## 开局屏预览页上真点第一面旗（k：0 移过去、1 按下、2 松开）
func _click_flag(k: int) -> void:
	var setup = _game.base()
	var pv = setup._preview
	if pv == null:
		return
	var ids: Array = pv.entry_ids()
	if ids.is_empty():
		return
	ids.sort()
	var at: Vector2 = pv.get_global_transform_with_canvas() * pv.to_view(pv.entry_point(ids[0]))
	_mouse(root.get_final_transform() * at, k)


func _depart() -> void:
	var setup = _game.base()
	_d = _frames
	if not Support.depart(setup):
		_events.append("没出发成")
	elif _flow.run != null:
		_events.append("第 0 帧 出发：章节 %s，种子 %d" % [_flow.run.chapter.id, _flow.run.run_seed])


func _step() -> void:
	_pf += 1
	match _phase:
		"prep":
			if _pf == 3:
				_open()
			elif _pf == 10:
				_setup_page()
			elif _pf == 12 or _pf == 14:
				var pre: Array = (PLAN[_i][4] as Dictionary).get("pre", [])
				var k := 0 if _pf == 12 else 1
				if k < pre.size():
					_act(_pf - 26, pre[k])
			elif _pf >= 18 and _pf <= 20:
				_click_flag(_pf - 18)
			elif _pf == 24:
				var setup = _game.base()
				if setup.spawn_id < 0:
					_notes_pre.append("真点旗没选中（鼠标下 %s），改调 setup.pick_spawn" % _short(root.gui_get_hovered_control()))
					setup.pick_spawn(setup._preview.entry_ids()[0])
			elif _pf == 26:
				_depart()
				_phase = "watch"
		"watch":
			var rel := _frames - _d
			var plan: Dictionary = PLAN[_i][4]
			if plan.has(rel):
				_act(rel, plan[rel])
			_hook_map()
			_log.append(_snap(rel))
			_probe_target()
			if rel >= SETTLE and (_map == null or not is_instance_valid(_map)):
				_cur = {"why": "没见到地图屏（流程屏 %s，底屏 %s）" % [GameFlow.Screen.find_key(_flow.screen), _game.base()]}
				_finish()
				return
			if rel >= SETTLE:
				_cur = _stable()
				_phase = "opening"
				_pf = 0
				_clicks = 0
		"opening":
			# 格阵第一次进图先摊开这张图的规则页：真按 Esc 收起（玩家的做法）
			if _map._rules != null and _pf < 12:
				if _pf % 3 == 1:
					_cur["rules_esc"] = int(_cur.get("rules_esc", 0)) + 1
					for down in [true, false]:
						var k := InputEventKey.new()
						k.keycode = KEY_ESCAPE
						k.physical_keycode = KEY_ESCAPE
						k.pressed = down
						Input.parse_input_event(k)
				return
			# 开局那次选牌盖着整张图：真鼠标点第一张牌，选到不欠
			if _map._level_pick != null and _clicks < 40:
				_click_card()
				return
			_cur["rules_left"] = _map._rules != null
			_cur["opening_clicks"] = _clicks
			_cur["opening_left"] = _map._level_pick != null
			_cur["at"] = _flow.run.travel.current_id
			_cur["picked"] = _flow.run.phase != RunState.Phase.PICK_SPAWN
			_cur["adj_pos"] = {}
			var ids: Array = Array(_flow.run.travel.available_moves()) if bool(_cur["picked"]) else []
			ids.sort()
			for a in ids:
				_cur["adj_pos"][a] = _view_pos(a)
			_sweep_ids = ids
			_sweep_k = 0
			_cur["adj_hit"] = {}
			_phase = "sweep_adj"
		"sweep_adj":
			if not _sweep(_cur["adj_hit"]):
				_finish()


func _act(rel: int, what) -> void:
	if what is Vector2i:
		_events.append("第 %d 帧 设置换档 → %s" % [rel, what])
		_flow.settings.resolution = what
		WindowSetup.apply(_flow.settings, root)
	elif what is String and what == "f11":
		_events.append("第 %d 帧 按 F11" % rel)
		for down in [true, false]:
			var k := InputEventKey.new()
			k.keycode = KEY_F11
			k.physical_keycode = KEY_F11
			k.pressed = down
			Input.parse_input_event(k)
	elif what is Array:
		_events.append("第 %d 帧 直接设窗口 → %s（非游戏路径）" % [rel, what[1]])
		root.size = what[1]


var _clicks := 0


## 真鼠标点选牌第一张（移过去、按下、松开各一帧，再空一帧）
func _click_card() -> void:
	var panel = _map._level_pick_panel
	if panel == null or panel._cards.get_child_count() == 0:
		_clicks += 1
		return
	var c: Control = panel._cards.get_child(0)
	var p := root.get_final_transform() * c.get_global_rect().get_center()
	var k := _clicks % 4
	if k < 3:
		_mouse(p, k)
	_clicks += 1


func _hook_map() -> void:
	if _map != null and is_instance_valid(_map):
		return
	var b = _game.base()
	if b != null and b.has_method("arrival_busy") and b._view != null:
		_map = b
		_events.append("第 %d 帧 地图屏出现（视图 %s）" % [_frames - _d, _map._view.size])
		var v = _map._view
		v.resized.connect(func():
			if _map == null or _map._view != v:
				return
			_resizes.append(v.size)
			_events.append("第 %d 帧 地图视图 resized → %s" % [_frames - _d, v.size]))


func _view_pos(id: int) -> Vector2:
	var v = _map._view
	var ps: Dictionary = v.positions()
	return v.to_screen(ps[id]) if ps.has(id) else Vector2(-1, -1)


func _node_win(id: int) -> Vector2:
	var v = _map._view
	return root.get_final_transform() * (v.get_global_transform_with_canvas() * _view_pos(id))


## kind 0 移动，1 按下，2 松开
func _mouse(p: Vector2, kind: int) -> void:
	var ev: InputEventMouse
	if kind == 0:
		ev = InputEventMouseMotion.new()
	else:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = kind == 1
		ev = b
	ev.position = p
	ev.global_position = p
	Input.parse_input_event(ev)


func _probe_target() -> void:
	if _map == null or _flow.run == null:
		return
	_target = _flow.run.travel.current_id
	if _target < 0:
		return
	var p := _node_win(_target)
	var panel = _map._level_pick_panel
	if panel != null and panel._cards.get_child_count() > 0:
		p = root.get_final_transform() * (panel._cards.get_child(0) as Control).get_global_rect().get_center()
	_mouse(p + Vector2(0.5 if (_frames % 2) == 0 else -0.5, 0.0), 0)     # 每帧挪半个像素：鼠标不动引擎不重算悬停


func _short(c: Control) -> String:
	if c == null:
		return "无"
	var parts := String(c.get_path()).split("/")
	return "/".join(parts.slice(maxi(0, parts.size() - 2)))


func _snap(rel: int) -> Dictionary:
	var fr := {"f": rel, "win": DisplayServer.window_get_size(), "root": root.size, "visible": root.get_visible_rect().size,
		"screen": GameFlow.Screen.find_key(_flow.screen) if _flow != null else ""}
	if _map != null and is_instance_valid(_map):
		var v = _map._view
		var hov: Control = root.gui_get_hovered_control()
		var panel = _map._level_pick_panel
		var card: Control = panel._cards.get_child(0) if panel != null and panel._cards.get_child_count() > 0 else null
		var to_pick := card != null and hov != null and (hov == card or card.is_ancestor_of(hov))
		var to_map: bool = card == null and v._hover_id == _target and _target >= 0 and hov == v
		fr.merge({"view": v.size, "safe": v.safe_rect(), "zoom": v.zoom, "pan": v.pan, "pending": v._open_pending,
			"hover_id": v._hover_id, "hover": _short(hov), "input": to_pick or to_map, "input_to": "选牌" if to_pick else ("地图" if to_map else ""),
			"reveal": _map.revealing(), "pick": card != null})
	return fr


func _stable() -> Dictionary:
	var v = _map._view
	var out := {"view": v.size, "safe": v.safe_rect(), "zoom": v.zoom, "pan": v.pan, "spawn_pos": {}, "inside": {}, "modals": []}
	for k in ["_ask", "_rules", "_confirm", "_pause", "_coach", "_level_pick", "_skip"]:
		if _map.get(k) != null:
			(out["modals"] as Array).append("%s=%s" % [k, _short(_map.get(k))])
	if _flow.run != null:
		var id := _flow.run.travel.current_id
		if id >= 0:
			var p := _view_pos(id)
			out["spawn_pos"][id] = p
			out["inside"][id] = Q.inside(v.safe_rect(), p)
	return out


## 逐个点：这一帧把鼠标移过去，下一帧读鼠标下是谁。返回还在探
func _sweep(into: Dictionary) -> bool:
	if _sweep_k >= _sweep_ids.size() * 2:
		return false
	@warning_ignore("integer_division")
	var id: int = _sweep_ids[_sweep_k / 2]
	if _sweep_k % 2 == 0:
		_mouse(_node_win(id) + Vector2(0.5, 0.0), 0)
	else:
		var hov: Control = root.gui_get_hovered_control()
		into[id] = "地图·点 %d" % _map._view._hover_id if hov == _map._view else "被 %s 挡" % _short(hov)
	_sweep_k += 1
	return true


func _finish() -> void:
	var sm := Q.summarize(_log, _resizes)
	_results.append({"name": PLAN[_i][0], "ref": PLAN[_i][5], "sum": sm, "cur": _cur, "notes": _notes_pre.duplicate(), "log": _log.duplicate(), "events": _events.duplicate(),
		"kinds": Q.scale_kinds(DisplayServer.screen_get_scale(), Vector2(root.size), root.get_visible_rect().size, root.content_scale_factor)})
	_game.queue_free()
	_game = null
	_map = null
	Support.cleanup(PREFIX)
	_next()


func _by_tag(tag: String) -> Dictionary:
	for r in _results:
		if String(r["name"]).begins_with(tag + " "):
			return r
	return {}


static func _yn(b: bool) -> String:
	return "是" if b else "—"


func _write() -> void:
	var md: Array[String] = ["## MOD-579 窗口变动时进图布局与第一帧可操作区域（真实窗口逐帧）", ""]
	md.append("显示：%s，屏幕倍率 %.2f，DPI %d；项目画布 1600×1000，拉伸 canvas_items / expand。种子 %d。出发那一帧记第 0 帧，每趟记到第 %d 帧再探点。" % [
		DisplayServer.get_name(), DisplayServer.screen_get_scale(), DisplayServer.screen_get_dpi(), SEED, SETTLE])
	md.append("")
	md.append("| 趟 | 首次宽高齐备 | 最后一次重排 | 首次接到输入 | 先宽后高 | 尺寸来源 | 人在安全区 | 进图站上出生点 | 对照 | 对照差异 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|")
	for r in _results:
		var sm: Dictionary = r["sum"]
		var cur: Dictionary = r["cur"]
		var ref := String(r["ref"])
		var diffs := "—"
		if ref != "":
			var b := _by_tag(ref)
			var d := Q.compare(cur, b.get("cur", {}))
			diffs = "一致" if d.is_empty() else "；".join(d)
		var ins: Dictionary = cur.get("inside", {})
		var n_in := 0
		for k in ins:
			if bool(ins[k]):
				n_in += 1
		md.append("| %s | %d | %d | %d | %s | %s | %d / %d | %s | %s | %s |" % [r["name"], sm["first_full"], sm["last_relayout"], sm["first_input"],
			_yn(sm["width_first"]) + ("（%s）" % "；".join(sm["steps"]) if bool(sm["width_first"]) else ""), "；".join(r["kinds"]), n_in, ins.size(),
			"是，到点 %d" % int(cur.get("at", -1)) if bool(cur.get("picked", false)) else "否", ref if ref != "" else "—", diffs])
	for r in _results:
		var cur: Dictionary = r["cur"]
		md.append_array(["", "### " + String(r["name"]), ""])
		md.append("稳定后：视图 %s，安全区 %s，缩放 %.4f，平移 %s。" % [cur.get("view"), cur.get("safe"), float(cur.get("zoom", 0.0)), (cur.get("pan", Vector2.ZERO) as Vector2).round()])
		if not (r["notes"] as Array).is_empty():
			md.append("注：" + "；".join(r["notes"]))
		if cur.has("why"):
			md.append("没测成：" + String(cur["why"]))
		md.append("稳定时地图上开着：%s。" % [cur.get("modals", [])])
		if cur.has("rules_esc"):
			md.append("规则页：真按 Esc %d 次%s。" % [int(cur["rules_esc"]), "后收起" if not bool(cur.get("rules_left", false)) else "，还开着"])
		md.append("开局选牌：真鼠标点 %d 帧%s。" % [int(cur.get("opening_clicks", 0)), "，还开着" if bool(cur.get("opening_left", false)) else "后收起"])
		md.append("站在点 %d（开局屏预览页真点的旗）；可走邻点探测：%s" % [int(cur.get("at", -1)), cur.get("adj_hit", {})])
		md.append("")
		md.append("事件顺序：")
		for e in r["events"]:
			md.append("- " + e)
		md.append_array(["", "| 帧 | 窗口 | 根视口 | 可见画布 | 流程屏 | 地图视图 | 安全区 | 缩放 | 平移 | 等尺寸 | 转场 | 选牌 | 鼠标下 | 接到输入 |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"])
		var last := ""
		for fr in r["log"]:
			var key := "%s|%s|%s|%s|%s|%s|%s" % [fr.get("win"), fr.get("root"), fr.get("screen"), Q.layout_key(fr), fr.get("reveal", false), fr.get("input_to", ""), fr.get("pick", false)]
			if key == last:
				continue
			last = key
			md.append("| %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [fr["f"], fr["win"], fr["root"], fr["visible"], fr["screen"],
				fr.get("view", "—"), fr.get("safe", "—"), "%.4f" % float(fr["zoom"]) if fr.has("zoom") else "—", str((fr["pan"] as Vector2).round()) if fr.has("pan") else "—",
				_yn(fr.get("pending", false)), _yn(fr.get("reveal", false)), _yn(fr.get("pick", false)), fr.get("hover", "—"), fr.get("input_to", "") if fr.get("input_to", "") != "" else "—"])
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
