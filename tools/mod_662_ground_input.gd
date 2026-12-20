extends SceneTree

# 地面层输入探测工具：两轮固定种子，逐阶段比对抓取/释放/双击行为
const Fixture = preload("res://tests/inventory/test_fusion_279.gd")
const Probe = preload("res://tools/mod_662_ground_probe.gd")
const MapHost = preload("res://ui/game/map_screen.gd")
const WATCHDOG_SEC: float = 60.0

# 上层面板：拦截 quick_move 并记录到探针
class UpperPanel extends "res://ui/game/inventory_panel.gd":
	var tool_probe: Probe = null
	func quick_move(view: ContainerView, uid: int) -> bool:
		if tool_probe != null:
			tool_probe.call("note_quick", "upper", uid)
		return super.quick_move(view, uid)

var _elapsed: float = 0.0
var _done: bool = false
var _first_error: String = ""
var _errors: Array = []

# 每轮状态
var run: RunState = null
var g: GroundLayer = null
var probe: Probe = null
var map_host: Node = null
var upper: Control = null
var inst: ItemInstance = null
var rows: Array = []
var _filler: ItemInstance
var _release: Dictionary = {}

func _initialize() -> void:
	call_deferred("_main")

func _process(delta: float) -> bool:
	# 看门狗：超时以退出码 2 结束
	_elapsed += delta
	if not _done and _elapsed > WATCHDOG_SEC:
		_done = true
		print(JSON.stringify({"ok": false, "error": "watchdog timeout", "first_error": _first_error}))
		quit(2)
	return false

func _err(msg: String) -> void:
	_errors.append(msg)
	if _first_error == "":
		_first_error = msg

func _main() -> void:
	var prev_current: GroundLayer = GroundLayer.current()
	var results: Array = []
	for i: int in range(2):
		var r: Dictionary = await _round(i)
		results.append(r)
		if r.get("rows", []).size() != 120:
			_err("incomplete round %d" % i)
	# 恢复原有的当前地面层
	if is_instance_valid(prev_current):
		GroundLayer.set_current(prev_current as GroundLayer)
	else:
		GroundLayer.set_current(null)
	var n0: String = JSON.stringify(_normalize(results[0]["rows"] as Array))
	var n1: String = JSON.stringify(_normalize(results[1]["rows"] as Array))
	var same: bool = n0 == n1
	if not same:
		var a := _normalize(results[0]["rows"])
		var b := _normalize(results[1]["rows"])
		for i in range(maxi(a.size(), b.size())):
			if i >= a.size() or i >= b.size() or a[i] != b[i]:
				_err("first different row %d" % i)
				break
	var rng_ok: bool = bool(results[0]["rng_unchanged"]) and bool(results[1]["rng_unchanged"])
	if not rng_ok:
		_err("run.rng changed")
	var ok: bool = same and rng_ok and _first_error == ""
	var out: Dictionary = {
		"ok": ok,
		"same": same,
		"rng_unchanged": rng_ok,
		"first_error": _first_error,
		"errors": _errors,
		"rounds": results,
	}
	_done = true
	print(JSON.stringify(out))
	quit(0 if ok else 1)

# 运行一轮完整流程
func _round(idx: int) -> Dictionary:
	rows = []
	run = Fixture._run()  # 固定种子 5
	if run == null:
		_err("round %d: fixture returned null" % idx)
		return {"round": idx, "rows": [], "rng_unchanged": false}
	run.board = GridInventory.new(Vector2i(1, 1), 1, false)
	var storage := run.storage
	inst = ItemInstance.create(run.items.get_def(&"wild_berry"))
	if not storage.admit(inst):
		_err("fixture admission")
	storage.set_spot(inst.uid, Vector2(0.85, 0.8))
	var rng_before := JSON.stringify(run.rng.to_dict())

	# 地面层
	g = GroundLayer.new()
	g.fills_screen = true
	g.size = Vector2(1600, 900)
	g.stash = storage
	root.add_child(g)
	GroundLayer.set_current(g)

	# 探针必须在任何面板之前建立
	probe = Probe.new()
	probe.setup(g, run)

	# 真实地图背包
	map_host = MapHost.new()
	root.add_child(map_host)
	map_host.set("_run", run)
	map_host.call("_open_bag", run)
	probe.call("watch", "bag", map_host.call("bag_panel"))
	root.move_child(g, -1)
	await process_frame

	_stage("bag_only")

	upper = _make_upper()
	await process_frame
	_stage("upper")

	upper.process_mode = Node.PROCESS_MODE_DISABLED
	_stage("disabled")
	upper.process_mode = Node.PROCESS_MODE_INHERIT

	# 同一帧排队释放，不等待
	upper.queue_free()
	_stage("queued")

	await process_frame
	await process_frame
	_stage("exited")

	upper = _make_upper()
	await process_frame
	_stage("reopened_upper")

	# 棋盘放满：另一颗浆果填充 1x1 棋盘
	# 逐项重建满盘，禁止抓取落盘顶掉下一次双击的占位物。
	for mode in ["input_grab", "direct_grab", "input_double", "direct_double"]:
		_full_case(mode)

	var stash2 := ItemStash.new()
	var keep := inst
	inst = ItemInstance.create(run.items.get_def(&"wild_berry"))
	if not stash2.admit(inst):
		_err("swapped fixture")
	stash2.set_spot(inst.uid, Vector2(0.85, 0.8))
	g.stash = stash2
	_stage("swapped_stash")
	g.stash = storage
	inst = keep
	g.advance_landing(10.0)

	# 两个面板都关闭
	map_host.call("_close_bag")
	if is_instance_valid(upper):
		upper.queue_free()
	await process_frame
	await process_frame
	_stage("both_closed")

	map_host.call("_open_bag", run)
	probe.call("watch", "bag", map_host.call("bag_panel"))
	root.move_child(g, -1)
	await process_frame
	_stage("reopened_bag")

	var rng_after: String = JSON.stringify(run.rng.to_dict())
	var unchanged: bool = rng_before == rng_after

	# 拆除：先地图与上层面板，再地面层
	probe.cancel_drags()
	if is_instance_valid(upper):
		upper.queue_free()
	if map_host != null and is_instance_valid(map_host):
		map_host.queue_free()
	await process_frame
	await process_frame
	if g != null and is_instance_valid(g):
		g.queue_free()
	await process_frame
	GroundLayer.set_current(null)
	if run.has_method("dispose"):
		run.call("dispose")
	var out_rows: Array = rows
	run = null
	g = null
	probe = null
	map_host = null
	upper = null
	inst = null
	return {"round": idx, "rows": out_rows, "rng_unchanged": unchanged}

func _full_case(mode: String) -> void:
	if run.board.item_count() != 0 or run.board.free_cell_count() != 1 or g.stash.get_item(inst.uid) != inst:
		_err("dirty full fixture " + mode)
		return
	_filler = ItemInstance.create(run.items.get_def(&"wild_berry"))
	if not run.board.place(_filler, Vector2i.ZERO) or not _full_intact():
		_err("invalid full fixture " + mode)
		_filler = null
		return
	match mode:
		"input_grab": _input_grab("full")
		"direct_grab": _direct_grab("full")
		"input_double": _input_double("full")
		"direct_double": _direct_double("full")
	if not _full_intact():
		_err("filler displaced " + mode)
	if run.board.remove(_filler.uid) != _filler or run.board.free_cell_count() != 1:
		_err("full cleanup " + mode)
	_filler = null

func _full_intact() -> bool:
	return run.board.get_item(_filler.uid) == _filler and run.board.free_cell_count() == 0 and run.board.item_count() == 1 and not g.stash.has_item(_filler.uid)

func _make_upper() -> Control:
	var p: UpperPanel = UpperPanel.new()
	p.tool_probe = probe
	p.call("setup", run, null)
	root.add_child(p)
	probe.call("watch", "upper", p)
	root.move_child(g, -1)
	return p

func _uid() -> int:
	return inst.uid

# 每阶段：先视口输入，再直接信号；均为同步
func _stage(stage: String) -> void:
	_input_grab(stage)
	_input_double(stage)
	_direct_grab(stage)
	_direct_double(stage)

func _local() -> Vector2:
	var rect: Rect2 = g.item_rect(_uid())
	if g.uid_at_local(rect.get_center()) != inst.uid:
		for y in range(1, 10):
			for x in range(1, 10):
				var point := rect.position + rect.size * Vector2(x, y) / 10.0
				if g.uid_at_local(point) == inst.uid:
					return point
	return rect.get_center()

func _row(stage: String, phase: String, mode: String, local: Vector2) -> void:
	var hit: int = int(g.uid_at_local(local))
	var d := probe.frame(stage, phase, hit)
	d["stage"] = stage
	d["phase"] = phase
	d["mode"] = mode
	var errs: Array = d["errors"] as Array
	if _filler != null:
		d["filler_uid"] = _filler.uid
		d["filler_board"] = run.board.get_item(_filler.uid) == _filler
		d["filler_stash"] = g.stash.has_item(_filler.uid)
		d["free_cells"] = run.board.free_cell_count()
		if not _full_intact():
			errs.append("full_fixture_changed")
	if phase == "return" and mode.ends_with("grab"):
		var cancel := mode == "direct_grab" or stage == "full"
		d["release"] = {"view": "cancel"} if mode == "direct_grab" else _release.duplicate()
		d["cancel"] = cancel
		var expected := "board" if not cancel and _release.get("view") == "board" else "stash"
		d["release_expected"] = expected
		if not d["locations"].has(expected):
			errs.append("release_destination:" + expected)
	if errs.size() > 0 and _first_error == "":
		_first_error = "%s/%s/%s: %s" % [stage, mode, phase, str(errs[0])]
	rows.append(d)

func _push(local: Vector2, pressed: bool, dbl: bool) -> void:
	var gp: Vector2 = g.get_global_transform_with_canvas() * local
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.double_click = dbl
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	ev.position = gp
	ev.global_position = gp
	root.push_input(ev, true)

func _input_grab(stage: String) -> void:
	var local: Vector2 = _local()
	probe.begin(inst)
	_row(stage, "before", "input_grab", local)
	_push(local, true, false)
	_row(stage, "grab", "input_grab", local)
	_release = probe.release_target()
	_release["event"] = str(g.get_global_transform_with_canvas() * local)
	if stage == "full":
		probe.cancel_drags()
	_push(local, false, false)
	_row(stage, "return", "input_grab", local)
	_reset()

func _input_double(stage: String) -> void:
	var local: Vector2 = _local()
	probe.begin(inst)
	_row(stage, "before", "input_double", local)
	_push(local, true, true)
	_row(stage, "double", "input_double", local)
	_push(local, false, false)
	_row(stage, "return", "input_double", local)
	_reset()

func _direct_grab(stage: String) -> void:
	var local: Vector2 = _local()
	probe.begin(inst)
	_row(stage, "before", "direct_grab", local)
	g.grab_requested.emit(g, _uid(), local)
	_row(stage, "grab", "direct_grab", local)
	probe.cancel_drags()
	_row(stage, "return", "direct_grab", local)
	_reset()

func _direct_double(stage: String) -> void:
	var local: Vector2 = _local()
	probe.begin(inst)
	_row(stage, "before", "direct_double", local)
	g.item_double_clicked.emit(g, _uid())
	_row(stage, "double", "direct_double", local)
	_row(stage, "return", "direct_double", local)
	_reset()

# 复位：取消拖拽，必要时把物品从棋盘送回地面仓库，并结束落地动画
func _reset() -> void:
	probe.cancel_drags()
	if run.board.get_item(inst.uid) == inst:
		if not InventoryService.transfer_auto(run.board, inst.uid, g.stash):
			_err("reset transfer")
	if g.stash.get_item(inst.uid) != inst:
		_err("reset location")
	else:
		g.stash.set_spot(inst.uid, Vector2(0.85, 0.8))
	g.advance_landing(10.0)

# 仅归一化 uid/hit/filler_uid（进程内 id）
func _normalize(src: Array) -> Array:
	var ids: Dictionary = {}
	var out: Array = []
	for r: Variant in src:
		var d: Dictionary = (r as Dictionary).duplicate(true)
		for k: String in ["uid", "hit", "filler_uid"]:
			var v: Variant = d.get(k)
			if (v is int or v is float) and int(v) > 0:
				var key: int = int(v)
				if not ids.has(key):
					ids[key] = "#%d" % ids.size()
				d[k] = ids[key]
		out.append(d)
	return out
