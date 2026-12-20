extends SceneTree

# mod_654 悬停恢复采集器：真实 MapScreen 夹具 + 视口输入 + 两个独立模型对照（只读宿主悬停）
const Support := preload("res://tests/run/flow_support.gd")
const Hover := preload("res://core/run/mod_654/hover_resume.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_654"
const TIMEOUT := 60.0

var _stale: Array[Dictionary] = []
var _cleanup: Dictionary = {}
var _done: bool = false
var _game: Node = null
var _map: Variant = null
var _run: RunState = null
var _view: MapView = null
var _ma: Hover = Hover.new()   # 模型 A：延迟模式（解除阻塞后等第一次移动）
var _mb: Hover = Hover.new()   # 模型 B：立即模式
var _rows: Array = []
var _errors: Array = []
var _first_diff: Dictionary = {}
var _tip_target := -1
var _tip_builds := 0
var _gui_motions := 0
var _visited_fixture: Array[int] = []
var _lost_motion: Array[String] = []
var _first_by_mode := {}
var _valid_signals: int = 0
var _point: Vector2 = Vector2.ZERO
var _node0: int = -1
var _node1: int = -1
var _clock0: String = ""


func _initialize() -> void:
	_lost_motion.clear()
	_mb.immediate = true
	var wd: SceneTreeTimer = create_timer(TIMEOUT, true, false, true)
	wd.timeout.connect(_on_watchdog)   # 看门狗：超时强制退出
	call_deferred("_main")


func _main() -> void:
	var ok: bool = await _setup()
	if ok:
		await _scenario()
	await _finish(ok and _errors.is_empty())


func _fail(msg: String) -> bool:
	_errors.append(msg)
	return false


func _frames(n: int) -> void:
	for i: int in range(n):
		await process_frame


# 夹具：参照 test_run_ui_layout._map，前缀改为 mod_654，出发前固定种子
func _setup() -> bool:
	var p: Dictionary = Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var packed: PackedScene = load(GAME) as PackedScene
	if packed == null:
		return _fail("fixture: 无法加载 game 场景")
	_game = packed.instantiate()
	_game.set("save_path", String(p["run"]))
	_game.set("meta_path", String(p["meta"]))
	_game.set("settings_path", String(p["settings"]))
	root.add_child(_game)
	var flow: GameFlow = _game.get("flow") as GameFlow
	if flow == null:
		return _fail("fixture: 没有 flow")
	for gch: Variant in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	flow.new_run()
	var setup: Variant = _game.call("base")
	var chapters: Array = setup.get("_chapters")
	for gi: int in range(chapters.size()):
		if chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	setup.set_run_seed(654)
	if not Support.depart(setup):
		return _fail("fixture: 未出发")
	_map = _game.call("base")
	_run = flow.run
	if _map == null or _run == null:
		return _fail("fixture: 出发后没有地图或局")
	if _run.phase == RunState.Phase.PICK_SPAWN:
		_map.pick_spawn(_run.map.entry_ids[0])
	Support.skip_opening_pick(_map, _run)
	if _map.revealing():
		_map.finish_reveal()   # 揭图动画还在就直接收尾
	await _frames(3)
	if _map.rules_open():
		_map.close_rules()
	if _map.tutorial_ask_open():
		_map.decline_tutorial()
	await _frames(2)
	if is_instance_valid(_map.coach()):
		_map.coach().queue_free()
	await _frames(2)
	_view = _map.get("_view") as MapView
	if _view == null or _run.get("travel") == null:
		return _fail("fixture: 没有 MapView 或 travel")
	if _blocked() or bool(_map.walking()):
		return _fail("fixture: 初始被遮挡或在走路")
	var cur: Variant = _run.current_node()
	if cur == null:
		return _fail("fixture: 没有当前节点")
	_node0 = int(cur.id)
	# 新开局的相邻点本来没有连走路线。仅在独立局里把中转点标成已访问。
	for near in _run.travel.available_moves():
		var mid := _run.map.get_node(near)
		if not mid.is_visited():
			mid.state = MapNode.State.VISITED
			_visited_fixture.append(near)
	var best_len: int = 1 << 20
	for k: Variant in _view.positions().keys():
		var id: int = int(k)
		if id == _node0:
			continue
		var tr: Array = _map.hover_trail(id)
		if tr.size() >= 2 and tr.size() < best_len:
			best_len = tr.size()
			_node1 = id
	if _node1 < 0:
		return _fail("fixture: 找不到两步路线")
	_view.node_hovered.connect(_on_hovered)
	_view.gui_input.connect(_on_gui)
	if _run.run_seed != 654:
		return _fail("fixture: 非预期种子")
	_view.focus(_node1)
	_view.stop_follow()
	await _frames(3)
	_clock0 = _clock()
	return true


func _on_gui(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_gui_motions += 1


func _on_hovered(id: int) -> void:
	if id >= 0:
		_valid_signals += 1
		# MapScreen 的回调先执行，单列信号到达后浮窗实际可见的次数。
		if not _blocked() and _map._tip != null and _map._tip.is_showing():
			_tip_target = id
			_tip_builds += 1


func _blocked() -> bool:
	return _map.get("_bag") != null or _map.get("_pause") != null or _map.get("_confirm") != null


func _clock() -> String:
	return "%d/%d" % [_run.travel.current_id, _run.travel.clock.total]


# 视口坐标：画布 → 控件本地 → 视口
func _vp(id: int) -> Vector2:
	var pos: Dictionary = _view.positions()
	if not pos.has(id):
		return Vector2(-1.0, -1.0)
	var c: Vector2 = pos[id]
	return _view.get_global_transform_with_canvas() * _view.to_screen(c)


# 模型命中：逆变换回控件本地，再交给 node_at（纯查询）
func _hit(p: Vector2) -> Variant:
	var local: Vector2 = _view.get_global_transform_with_canvas().affine_inverse() * p
	return _view.node_at(_view.to_canvas(local))


func _motion(p: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = p
	ev.global_position = p
	ev.relative = p - _point
	_point = p
	root.push_input(ev, true)


func _key_b() -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_B
		ev.physical_keycode = KEY_B
		ev.pressed = down
		root.push_input(ev, true)


func _pan(d: Vector2) -> void:
	_view.stop_follow()
	_view.pan += d   # 背包开着时平移，让节点离开鼠标
	_view.queue_redraw()


func _plain(a: Variant) -> Array:
	var out: Array = []
	if a is Array:
		for x: Variant in a:
			out.append(int(x))
	return out


func _tip_count() -> int:
	var tip: Variant = _map.get("_tip")
	if tip == null:
		return 0
	var ws: Variant = tip.get("_windows")
	var n: int = 0
	if ws is Array:
		for w: Variant in ws:
			if w is CanvasItem and is_instance_valid(w) and (w as CanvasItem).is_visible_in_tree():
				n += 1
			elif w is Window and is_instance_valid(w) and (w as Window).visible:
				n += 1
	return n


func _snap() -> Dictionary:
	var hc: Control = root.gui_get_hovered_control()
	var fo: Control = root.gui_get_focus_owner()
	return {
		"frame": Engine.get_process_frames(), "hit": int(_hit(_point)), "pan": [_view.pan.x, _view.pan.y], "gui_motions": _gui_motions,
		"tip_target": _tip_target if _tip_count() > 0 else -1, "tip_builds": _tip_builds,
		"hovered": str(hc.get_path()) if hc != null else "",
		"focus": str(fo.get_path()) if fo != null else "",
		"bag": _map.get("_bag") != null,
		"pause": _map.get("_pause") != null,
		"confirm": _map.get("_confirm") != null,
		"hover": _view._hover_id,
		"tooltip": String(_map.tooltip_text()),
		"tips": _tip_count(),
		"signals": _valid_signals,
		"trail": _plain(_view.hover_trail),
		"walking": bool(_map.walking()),
		"clock": _clock(),
	}


# 单步：前快照 → 动作 → 等帧 → 后快照 → 两个模型采样 → 对照
func _step(tag: String, kind: String, action: Callable, motion: bool) -> Dictionary:
	var before: Dictionary = _snap()
	if action.is_valid():
		action.call()
	var direct := _snap()
	await process_frame
	var next_frame := _snap()
	await process_frame
	var hit := Callable(self, "_hit")
	var route := Callable(_map as Object, "hover_trail")
	var blocked: bool = _blocked()
	var routed := motion and _gui_motions > int(before["gui_motions"])
	if motion and not blocked and not routed and not tag.ends_with("out"):
		_lost_motion.append(tag)
	if tag.ends_with("slight") and not routed:
		_errors.append("首次微移未送达地图 " + tag)
	var focus_before := root.gui_get_focus_owner()
	var rng_before := _run.rng.to_dict().duplicate(true)
	var a: Dictionary = _ma.sample(blocked, routed, _point, hit, route)
	var b: Dictionary = _mb.sample(blocked, routed, _point, hit, route)
	var after: Dictionary = _snap()
	if _run.rng.to_dict() != rng_before:
		_errors.append("模型改变了随机状态 " + tag)
	if root.gui_get_focus_owner() != focus_before:
		_errors.append("副本改变焦点 " + tag)
	var host: int = int(after["hover"])
	var stale_frames: Array[int] = []
	for frame: Dictionary in [direct, next_frame, after]:
		if int(frame["tips"]) > 1:
			_errors.append("double tips @ " + tag)
		if frame["walking"] or frame["clock"] != _clock0:
			_errors.append("walk/clock change @ " + tag)
		if blocked and int(frame["tips"]) > 0:
			_errors.append("遮罩下显示地图提示 " + tag)
		if int(frame["tips"]) > 0 and int(frame["tip_target"]) != int(frame["hit"]):
			stale_frames.append(int(frame["frame"]))
	if not stale_frames.is_empty():
		_stale.append({"step": tag, "kind": kind, "motion": motion, "routed": routed, "frames": stale_frames})
		_errors.append("旧目标闪现 " + kind + "/" + tag)
	if blocked and (a["target"] != -1 or b["target"] != -1):
		_errors.append("遮罩下重建 " + tag)
	for pair: Array in [["model_delay", a], ["model_immediate", b]]:
		var m: Dictionary = pair[1]
		var same: bool = int(m["target"]) == host and _plain(m["trail"]) == after["trail"]
		if int(after["tip_target"]) != int(m["target"]):
			same = false
		if not same and not _first_by_mode.has(pair[0]):
			var diff := {"step": tag, "model": pair[0], "host": host, "tip_target": after["tip_target"],
				"host_trail": after["trail"], "model_target": m["target"], "model_trail": _plain(m["trail"])}
			_first_by_mode[pair[0]] = diff
			if _first_diff.is_empty():
				_first_diff = diff
	var row: Dictionary = {"step": tag, "kind": kind, "point": [_point.x, _point.y], "blocked": blocked,
		"before": before, "direct": direct, "next_frame": next_frame, "after": after, "routed": routed, "model_delay": a, "model_immediate": b}
	_rows.append(row)
	return after


func _scenario() -> void:
	var s: Dictionary = await _step("hover_in", "viewport", _motion.bind(_vp(_node1)), true)
	if int(s["hover"]) != _node1 or int(s["tip_target"]) != _node1 or s["trail"].is_empty():
		_errors.append("fixture: 视口悬停没命中路线目标")
		return
	# —— 背包（真实 B 键）——
	s = await _step("bag_open", "viewport", _key_b, false)
	if not bool(s["bag"]):
		_errors.append("missed B (open)")
		return
	s = await _step("still_close", "viewport", _key_b, false)
	if s["bag"]:
		_errors.append("missed B (stationary close)")
		return
	await _step("still_stationary", "none", Callable(), false)
	await _step("still_same_position", "viewport", _motion.bind(_point), true)
	await _step("still_slight", "viewport", _motion.bind(_point + Vector2.RIGHT), true)
	await _step("still_out", "viewport", _motion.bind(Vector2(4,4)), true)
	await _step("still_back", "viewport", _motion.bind(_vp(_node1)), true)
	s = await _step("bag_reopen", "viewport", _key_b, false)
	if not s["bag"]:
		_errors.append("missed B (reopen)")
		return
	await _step("bag_pan_away", "scripted", _pan.bind(Vector2(260.0, 180.0)), false)
	if int(_hit(_point)) == _node1:
		_errors.append("平移未改变命中")
	await _step("bag_motion", "viewport", _motion.bind(_point + Vector2(2.0, 0.0)), true)
	s = await _step("bag_close", "viewport", _key_b, false)
	if bool(s["bag"]):
		_errors.append("missed B (close)")
		return
	await _step("bag_stationary_1", "none", Callable(), false)
	await _step("bag_stationary_2", "none", Callable(), false)
	await _step("bag_same_spot_slight", "viewport", _motion.bind(_point + Vector2(1.0, 1.0)), true)
	await _step("bag_move_out", "viewport", _motion.bind(Vector2(4.0, 4.0)), true)
	await _step("bag_move_back", "viewport", _motion.bind(_vp(_node1)), true)
	# —— 暂停 ——
	await _step("refocus", "scripted", func() -> void: _view.focus(_node1), false)
	await _step("pause_hover_in", "viewport", _motion.bind(_vp(_node1)), true)
	s = await _step("pause_open", "scripted", func() -> void: _map.toggle_pause(), false)
	if not bool(s["pause"]):
		_errors.append("fixture: 暂停没打开")
		return
	s = await _step("pause_b_ignored", "viewport", _key_b, false)
	if bool(s["bag"]):
		_errors.append("B opened bag during pause")
	await _step("pause_motion", "viewport", _motion.bind(_point + Vector2(2.0, 0.0)), true)
	await _step("pause_close", "scripted", func() -> void: _map.toggle_pause(), false)
	await _step("pause_stationary", "none", Callable(), false)
	await _step("pause_same_spot_slight", "viewport", _motion.bind(_point + Vector2(1.0, 0.0)), true)
	# —— 嵌套：暂停 + 撤离确认 ——
	await _step("nest_pause_open", "scripted", func() -> void: _map.toggle_pause(), false)
	s = await _step("nest_confirm_open", "scripted", func() -> void: _map._open_confirm(_run.current_node()), false)
	if not bool(s["confirm"]):
		_errors.append("fixture: 撤离确认没打开")
	await _step("nest_motion", "viewport", _motion.bind(_point + Vector2(0.0, 2.0)), true)
	s = await _step("nest_confirm_cancel", "scripted", func() -> void: _map.cancel_extract(), false)
	if not s["pause"] or s["confirm"]:
		_errors.append("嵌套遮罩状态错误")
	await _step("nest_still_blocked", "viewport", _motion.bind(_point + Vector2.RIGHT), true)
	await _step("nest_pause_close", "scripted", func() -> void: _map.toggle_pause(), false)
	await _step("nest_stationary", "none", Callable(), false)
	await _step("nest_same_spot_slight", "viewport", _motion.bind(_point + Vector2(-1.0, 0.0)), true)
	await _step("nest_move_out", "viewport", _motion.bind(Vector2(4.0, 4.0)), true)
	await _step("nest_move_back", "viewport", _motion.bind(_vp(_node1)), true)
	await _natural_return()


func _report(ok: bool) -> String:
	return JSON.stringify({"ok": ok, "prefix": PREFIX, "seed": 654, "node0": _node0, "node1": _node1,
		"stale_steps": _stale, "cleanup": _cleanup, "lost_motion": _lost_motion, "visited_fixture": _visited_fixture, "first_by_mode": _first_by_mode, "errors": _errors, "first_diff": _first_diff, "valid_signals": _valid_signals,
		"model_rebuilds": [_ma.rebuilds, _mb.rebuilds], "rows": _rows})


func _finish(ok: bool) -> void:
	if _done:
		return
	_done = true
	await _release_fixture()
	ok = ok and _errors.is_empty()
	print(_report(ok))
	quit(0 if ok else 1)


func _on_watchdog() -> void:
	if _done:
		return
	_done = true
	_errors.append("watchdog timeout")
	await _release_fixture()
	print(_report(false))
	quit(2)


# 模拟空格键：先按下再松开，与 _key_b 一致
func _key_space() -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.physical_keycode = KEY_SPACE
		ev.pressed = down
		root.push_input(ev, true)

# 自然回归流程：空格居中 → 等待跟随结束 → 静置 / 同点 / 微移 / 移出
func _natural_return() -> void:
	# 空格触发视图居中
	var expected := _view.focus_pan(_node0)
	await _step("space_recenter", "viewport", _key_space, false)
	# 等待视图停止跟随，最多 180 帧
	var waited: int = 0
	while _view != null and is_instance_valid(_view) and _view.following() and waited < 180:
		await process_frame
		waited += 1
	# 静置采集：不产生任何输入
	if _view.following() or _view.pan.distance_to(expected) > 1.0:
		_errors.append("空格回正未到达玩家位置")
	await _step("space_settled", "none", Callable(), false)
	# 同一位置移动
	await _step("space_same", "viewport", _motion.bind(_point), true)
	# 向右微移一个像素
	await _step("space_slight", "viewport", _motion.bind(_point + Vector2.RIGHT), true)
	# 移出到角落
	await _step("space_out", "viewport", _motion.bind(Vector2(4, 4)), true)

# 释放夹具：断开自身信号、释放场景、销毁运行状态并清理临时数据（退出时调用一次）
# 可选 --via-menu：丢弃自身引用后、queue_free 之前调用 flow.to_main_menu()，等待 3 帧（flow._reset_run 负责调度 dispose）
# GameDirector._exit_tree 已负责 dispose 活动局，这里不手动 dispose
func _release_fixture() -> void:
	var via_menu: bool = OS.get_cmdline_user_args().has("--via-menu")
	var game_ref: WeakRef = weakref(_game) if is_instance_valid(_game) else null
	var run_ref: WeakRef = weakref(_run) if _run != null else null
	var flow_ref: WeakRef = _fixture_flow_ref()
	var map_ref: WeakRef = weakref(_map) if is_instance_valid(_map) else null
	var view_ref: WeakRef = weakref(_view) if is_instance_valid(_view) else null
	# 只保存弱引用，跨 await 不持有任何强引用局部变量
	var refs: Dictionary = {
		"game": game_ref,
		"flow": flow_ref,
		"map": map_ref,
		"view": view_ref,
		"run": run_ref,
	}
	var diag: Array[Dictionary] = []
	diag.append(_fixture_snapshot("baseline", refs, ""))
	if is_instance_valid(_view):
		if _view.gui_input.is_connected(_on_gui):
			_view.gui_input.disconnect(_on_gui)
		if _view.node_hovered.is_connected(_on_hovered):
			_view.node_hovered.disconnect(_on_hovered)
		_view.stop_follow()
	# GameDirector._exit_tree 负责解环和 dispose，采集器只释放自己的引用。
	_view = null
	_map = null
	_run = null
	diag.append(_fixture_snapshot("after_drop_refs", refs, ""))
	if via_menu:
		# 经主菜单路径：由 flow 自行重置局并调度 dispose
		var menu_note: String = _fixture_call_menu(flow_ref)
		await _frames(3)
		diag.append(_fixture_snapshot("after_menu", refs, menu_note))
	if is_instance_valid(_game):
		_game.queue_free()
	_game = null
	await _frames(4)
	diag.append(_fixture_snapshot("after_queue_free_4", refs, ""))
	Support.cleanup(PREFIX)
	await _frames(2)
	# 判定保持在原始时间点（cleanup+2 帧），之后即使对象消失也不改写
	_cleanup = {"game_alive": game_ref != null and game_ref.get_ref() != null,
		"run_alive": run_ref != null and run_ref.get_ref() != null}
	if _cleanup["game_alive"] or _cleanup["run_alive"]:
		_errors.append("收尾后仍有场景或局引用")
	diag.append(_fixture_snapshot("after_cleanup_2", refs, ""))
	_cleanup["via_menu"] = via_menu
	_cleanup["diagnostics"] = diag
	await _frames(12)
	# 延迟快照仅作诊断，不影响上面的判定
	diag.append(_fixture_snapshot("later_12", refs, "仅诊断，不改变 game_alive/run_alive 判定"))


# 从 _game.get("flow") 取得 GameFlow 的弱引用（无效时返回 null）
func _fixture_flow_ref() -> WeakRef:
	if not is_instance_valid(_game):
		return null
	var flow_v: Variant = _game.get("flow")
	if flow_v is GameFlow:
		var flow_obj: GameFlow = flow_v as GameFlow
		return weakref(flow_obj)
	return null


# 通过弱引用调用 flow.to_main_menu()，强引用只存在于本函数内（无 await）
func _fixture_call_menu(flow_ref: WeakRef) -> String:
	if flow_ref == null:
		return "via-menu: 无 flow 引用，未调用 to_main_menu"
	var flow_v: Variant = flow_ref.get_ref()
	if not (flow_v is GameFlow):
		return "via-menu: flow 已释放，未调用 to_main_menu"
	var flow: GameFlow = flow_v as GameFlow
	flow.to_main_menu()
	return "via-menu: 已调用 to_main_menu"


# 采集一次诊断快照；内部临时强引用在函数返回时释放
func _fixture_snapshot(stage: String, refs: Dictionary, note: String) -> Dictionary:
	var snap: Dictionary = {
		"stage": stage,
		"weight_probe_set": not ItemTooltip.weight_probe.is_null(),
		"weight_probe_valid": ItemTooltip.weight_probe.is_valid(),
		"faith_probe_valid": ItemTooltip.faith_probe.is_valid(),
		"player_spec_probe_valid": ItemTooltip.player_spec_probe.is_valid(),
		"frame": Engine.get_process_frames(),
	}
	if note != "":
		snap["note"] = note
	for key_v: Variant in refs.keys():
		var key: String = str(key_v)
		var ref_v: Variant = refs[key_v]
		var obj: Object = null
		if ref_v is WeakRef:
			var ref: WeakRef = ref_v as WeakRef
			var got: Variant = ref.get_ref()
			if got is Object:
				obj = got as Object
		var alive: bool = obj != null and is_instance_valid(obj)
		snap[key + "_alive"] = alive
		snap[key + "_incoming"] = obj.get_incoming_connections().size() if alive else -1
		if key == "run":
			if alive and obj is RefCounted:
				var rc: RefCounted = obj as RefCounted
				snap["run_refcount"] = rc.get_reference_count()
				snap["run_refcount_note"] = "计数包含快照函数中 get_ref() 产生的临时强引用"
			else:
				snap["run_refcount"] = -1
			snap["run_modules"] = (obj as RunState).modules.size() if obj is RunState else -1
		obj = null
	snap["resource_count"] = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	snap["object_count"] = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	snap["node_count"] = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	return snap
