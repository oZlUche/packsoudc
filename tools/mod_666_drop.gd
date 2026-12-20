extends SceneTree
# 666 模组：无包格掉落，比较推送输入与直接调用两种路径

const Model = preload("res://core/run/mod_666/bagless.gd")
const F = preload("res://tests/inventory/test_bagless_cell_drop.gd")
const LIMIT: float = 120.0
const CASES: Array[String] = ["bare", "covered", "pinned", "outside", "free", "missing", "disabled", "reject", "locked", "cancel", "short"]

var _elapsed: float = 0.0
var _done: bool = false
var _events: Array = []
var _saved_focus: ItemInstance = null


var _calibration: Dictionary = {}
var _input_map := Transform2D.IDENTITY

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
	var check := Vector2(400,200) + Vector2(0.5,0.5) * InventoryView.CELL
	_motion(check, false)
	await _frames()
	_calibration["expected"] = str(check)
	_calibration["observed"] = str(root.get_mouse_position())
	return check.distance_to(root.get_mouse_position()) <= 1.0

func _initialize() -> void:
	call_deferred("_main")


# 看门狗：超时直接输出失败并退出
func _process(delta: float) -> bool:
	_elapsed += delta
	if not _done and _elapsed > LIMIT:
		_done = true
		print(JSON.stringify({"ok": false, "first_failure": "watchdog timeout", "rows": []}))
		quit(2)
	return false


func _main() -> void:
	_saved_focus = InventoryView.focused
	var calibrated: bool = await _calibrate()
	var specs: Array = []
	for g: bool in [false, true]:
		for c: String in CASES:
			specs.append({"case": c, "group": g})
	for c: String in ["bag_empty", "bag_loaded", "mixed"]:
		specs.append({"case": c, "group": c == "mixed"})
	var rows: Array = []
	var first: String = "" if calibrated else "calibration failed"
	for s: Dictionary in specs:
		var row: Dictionary = await _run_spec(s, calibrated)
		rows.append(row)
		var rf: Array = row["fail"]
		if first == "" and not rf.is_empty():
			first = "%s: %s" % [str(row["name"]), str(rf[0])]
	InventoryView.set_focused(_saved_focus, self)
	_done = true
	print(JSON.stringify({"ok": first == "", "calibrated": calibrated, "calibration": _calibration, "first_failure": first, "rows": rows}))
	quit(0 if first == "" else 1)


# 每个用例：推送两轮 + 直调两轮，比较轮次与路径
func _run_spec(spec: Dictionary, calibrated: bool) -> Dictionary:
	var c: String = spec["case"]
	var group: bool = spec["group"]
	var name: String = "%s/%s" % [c, "group" if group else "single"]
	var fail: Array = []
	var res: Dictionary = {}
	for mode: String in ["push", "direct"]:
		var rounds: Array = []
		if mode == "push" and c == "mixed":
			res[mode] = "skipped: constructed-only"
			continue
		if mode == "push" and not calibrated:
			fail.append("push skipped: calibration failed")
			res[mode] = "skipped: calibration failed"
			continue
		for i: int in 2:
			var r: Dictionary = await _round(spec, mode)
			for f: Variant in (r["fail"] as Array):
				fail.append("%s#%d %s" % [mode, i, str(f)])
			rounds.append(r)
		var d: Array = _diff(rounds[0], rounds[1])
		if not d.is_empty():
			fail.append("%s rounds differ: %s" % [mode, ",".join(PackedStringArray(d))])
		res[mode] = rounds
	var cross: Array = []
	var pv: Variant = res.get("push")
	var dv: Variant = res.get("direct")
	if pv is Array and dv is Array:
		cross = _diff((pv as Array)[0], (dv as Array)[0])
		if not cross.is_empty():
			fail.append("push/direct differ: %s" % ",".join(PackedStringArray(cross)))
	return {"name": name, "case": c, "group": group, "fail": fail, "diff": cross, "push": pv, "direct": dv}


func _diff(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k: String in ["route", "dest", "probe", "held", "group_drag", "events", "before", "holding", "after"]:
		if JSON.stringify(a.get(k)) != JSON.stringify(b.get(k)):
			out.append(k)
	return out


func _put(board: GridInventory, def: ItemDef, cell: Vector2i) -> ItemInstance:
	var inst: ItemInstance = ItemInstance.create(def)
	board.place(inst, cell, 0)
	return inst


func _round(spec: Dictionary, mode: String) -> Dictionary:
	var rig: Dictionary = F._rig()
	var ground: GroundLayer = rig["ground"]
	var view: InventoryView = rig["view"]
	var drag: DragLayer = rig["drag"]
	var board: GridInventory = rig["board"]
	var stash: ItemStash = rig["stash"]
	var bag: ItemInstance = rig["bag"]
	view.auto_tooltip = false
	root.add_child(ground)
	root.add_child(view)
	root.add_child(drag)
	var c: String = spec["case"]
	var group: bool = spec["group"]
	var fail: Array = []
	var dot: ItemDef = F._def(&"dot", ["1"])
	var tracked: Array = []
	var members: Array = []
	var bags: Array = []
	var content: ItemInstance = null
	var target: Vector2i = Vector2i(4, 4)
	var blocked: bool = c == "pinned"
	# 自由网格：替换棋盘，不需要包
	if c == "free":
		board = GridInventory.new(Vector2i(6, 6), 1, false)
		rig["board"] = board
		view.inventory = board
	else:
		tracked.append(bag)
		bags.append(bag)
	if c.begins_with("bag"):
		members.append(bag)
		if c == "bag_loaded":
			content = _put(board, dot, Vector2i(1, 0))
			tracked.append(content)
	elif c == "mixed":
		target = Vector2i(3, 3)
		var d0: ItemInstance = _put(board, dot, Vector2i(0, 0))
		var eb: ItemInstance = _put(board, F._def(&"t_bag1", ["1"], true), Vector2i(2, 0))
		bags.append(eb)
		members.append_array([d0, eb])
		tracked.append_array([d0, eb])
	else:
		members.append(_put(board, dot, Vector2i(0, 0)))
		if group:
			members.append(_put(board, dot, Vector2i(1, 0)))
		tracked.append_array(members)
	if c == "covered":
		target = Vector2i(0, 1)
	elif c == "outside":
		target = Vector2i(-2, 1)
	var lead: ItemInstance = members[0]
	var last: ItemInstance = members[members.size() - 1]
	stash.capacity = members.size()
	var filler: ItemInstance = null
	if c == "short":
		filler = ItemInstance.create(dot)
		if not stash.admit(filler):
			fail.append("filler_setup")
		tracked.append(filler)
	match c:
		"pinned":
			var pin: ItemInstance = ItemInstance.create(dot)
			pin.set_pinned(true)
			board.place(pin, target, 0)
			tracked.append(pin)
		"missing":
			drag.stash = null
		"disabled":
			drag.drop_outside_to_stash = false
		"reject":
			var st: ItemStash = stash
			var lst: ItemInstance = last
			drag.drop_filter = func(it: ItemInstance, dest: ItemContainer) -> bool: return dest != st or it != lst
		"locked":
			last.set_locked(true)
	if group and c != "mixed":
		var sel: Array[int] = [lead.uid, last.uid]
		view.set_selection(sel)
	for t: Variant in tracked:
		var ti: ItemInstance = t
		if ti != filler and board.get_item(ti.uid) != ti:
			fail.append("setup missing %d" % ti.uid)
	# 模型预期（与宿主无关）
	var mdicts: Array = []
	for m: Variant in members:
		var mi: ItemInstance = m
		mdicts.append({"uid": mi.uid, "bag": bags.has(mi), "payload": mi == bag and content != null, "pinned": false, "accepted": not (c == "reject" and mi == last), "locked": c == "locked" and mi == last})
	var covered: bool = blocked or c == "free" or (not members.has(bag) and Rect2i(Vector2i.ZERO, Vector2i(2, 2)).has_point(target))
	var free_slots: int = stash.capacity - stash.item_count()
	if free_slots != members.size() - (1 if c == "short" else 0):
		fail.append("capacity_fixture")
	var want: Dictionary = Model.new().route(target, Vector2i(6, 6), c != "free", covered, mdicts, free_slots, c != "missing", c != "disabled", false, c == "cancel", blocked)
	if want.is_empty():
		fail.append("model empty")
	var dest: String = str(want.get("destination", "restore"))
	_events = []
	drag.drag_started.connect(func(uid: int) -> void: _events.append(["started", uid]))
	drag.drag_finished.connect(func(uid: int, dropped: bool) -> void: _events.append(["finished", uid, dropped]))
	drag.grab_refused.connect(func(uid: int) -> void: _events.append(["grab_refused", uid]))
	drag.drop_refused.connect(func(uid: int) -> void: _events.append(["drop_refused", uid]))
	await _frames()
	var orig: Dictionary = {}
	var rots: Dictionary = {}
	for t: Variant in tracked:
		var ti: ItemInstance = t
		orig[ti.uid] = ti.origin
		rots[ti.uid] = ti.rotation
	var before: Dictionary = _snap(tracked, board, stash)
	var src: Vector2 = F._cell_center(view, lead.origin)
	var to: Vector2 = F._cell_center(view, target)
	var mouse: Array = []
	# 抓取（同步事件）
	if mode == "push":
		_motion(src, false)
		_btn(src, MOUSE_BUTTON_LEFT, true)
		_motion(to)
		var mp: Vector2 = drag.get_global_mouse_position()
		mouse = [mp.x, mp.y]
		if mp.distance_to(to) > 1.0:
			fail.append("mouse %s != %s" % [str(mp), str(to)])
	else:
		if c == "mixed":
			var uids: Array[int] = [lead.uid, last.uid]
			drag._grab_group(view, uids, lead, Vector2(0.5, 0.5) * InventoryView.CELL)
		else:
			F._grab(rig, lead)
		drag.update_preview(to)
	# 松手前探针
	var held_v: ItemInstance = drag._inst
	var held: int = (held_v as ItemInstance).uid if held_v is ItemInstance else -1
	var gd: bool = drag.is_group_drag()
	var bl_v: bool = drag.bagless_cell_at(to)
	var pok: bool = view.preview_ok()
	var dok: bool = drag.drop_ok_at(to)
	var probe: Dictionary = {"view_at": _who(drag.view_at(to), view, ground), "bagless_cell_at": bl_v, "drop_view_at": _who(drag.drop_view_at(to), view, ground), "preview_ok": pok, "drop_ok_at": dok}
	var got: Dictionary = {"raw": "board" if probe["view_at"] == "view" else "outside", "bagless": bl_v, "effective": "board" if probe["drop_view_at"] == "view" else "outside"}
	var holding: Dictionary = _snap(tracked, board, stash)
	var held_ids: Array[int] = []
	if gd:
		for member: ItemInstance in drag.group_items():
			held_ids.append(member.uid)
	elif held >= 0:
		held_ids.append(held)
		if content != null and drag._payload.get("contents", []).has(content):
			held_ids.append(content.uid)
	holding["held_uids"] = held_ids
	if board.item_count() + stash.item_count() + held_ids.size() != tracked.size():
		fail.append("held_count")
	for member: ItemInstance in members:
		if held_ids.count(member.uid) != 1 or board.has_item(member.uid) or stash.has_item(member.uid):
			fail.append("held_identity %d" % member.uid)
	var expected_ok: bool = dest != "restore" or c == "cancel"
	if dok != expected_ok or pok != (dest == "board"):
		fail.append("preview_destination")
	if board.is_covered(target) != covered:
		fail.append("coverage")
	if held == lead.uid:
		for k: String in ["raw", "bagless", "effective"]:
			if str(got[k]) != str(want.get(k)):
				fail.append("probe %s got %s want %s" % [k, str(got[k]), str(want.get(k))])
		if gd != (members.size() > 1):
			fail.append("is_group_drag %s" % str(gd))
	else:
		fail.append("not holding lead (held %d)" % held)
	# 松手或取消
	if mode == "push":
		if c == "cancel":
			_btn(to, MOUSE_BUTTON_RIGHT, true)
			_btn(to, MOUSE_BUTTON_RIGHT, false)
			_btn(to, MOUSE_BUTTON_LEFT, false)
		else:
			_btn(to, MOUSE_BUTTON_LEFT, false)
	else:
		if c == "cancel":
			drag.cancel()
		else:
			drag.drop_at(to)
	var after: Dictionary = _snap(tracked, board, stash)
	if dest == "restore" and before != after:
		fail.append("restore_snapshot")
	# 断言：唯一身份、目标位置、还原、内容相对移动、组不拆分
	var a_items: Dictionary = after["items"]
	var whs: Dictionary = {}
	var lead0: Vector2i = orig[lead.uid]
	for t: Variant in tracked:
		var ti: ItemInstance = t
		var s: Dictionary = a_items[str(ti.uid)]
		var wh: String = s["where"]
		var o0: Vector2i = orig[ti.uid]
		var r0: int = rots[ti.uid]
		if wh != "board" and wh != "stash":
			fail.append("identity %d %s" % [ti.uid, wh])
		var want_w: String = "stash" if ti == filler else "board"
		var want_o: Vector2i = o0
		if members.has(ti):
			whs[wh] = true
			if dest == "ground":
				want_w = "stash"
			elif dest == "board":
				want_o = target + (o0 - lead0)
		elif ti == content and dest == "board":
			want_o = o0 + (target - lead0)
		if wh != want_w:
			fail.append("uid %d at %s want %s" % [ti.uid, wh, want_w])
		elif want_w == "board" and (ti.origin != want_o or ti.rotation != r0):
			fail.append("uid %d origin %s rot %d want %s rot %d" % [ti.uid, str(ti.origin), ti.rotation, str(want_o), r0])
		if wh == "stash" and ti.rotation != r0:
			fail.append("rotation %d" % ti.uid)
	if drag.is_dragging() or board.item_count() + stash.item_count() != tracked.size():
		fail.append("final_count")
	if whs.size() > 1:
		fail.append("partial group")
	var ev: Array = _events.duplicate(true)
	var started: int = 0
	var finished: int = 0
	var dropped: int = 0
	for e: Variant in ev:
		var ea: Array = e
		if ea[0] == "started":
			started += 1
		elif ea[0] == "finished":
			finished += 1
			if bool(ea[2]):
				dropped += 1
		if ea[1] != lead.uid:
			fail.append("event_uid")
	if finished != 1:
		fail.append("drag_finished x%d" % finished)
	if started != 1:
		fail.append("drag_started x%d" % started)
	if (dest != "restore") != (dropped > 0):
		fail.append("dropped events %d for %s" % [dropped, dest])
	InventoryView.set_focused(_saved_focus, self)
	F._free(rig)
	return {"mode": mode, "route": want, "dest": dest, "target": [target.x, target.y], "covered": covered, "slots": free_slots, "members": mdicts, "requested": str(to), "mouse": mouse, "held": held, "group_drag": gd, "probe": probe, "compare": got, "events": ev, "before": before, "holding": holding, "after": after, "fail": fail}


# 快照：位置、原点、旋转、仓位、计数
func _snap(items: Array, board: GridInventory, stash: ItemStash) -> Dictionary:
	var out: Dictionary = {"board_count": board.item_count(), "stash_count": stash.item_count()}
	var rows: Dictionary = {}
	for t: Variant in items:
		var ti: ItemInstance = t
		var bv: Variant = board.get_item(ti.uid)
		var sv: Variant = stash.get_item(ti.uid)
		var on_b: bool = bv != null
		var on_s: bool = sv != null
		var wh: String = "none"
		if (on_b and bv != ti) or (on_s and sv != ti):
			wh = "alias"
		elif on_b and on_s:
			wh = "both"
		elif on_b:
			wh = "board"
		elif on_s:
			wh = "stash"
		var sp: Variant = stash.spot_of(ti.uid) if on_s else null
		rows[str(ti.uid)] = {"where": wh, "origin": [ti.origin.x, ti.origin.y], "rot": ti.rotation, "spot": str(sp)}
	out["items"] = rows
	return out


func _who(n: Variant, view: InventoryView, ground: GroundLayer) -> String:
	if n == null:
		return "null"
	if typeof(n) != TYPE_OBJECT:
		return str(n)
	var o: Object = n
	if o == view:
		return "view"
	if o == ground:
		return "ground"
	return o.get_class()
