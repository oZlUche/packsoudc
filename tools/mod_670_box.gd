extends SceneTree

# MOD-670 框选证据收集器：实况输入 + 直接调用，两轮确定性比对
const Model := preload("res://core/run/mod_670/box_plan.gd")
const RELEASE := Vector2(800, 320)
const THRESHOLD := 6.0
const S := Vector2(56, 90)

var _input_map := Transform2D.IDENTITY
var _calibration: Dictionary = {}
var _elapsed := 0.0
var _db: ItemDatabase
var _fails: Array[String] = []
var _picks: Array = []
var _writes: Array = []
var _view: InventoryView
var _items: Array = []
var _uids: Dictionary = {}
var _rn: int = 0


func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > 180.0:
		printerr("MOD-670 watchdog_timeout")
		quit(1)
	return false

func _initialize() -> void:
	main.call_deferred()


func main() -> void:
	_db = TestSupport.load_content().items
	var old: ItemInstance = InventoryView.focused
	var rounds: Array = []
	var calibrations: Array = []
	for r in 2:
		_rn = r
		ItemInstance.reset_uid_counter()
		var calibrated: bool = await _calibrate()
		calibrations.append(_calibration.duplicate(true))
		if not calibrated:
			_fail("calibrate")
			break
		rounds.append(await _round())
	InventoryView.set_focused(old, self)
	var same := false
	if rounds.size() == 2:
		same = JSON.stringify(rounds[0]) == JSON.stringify(rounds[1])
		if not same:
			_fails.append("round diff: " + _first_diff(rounds[0], rounds[1]))
	var out := {"rounds": rounds, "calibration": calibrations, "deterministic": same,
		"fails": _fails, "first_diff": _fails[0] if not _fails.is_empty() else ""}
	print(JSON.stringify(out))
	quit(1 if not _fails.is_empty() else 0)


# 两轮逐段比对，返回首个差异位置
func _first_diff(a: Dictionary, b: Dictionary) -> String:
	for key in a.keys():
		var x: Array = a[key] if a[key] is Array else [a[key]]
		var y: Array = b.get(key, []) if b.get(key, []) is Array else [b[key]]
		for i in maxi(x.size(), y.size()):
			var sx := JSON.stringify(x[i]) if i < x.size() else "<none>"
			var sy := JSON.stringify(y[i]) if i < y.size() else "<none>"
			if sx != sy:
				return "%s[%d]: %s != %s" % [key, i, sx, sy]
	return "unknown"


func _round() -> Dictionary:
	var board := GridInventory.new(Vector2i(8, 6), 1, true)
	var view := InventoryView.new()
	view.inventory = board
	# 25 倍视口变换下让阈值起点 x=150，避免 6 像素被舍入成 5.999992。
	view.position = Vector2(94, 60)
	view.size = Vector2(board.size) * InventoryView.CELL
	view.auto_tooltip = false
	view.box_select = true
	root.add_child(view)
	_view = view
	_items.clear()
	_uids.clear()
	var v2 := [Vector2i(0, 0), Vector2i(0, 1)]
	# 键、定义、原点、模式(0普通 1固定随身 2基石)、背包、保留、期望原始格
	var fx: Array = [
		["bag_a", "bag_leather", Vector2i(1, 1), 0, true, false, null],
		["bag_b", "bag_leather", Vector2i(4, 1), 0, true, false, null],
		["jade", "jade_branch", Vector2i(1, 1), 0, false, false, [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]],
		["knife", "knife", Vector2i(4, 1), 0, false, false, v2],
		["iron", "ironwood_branch", Vector2i(5, 2), 0, false, false, v2],
		["pinned", "knife", Vector2i(7, 1), 1, false, true, v2],
		["stone", "knife", Vector2i(3, 1), 2, false, true, v2],
	]
	var fix: Array = []
	# 先创建匕首再创建玉雕树枝，故意与放入顺序、棋盘横坐标顺序相反。
	var instances: Dictionary = {}
	for i: int in [0, 1, 3, 2, 4, 5, 6]:
		var entry: Array = fx[i]
		instances[entry[0]] = ItemInstance.create(_db.get_def(StringName(entry[1])))
	for f: Array in fx:
		var it: ItemInstance = instances[f[0]]
		if int(f[3]) == 1:
			it.set_pinned(true)
		elif int(f[3]) == 2:
			it.set_stone(true)
		var o: Vector2i = f[2]
		if not board.place(it, o, 0):
			_fail("place " + String(f[0]))
		var raw: Array = []
		var cells: Array = []
		for c in it.def.shape.cells:
			raw.append(c as Vector2i)
			cells.append((c as Vector2i) + o)
		if f[6] != null:
			_eq("shape " + String(f[0]), _pts(raw), _pts(f[6]))
		_eq("selectable " + String(f[0]), InventoryView.box_selectable(board, it), not (f[4] or f[5]))
		_uids[f[0]] = it.uid
		_items.append({"uid": it.uid, "cells": cells, "bag": f[4], "kept": f[5]})
		fix.append({"key": f[0], "uid": it.uid, "cells": _pts(cells), "bag": f[4], "kept": f[5]})
	view.item_picked.connect(_on_picked)
	await _frames()
	_eq("threshold const", InventoryView.BOX_START_PX, THRESHOLD)
	var live_cases: Array = [
		["under", S, [S + Vector2(5, 0)]],
		["exact", S, [S + Vector2(6, 0)]],
		["above", S, [S + Vector2(7, 0)]],
		["sticky", S, [S + Vector2(5, 0), S + Vector2(6, 0), S + Vector2(7, 0), S + Vector2(7, 7), S + Vector2(5, 0)]],
		["forward", Vector2(20, 20), [Vector2(30, 30), Vector2(240, 180), Vector2(460, 330)]],
		["reverse", Vector2(460, 330), [Vector2(450, 320), Vector2(240, 180), Vector2(20, 20)]],
		["replace_L", Vector2(20, 20), [Vector2(60, 60), Vector2(170, 170)]],
	]
	var built: Array = [
		["under", S, [S + Vector2(5, 0)], S + Vector2(5, 0)],
		["exact", S, [S + Vector2(6, 0)], S + Vector2(6, 0)],
		["above", S, [S + Vector2(7, 0)], S + Vector2(7, 0)],
		["sticky", S, [S + Vector2(5, 0), S + Vector2(6, 0), S + Vector2(7, 0), S + Vector2(7, 7), S + Vector2(5, 0)], S + Vector2(5, 0)],
		["forward", Vector2(20, 20), [Vector2(460, 330)], Vector2(460, 330)],
		["reverse", Vector2(460, 330), [Vector2(20, 20)], Vector2(20, 20)],
		["edge_60", Vector2(20, 80), [Vector2(60, 80)], Vector2(60, 80)],
		["edge_5999", Vector2(20, 80), [Vector2(59.99, 80)], Vector2(59.99, 80)],
		["neg_partial", Vector2(-30, -30), [Vector2(100, 100)], Vector2(100, 100)],
		["past_board", Vector2(500, 200), [Vector2(290, 130)], Vector2(290, 130)],
		["outside_neg", Vector2(-100, -100), [Vector2(-10, -10)], Vector2(-10, -10)],
		["outside_far", Vector2(500, 10), [Vector2(600, 100)], Vector2(600, 100)],
		["L_hole_21", Vector2(130, 70), [Vector2(170, 110)], Vector2(170, 110)],
		["L_cell_11", Vector2(70, 70), [Vector2(110, 110)], Vector2(110, 110)],
		["L_cell_12", Vector2(70, 130), [Vector2(110, 170)], Vector2(110, 170)],
		["L_cell_22", Vector2(130, 130), [Vector2(170, 170)], Vector2(170, 170)],
		["L_whole", Vector2(70, 70), [Vector2(170, 170)], Vector2(170, 170)],
		["bag_only", Vector2(370, 70), [Vector2(410, 230)], Vector2(410, 230)],
		["pinned_only", Vector2(430, 70), [Vector2(470, 170)], Vector2(470, 170)],
		["stone_only", Vector2(190, 70), [Vector2(230, 170)], Vector2(230, 170)],
		["no_motion", Vector2(20, 20), [], Vector2(460, 330)],
	]
	var live: Array = []
	for c: Array in live_cases:
		var mv: Array = c[2]
		live.append(await _case(true, [c[0], c[1], mv, mv[mv.size() - 1]]))
	var cons: Array = []
	for c: Array in built:
		cons.append(await _case(false, c))
	view.item_picked.disconnect(_on_picked)
	view.queue_free()
	await _frames()
	return {"fixture": fix, "live": live, "constructed": cons}


# 模拟出售接收端：同步写回并快照
func _on_picked(v: InventoryView, uid: int) -> void:
	_eq("receiver", v == _view and v.select_mode, true)
	_picks.append(uid)
	v.selected[uid] = true
	_writes.append(_sel(v))


func _case(live: bool, c: Array) -> Dictionary:
	var out := {"name": c[0]}
	for sale: bool in [true, false]:
		_seed(sale)
		_eq("seed", _sel(_view), [_uids["iron"]])
		var passes: Array = []
		for p in 2:  # 同一区域两遍，第二遍沿用第一次结果
			var tag := "r%d %s %s/%s/%d" % [_rn, "live" if live else "cons", c[0], "sale" if sale else "plain", p]
			passes.append(await _pass(live, tag, c[1], c[2], c[3], sale))
			if sale and p == 0 and c[0] in ["forward", "reverse"]:
				_eq(tag + " hand_order", _picks, [_uids["knife"], _uids["jade"]])
			if p == 1:
				_eq(tag + " repeated", _picks, [])
		out["sale" if sale else "plain"] = passes
	return out


func _seed(sale: bool) -> void:
	_view.select_mode = sale
	_view.clear_selection()
	_view.selected.clear()
	var one: Array[int] = [int(_uids["iron"])]
	if sale:
		_view.selected[one[0]] = true
	else:
		_view.set_selection(one)


func _pass(live: bool, tag: String, s: Vector2, moves: Array, f: Vector2, sale: bool) -> Dictionary:
	_picks.clear()
	_writes.clear()
	var prior := _sel(_view)
	var px := float(InventoryView.CELL)
	var plan: Dictionary = Model.plan(_view.inventory.size, px, _items, s, moves, f, sale, prior)
	_eq(tag + " box_cells", _r(_view.box_cells(s, f)), _r(plan["rect"]))
	_eq(tag + " items_in_box", Array(_view.items_in_box(s, f)), Array(plan["hits"]))
	var g: Vector2 = _view.global_position if live else Vector2.ZERO
	if live:
		_motion(s + g, false)
		_btn(s + g, MOUSE_BUTTON_LEFT, true)
	else:
		_view.box_press(s)
	var actual_start: Vector2 = _view._box_from
	_chk(live, tag + " from", actual_start, s)
	var acts: Array = []
	var distances: Array = []
	var tos: Array = []
	for i in moves.size():
		var m: Vector2 = moves[i]
		if live:
			_motion(m + g)
		else:
			_view.box_motion(m)
		var want: bool = Model.plan(_view.inventory.size, px, _items, s, moves.slice(0, i + 1), m, sale, prior)["active"]
		_eq(tag + " active@%d" % i, _view._box_live, want)
		_chk(live, tag + " to@%d" % i, _view._box_to, m)
		distances.append(actual_start.distance_to(_view._box_to))
		acts.append(_view._box_live)
		tos.append(_v(_view._box_to))
	if live:
		_btn(f + g, MOUSE_BUTTON_LEFT, false)
		await _frames()
	else:
		_view.box_release(f)
	var fin := _sel(_view)
	_eq(tag + " isolation", _view.selection.is_empty() if sale else _view.selected.is_empty(), true)
	_chk(live, tag + " release", _view._box_to, f)
	_eq(tag + " picks", _picks, Array(plan["picked"]))
	_eq(tag + " final", fin, Array(plan["final"]))
	var exp_w: Array = []
	var acc: Array = prior.duplicate()
	for u in plan["picked"]:
		acc.append(u)
		var snap: Array = acc.duplicate()
		snap.sort()
		exp_w.append(snap)
	_eq(tag + " writes", _writes, exp_w)
	_eq(tag + " residue", [_view._box_live, _v(_view._box_from)], [false, [-1.0, -1.0]])
	return {"start": _v(s), "finish": _v(f), "moves": _pts(moves), "px": px, "threshold": THRESHOLD,
		"prior": prior, "from": _v(actual_start), "tos": tos, "distances": distances, "acts": acts, "active": plan["active"],
		"release": _v(_view._box_to), "rect": _r(_view.box_cells(s, f)), "hits": Array(_view.items_in_box(s, f)),
		"expected": {"rect": _r(plan["rect"]), "hits": Array(plan["hits"]), "picks": Array(plan["picked"]), "final": Array(plan["final"])}, "picks": _picks.duplicate(),
		"writes": _writes.duplicate(true), "final": fin}


# 实况允许 1px 偏差，直接调用要求精确
func _chk(live: bool, tag: String, got: Vector2, want: Vector2) -> void:
	if live:
		if got.distance_to(want) > 1.0:
			_fail("%s %s vs %s" % [tag, got, want])
	else:
		_eq(tag, _v(got), _v(want))


func _sel(v: InventoryView) -> Array:
	if not v.select_mode:
		return Array(v.selected_uids())
	var out: Array = []
	for k in v.selected.keys():
		if v.selected[k]:
			out.append(int(k))
	out.sort()
	return out


func _eq(tag: String, got: Variant, want: Variant) -> void:
	var a := JSON.stringify(got)
	var b := JSON.stringify(want)
	if a != b:
		_fail("%s: %s != %s" % [tag, a, b])


func _fail(msg: String) -> void:
	_fails.append(msg)


func _v(p: Vector2) -> Array:
	return [p.x, p.y]


func _r(r: Rect2i) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


func _pts(src: Array) -> Array:
	var out: Array = []
	for p in src:
		out.append([p.x, p.y])
	return out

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
