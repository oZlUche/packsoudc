extends SceneTree

const Model := preload("res://core/run/mod_671/grip_plan.gd")
const RELEASE := Vector2(800, 320)
const ORIGIN := Vector2i(2, 2)
const MOVES := [Vector2(759, 220), Vector2(761, 220), Vector2(762, 220)]
const OUTSIDE := [Vector2(1200, 650), Vector2(1201, 650)]
const OVERFLOW := Vector2(910, 350)
const NEGATIVE := Vector2(610, 90)
const COMBOS := {"cw": [1], "ccw": [-1], "four": [1, 1, 1, 1], "reverse": [1, -1]}
const ITEMS := {"broadsword": [Vector2i(0, 0), Vector2i(0, 2)], "jade_branch": [Vector2i(0, 0), Vector2i(1, 1)]}

var _input_map := Transform2D.IDENTITY
var _calibration: Dictionary = {}
var _elapsed := 0.0
var _db: ItemDatabase

func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > 180.0:
		printerr("MOD-671 watchdog_timeout")
		quit(1)
	return false

func _initialize() -> void:
	main.call_deferred()

func main() -> void:
	_db = TestSupport.load_content().items
	var old_focus: ItemInstance = InventoryView.focused
	var rounds: Array = []
	var unexpected := false
	var first_fail := ""
	for r in range(2):
		# 每轮重置 uid 并重新校准
		ItemInstance.reset_uid_counter()
		var cal_ok: bool = await _calibrate()
		var rd := {"calibration_ok": cal_ok, "calibration": _prim(_calibration), "transformations": _prim(_input_map), "live": [], "direct": []}
		if not cal_ok:
			unexpected = true
			if first_fail == "":
				first_fail = "round %d calibration" % r
		for live: bool in [true, false]:
			var out: Array = rd["live" if live else "direct"]
			for id: String in ITEMS:
				var grips: Array = ITEMS[id]
				for grip: Vector2i in grips:
					for combo: String in COMBOS:
						out.append(await _case_turn(live, id, grip, combo))
				out.append(await _case_reject(live, id, grips[0], OVERFLOW, "high_overflow"))
				out.append(await _case_reject(live, id, grips[1], NEGATIVE, "negative_origin"))
				out.append(await _case_cancel(live, id, grips[1]))
			for rec: Dictionary in out:
				var f: Array = rec["fail"]
				if not f.is_empty():
					unexpected = true
					if first_fail == "":
						first_fail = "round %d %s %s %s: %s" % [r, rec["mode"], rec["item"], rec["name"], f[0]]
		# 两条路径独立创建 UID，比较动作、朝向、占格与坐标计划。
		var path_diff := _diff(_signature(rd["live"]), _signature(rd["direct"]), "paths")
		rd["path_diff"] = path_diff
		if path_diff != "":
			unexpected = true
			if first_fail == "":
				first_fail = path_diff
		rounds.append(rd)
	# 两轮逐项比较，记录首个差异路径
	var same: bool = JSON.stringify(rounds[0]) == JSON.stringify(rounds[1])
	var diff: String = "" if same else _diff(rounds[0], rounds[1], "")
	if not same:
		unexpected = true
	var report := {"mod": "MOD-671", "source": [20, 40, 60], "target": [600, 80, 40], "layer": [10, 20], "deterministic": same, "first_round_diff": diff, "first_failure": first_fail, "unexpected": unexpected, "rounds": rounds}
	print(JSON.stringify(report))
	InventoryView.set_focused(old_focus, self)
	quit(1 if unexpected else 0)

func _signature(rows: Array) -> Array:
	var result: Array = []
	for row: Dictionary in rows:
		var trace: Array = [row["name"], row["item"], row["grip"]]
		for snap: Dictionary in row["snaps"]:
			if snap.has("got"):
				var actual: Dictionary = snap["got"].duplicate(true)
				actual.erase("mouse")
				if not snap["on_grid"]:
					# 离盘时使用实际鼠标像素，已在单步内按校准容差核对。
					actual.erase("anchor")
				trace.append([snap["tag"], snap["plan"], actual])
			elif snap.has("occupied"):
				trace.append([snap["tag"], snap["container"], snap["origin"], snap["rot"], snap["occupied"]])
			else:
				trace.append(snap)
		result.append(trace)
	return result

# —— 用例 ——
func _case_turn(live: bool, id: String, grip: Vector2i, combo: String) -> Dictionary:
	var steps: Array = COMBOS[combo]
	var c: Dictionary = await _setup(live, "turn_" + combo, id, grip, steps)
	await _grab(c, grip)
	var p: Dictionary = {}
	for pt: Vector2 in MOVES:
		await _move(c, pt)
		p = _snap(c, pt, grip, [], "move")
	var done: Array = []
	for s: int in steps:
		await _turn(c, s, MOVES[2])
		done.append(s)
		p = _snap(c, MOVES[2], grip, done.duplicate(), "turn")
	await _drop(c, MOVES[2])
	_expect(c, p["valid"], "interior landing should fit")
	if p["valid"]:
		_verify(c, true, p["origin"], p["rot"], _cells(p["cells"]), "landed")
	else:
		_verify(c, false, ORIGIN, 0, _home_cells(c), "restored")
	return _close(c)

func _case_reject(live: bool, id: String, grip: Vector2i, pt: Vector2, name: String) -> Dictionary:
	var c: Dictionary = await _setup(live, name, id, grip, [])
	await _grab(c, grip)
	await _move(c, pt)
	var p := _snap(c, pt, grip, [], "reject")
	_expect(c, not p["valid"], "plan should reject")
	await _drop(c, pt)
	_verify(c, false, ORIGIN, 0, _home_cells(c), "restored")
	return _close(c)

func _case_cancel(live: bool, id: String, far: Vector2i) -> Dictionary:
	var c: Dictionary = await _setup(live, "cancel_regrab", id, far, [1])
	await _grab(c, far)
	await _move(c, MOVES[2])
	_snap(c, MOVES[2], far, [], "move")
	await _turn(c, 1, MOVES[2])
	_snap(c, MOVES[2], far, [1], "turn")
	for pt: Vector2 in OUTSIDE:
		await _move(c, pt)
		_snap(c, pt, far, [1], "outside")
	# 取消：实时为右键按下+松开再左键松开
	var drag: DragLayer = c.drag
	var outside: Array = c.snaps
	var first_anchor: Array = outside[-2]["got"]["anchor"]
	var last_anchor: Array = outside[-1]["got"]["anchor"]
	var delta_px := Vector2(float(last_anchor[0]) - float(first_anchor[0]), float(last_anchor[1]) - float(first_anchor[1]))
	_expect(c, delta_px.distance_to(Vector2.RIGHT) <= 0.01, "outside one pixel tracking")
	var last: Vector2 = OUTSIDE[1]
	if c.live:
		_btn(last, MOUSE_BUTTON_RIGHT, true)
		_btn(last, MOUSE_BUTTON_RIGHT, false)
		_btn(last, MOUSE_BUTTON_LEFT, false)
		await _frames()
	else:
		drag.cancel()
	_verify(c, false, ORIGIN, 0, _home_cells(c), "cancel")
	# 重新抓同一远端格，不旋转，应恢复原抓点
	await _grab(c, far)
	await _move(c, MOVES[2])
	var p := _snap(c, MOVES[2], far, [], "regrab")
	_expect(c, p["valid"], "regrab plan valid")
	await _drop(c, MOVES[2])
	_verify(c, true, p["origin"], p["rot"], _cells(p["cells"]), "regrab_landed")
	return _close(c)

# —— 场景搭建 ——
func _view(pos: Vector2, px: float, id: int) -> InventoryView:
	var v := InventoryView.new()
	v.inventory = GridInventory.new(Vector2i(8, 7), id, false)
	v.position = pos
	v.cell_px = px
	v.size = Vector2(v.inventory.size) * px
	v.auto_tooltip = false
	return v

func _setup(live: bool, name: String, id: String, grip: Vector2i, steps: Array) -> Dictionary:
	var a := _view(Vector2(20, 40), 60.0, 1)
	var b := _view(Vector2(600, 80), 40.0, 2)
	var drag := DragLayer.new()
	drag.position = Vector2(10, 20)
	drag.register_view(a)
	drag.register_view(b)
	var ends: Array = []
	drag.drag_finished.connect(func(uid: Variant, dropped: Variant) -> void: ends.append([int(uid), bool(dropped)]))
	if live:
		for n: Node in [a, b, drag]:
			root.add_child(n)
		await _frames()
	var it := ItemInstance.create(_db.get_def(StringName(id)))
	var placed := a.inventory.place(it, ORIGIN, 0)
	var setup_errors: Array = []
	if not placed or not it.cells().has(grip):
		setup_errors.append("initial_placement_or_grip")
	return {"name": name, "mode": "live" if live else "direct", "item": id, "grip": _v(grip), "steps": steps.duplicate(),
		"live": live, "a": a, "b": b, "drag": drag, "log": ends, "it": it, "uid": it.uid, "snaps": [], "fail": setup_errors}

func _close(c: Dictionary) -> Dictionary:
	for n: Node in [c.drag, c.b, c.a]:
		if n.is_inside_tree():
			n.get_parent().remove_child(n)
		n.free()
	return {"name": c.name, "mode": c.mode, "item": c.item, "grip": c.grip, "steps": c.steps, "uid": c.uid, "snaps": c.snaps, "fail": c.fail}

# —— 动作 ——
func _grab(c: Dictionary, grip: Vector2i) -> void:
	var a: InventoryView = c.a
	var drag: DragLayer = c.drag
	var it: ItemInstance = c.it
	_expect(c, is_same(a.inventory.get_item(c.uid), it) and it.origin == ORIGIN and it.rotation == 0, "source before pickup")
	var src: Vector2 = a.global_position + (Vector2(ORIGIN + grip) + Vector2(0.5, 0.5)) * 60.0
	if c.live:
		_motion(src, false)
		_btn(src, MOUSE_BUTTON_LEFT, true)
		await _frames()
	else:
		a.grab_requested.emit(a, c.uid, src - a.global_position)
	var ok: bool = is_same(drag._inst, c.it) and drag._grab_cell == grip and drag._rot == 0
	_expect(c, ok, "grab")
	_expect(c, _empty(a.inventory) and _empty((c.b as InventoryView).inventory), "pickup ownership")
	_expect(c, drag._source == a.inventory and drag._src_origin == ORIGIN and drag._src_rot == 0, "source metadata")
	(c.snaps as Array).append({"tag": "grab", "original": _v(drag._src_origin), "initial_rot": drag._src_rot, "source_px": drag._cell, "src": _v(src), "held": is_same(drag._inst, c.it), "grip": _v(drag._grab_cell), "rot": drag._rot})

func _empty(grid: GridInventory) -> bool:
	if grid.item_count() != 0:
		return false
	for x: int in grid.size.x:
		for y: int in grid.size.y:
			if grid.cell_uid(Vector2i(x, y)) != GridInventory.EMPTY_UID:
				return false
	return true

func _move(c: Dictionary, pt: Vector2) -> void:
	if c.live:
		_motion(pt, true)
		await _frames()
	else:
		(c.drag as DragLayer).update_preview(pt)

func _turn(c: Dictionary, step: int, pt: Vector2) -> void:
	var drag: DragLayer = c.drag
	if c.live:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_UP if step > 0 else MOUSE_BUTTON_WHEEL_DOWN
		e.pressed = true
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.factor = 1.0
		_send(e, pt)
		await _frames()
	else:
		drag.rotate_dragged(step)
		drag.update_preview(pt)

func _drop(c: Dictionary, pt: Vector2) -> void:
	if c.live:
		_btn(pt, MOUSE_BUTTON_LEFT, false)
		await _frames()
	else:
		(c.drag as DragLayer).drop_at(pt)

# —— 校验 ——
func _snap(c: Dictionary, pt: Vector2, grip: Vector2i, steps: Array, tag: String) -> Dictionary:
	var a: InventoryView = c.a
	var b: InventoryView = c.b
	var drag: DragLayer = c.drag
	var it: ItemInstance = c.it
	var on := Rect2(b.global_position, b.size).has_point(pt)
	var p: Dictionary = Model.plan(it.def.shape.cells, 0, grip, steps, pt, drag.global_position, 60.0, b.global_position, 40.0, b.inventory.size, on)
	var prev: Array[Vector2i] = []
	if b._preview_on:
		for cell: Vector2i in b._preview_cells:
			prev.append(cell + b._preview_origin)
	prev.sort_custom(_lt)
	var measured: Vector2 = root.get_mouse_position() if c.live else pt
	var anchor: Vector2 = drag.ghost_anchor(measured)
	var px: float = drag.ghost_cell(measured)
	var got := {"held": is_same(drag._inst, it), "rot": drag._rot, "grip": _v(drag._grab_cell), "anchor": _v(anchor), "px": px,
		"a_on": a._preview_on, "b_on": b._preview_on, "cells": _cells(prev)}
	var t := "%s %s" % [tag, _v(pt)]
	_expect(c, got["held"], t + " held")
	_expect(c, a.inventory.item_count() + b.inventory.item_count() == 0, t + " held duplicate")
	_expect(c, drag._rot == p["rot"], t + " rot")
	_expect(c, drag._grab_cell == p["grip"], t + " grip")
	_expect(c, anchor.distance_to(p["anchor"]) <= (1.0 if c.live and not on else 0.001), t + " anchor")
	_expect(c, is_equal_approx(px, p["px"]), t + " px")
	_expect(c, not a._preview_on, t + " source preview")
	_expect(c, b._preview_on == on, t + " target preview")
	_expect(c, got["cells"] == _cells(p["cells"]), t + " cells")
	if on:
		var o: Vector2i = drag.target_origin(b, measured)
		got["origin"] = _v(o)
		got["ok"] = b.preview_ok()
		_expect(c, o == p["origin"], t + " origin")
		_expect(c, got["ok"] == p["valid"], t + " valid")
	if c.live:
		var m: Vector2 = root.get_mouse_position()
		got["mouse"] = _v(m)
		_expect(c, m.distance_to(pt) <= 1.0, t + " mouse")
	(c.snaps as Array).append({"tag": tag, "point": _v(pt), "on_grid": on, "plan": _prim(p), "got": got})
	return p

func _verify(c: Dictionary, on_b: bool, origin: Vector2i, rot: int, exp_cells: Array, tag: String) -> void:
	var a: InventoryView = c.a
	var b: InventoryView = c.b
	var drag: DragLayer = c.drag
	var it: ItemInstance = c.it
	var uid: int = c.uid
	var ends: Array = c.log
	var home: GridInventory = b.inventory if on_b else a.inventory
	var other: GridInventory = a.inventory if on_b else b.inventory
	var found: ItemInstance = home.get_item(uid)
	var cells: Array[Vector2i] = []
	for x: Vector2i in it.def.cells_rotated(it.rotation):
		cells.append(x + it.origin)
	cells.sort_custom(_lt)
	var s := {"tag": tag, "found": found != null, "same": is_same(found, it), "uid": it.uid, "container": _prim(it.container_id),
		"origin": _v(it.origin), "rot": it.rotation, "cells": _cells(cells), "log": ends.duplicate(true),
		"cleared": drag._inst == null and not a._preview_on and not b._preview_on}
	_expect(c, s["same"], tag + " identity")
	_expect(c, home.item_count() == 1 and _empty(other), tag + " unique")
	var occupied: Array = []
	for x: int in home.size.x:
		for y: int in home.size.y:
			var owner := home.cell_uid(Vector2i(x, y))
			if owner != GridInventory.EMPTY_UID:
				_expect(c, owner == uid, tag + " cell uid")
				occupied.append([x, y])
	s["occupied"] = occupied
	_expect(c, occupied == exp_cells, tag + " actual occupancy")
	_expect(c, it.uid == uid, tag + " uid")
	_expect(c, it.container_id == home.id, tag + " container")
	_expect(c, it.origin == origin, tag + " origin")
	_expect(c, it.rotation == rot, tag + " rotation")
	_expect(c, s["cells"] == exp_cells, tag + " cells")
	_expect(c, other.get_item(uid) == null, tag + " duplicate")
	_expect(c, ends == [[uid, on_b]], tag + " drag_finished")
	_expect(c, s["cleared"], tag + " cleanup")
	(c.snaps as Array).append(s)
	ends.clear()

func _home_cells(c: Dictionary) -> Array:
	var it: ItemInstance = c.it
	var cells: Array[Vector2i] = []
	for x: Vector2i in it.def.shape.cells:
		cells.append(x + ORIGIN)
	cells.sort_custom(_lt)
	return _cells(cells)

func _expect(c: Dictionary, cond: bool, msg: String) -> void:
	if not cond:
		(c.fail as Array).append(msg)

# —— 原始值快照 ——
static func _lt(p: Vector2i, q: Vector2i) -> bool:
	return p.x < q.x or (p.x == q.x and p.y < q.y)

func _v(v: Variant) -> Array:
	return [v.x, v.y]

func _cells(arr: Array) -> Array:
	var out: Array = []
	for x: Vector2i in arr:
		out.append([x.x, x.y])
	return out

func _prim(v: Variant) -> Variant:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return v
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [v.x, v.y]
		TYPE_RECT2, TYPE_RECT2I:
			return [v.position.x, v.position.y, v.size.x, v.size.y]
		TYPE_TRANSFORM2D:
			return [v.x.x, v.x.y, v.y.x, v.y.y, v.origin.x, v.origin.y]
		TYPE_DICTIONARY:
			var d := {}
			for k: Variant in v:
				d[str(k)] = _prim(v[k])
			return d
		TYPE_ARRAY:
			var o: Array = []
			for x: Variant in v:
				o.append(_prim(x))
			return o
	return str(v)

# 首个差异路径
func _diff(x: Variant, y: Variant, path: String) -> String:
	if typeof(x) != typeof(y):
		return path
	if x is Dictionary:
		for k: Variant in x:
			if not (y as Dictionary).has(k):
				return "%s/%s" % [path, k]
			var d: String = _diff(x[k], y[k], "%s/%s" % [path, k])
			if d != "":
				return d
		return "" if (x as Dictionary).size() == (y as Dictionary).size() else path + "#keys"
	if x is Array:
		for i in range(mini((x as Array).size(), (y as Array).size())):
			var d: String = _diff(x[i], y[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return "" if (x as Array).size() == (y as Array).size() else path + "#len"
	return "" if x == y else path

func _frames() -> void:
	await process_frame
	await process_frame

func _send(e: InputEventMouse, point: Vector2) -> void:
	e.position = _input_map * point
	e.global_position = e.position
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _motion(point: Vector2, held: bool = true) -> void:
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	_send(move, point)

func _btn(point: Vector2, button: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	if button == MOUSE_BUTTON_RIGHT:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT | (MOUSE_BUTTON_MASK_RIGHT if down else 0)
	else:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	_send(e, point)

# 用空视口测量输入变换，再用独立的棋盘内坐标复核。
func _calibrate() -> bool:
	# 两轮均以原始窗口坐标测量，避免叠加上轮逆变换。
	_input_map = Transform2D.IDENTITY
	await _frames()
	var points: Array[Vector2] = []
	for p: Vector2 in [Vector2(4,4), Vector2(20,4), Vector2(4,20)]:
		_motion(p, false)
		points.append(root.get_mouse_position())
	var x := (points[1] - points[0]) / 16.0
	var y := (points[2] - points[0]) / 16.0
	var basis := Transform2D(x, y, points[0] - 4.0 * (x + y))
	_calibration = {"window": str(root.size), "viewport": str(root.get_visible_rect()), "input_to_view": str(basis)}
	if is_zero_approx(basis.determinant()):
		return false
	_input_map = basis.affine_inverse()
	var check: Vector2 = RELEASE
	_motion(check, false)
	await _frames()
	_calibration["expected"] = str(check)
	_calibration["observed"] = str(root.get_mouse_position())
	return check.distance_to(root.get_mouse_position()) <= 1.0
