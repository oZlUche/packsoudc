extends SceneTree

const Model = preload("res://core/run/mod_667/throw_velocity.gd")
const RELEASE: Vector2 = Vector2(800.0, 320.0)
const NOW: float = 5.0
const ITEMS: Array[StringName] = [&"knife", &"ironwood_branch"]
const WEIGHTS: Dictionary = {&"knife": 6, &"ironwood_branch": 4}
const CASES: Array[String] = ["dt_9ms", "dt_10ms", "dt_90ms", "dt_91ms", "samples_10", "stop", "reverse", "below_015h", "exact_015h", "diagonal_cap"]

# 可控时间的拖拽层：固定模式强制时间，实时模式取真实时钟
class TimedDrag extends DragLayer:
	var forced: float = -1.0
	var last_time: float = -1.0
	var last_hand: Vector2 = Vector2.ZERO
	var last_point: Vector2 = Vector2.INF
	var last_samples: Array = []
	var calls: int = 0

	func release_velocity(global_pos: Vector2, t_sec: float = -1.0) -> Vector2:
		var t: float = t_sec
		if t < 0.0:
			t = forced if forced >= 0.0 else Time.get_ticks_usec() / 1000000.0
		# 释放瞬间拷贝样本
		last_samples = (self._motion as Array).duplicate(true)
		last_point = global_pos
		last_time = t
		last_hand = super.release_velocity(global_pos, t)
		calls += 1
		return last_hand

var _elapsed: float = 0.0
var _done: bool = false
var _db: ItemDatabase = null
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

func _initialize() -> void:
	call_deferred("_main")

# 看门狗
func _process(delta: float) -> bool:
	_elapsed += delta
	if not _done and _elapsed > 120.0:
		_done = true
		print(JSON.stringify({"ok": false, "error": "watchdog_timeout"}))
		quit(1)
	return false

func _main() -> void:
	_saved_focus = InventoryView.focused
	_db = TestSupport.load_content().items
	var rounds: Array = []
	for r: int in 2:
		ItemInstance.reset_uid_counter()
		rounds.append(await _round())
	InventoryView.set_focused(_saved_focus, self)
	var ok: bool = true
	var first_fail: Variant = null
	for r: int in rounds.size():
		if rounds[r]["fixed"].size() != 50 or rounds[r]["live"].size() != 2:
			ok = false
			first_fail = {"round": r, "error": "incomplete"}
		for key: String in ["fixed", "live"]:
			for row: Dictionary in rounds[r][key]:
				if not row["ok"]:
					ok = false
					if first_fail == null:
						first_fail = {"round": r, "row": row}
	# 两轮对比：固定行完全一致，实时行只比不变量
	var diff: Variant = null
	var fa: Array = rounds[0]["fixed"]
	var fb: Array = rounds[1]["fixed"]
	if fa.size() != fb.size():
		diff = {"kind": "fixed_size", "a": fa.size(), "b": fb.size()}
	else:
		for i: int in fa.size():
			if JSON.stringify(fa[i], "", true, true) != JSON.stringify(fb[i], "", true, true):
				diff = {"kind": "fixed_row", "index": i, "a": fa[i], "b": fb[i]}
				break
	if diff == null:
		var la: Array = rounds[0]["live"].map(func(x: Dictionary) -> Array: return [x["item"], x["ok"], x["branch_host"]])
		var lb: Array = rounds[1]["live"].map(func(x: Dictionary) -> Array: return [x["item"], x["ok"], x["branch_host"]])
		if la != lb:
			diff = {"kind": "live_invariants", "a": la, "b": lb}
	if diff != null:
		ok = false
	print(JSON.stringify({"ok": ok, "first_failure": first_fail, "round_difference": diff, "rounds": rounds}, "", true, true))
	_done = true
	quit(0 if ok else 1)

func _round() -> Dictionary:
	var fixed: Array = []
	var uids: Dictionary = {}
	for h: float in [800.0, 1000.0]:
		for id: StringName in ITEMS:
			for c: String in CASES:
				fixed.append(_fixed_case(h, id, c, uids))
		fixed.append(_cancel_case(h, uids))
		for id: StringName in ITEMS:
			for rot: int in [0, 1]:
				fixed.append(_ground_case(h, id, rot, uids))
	var live: Array = await _live_rows(uids)
	return {"fixed": fixed, "live": live}

# 每个用例全新装配
func _rig(h: float) -> Dictionary:
	var stash := ItemStash.new(2, 0)
	var board := GridInventory.new(Vector2i(4, 4), 1, false)
	var view := InventoryView.new()
	view.inventory = board
	view.size = Vector2(board.size) * InventoryView.CELL
	view.auto_tooltip = false
	var ground := GroundLayer.new()
	ground.fills_screen = true
	ground.stash = stash
	ground.size = Vector2(1600.0, h)
	ground._sync_norms()
	var drag := TimedDrag.new()
	drag.register_view(view)
	drag.register_view(ground)
	drag.stash = stash
	drag.drop_outside_to_stash = true
	return {"stash": stash, "board": board, "view": view, "ground": ground, "drag": drag}

func _free_rig(rig: Dictionary) -> void:
	for k: String in ["drag", "view", "ground"]:
		var n: Node = rig[k]
		if is_instance_valid(n):
			n.free()

func _new_item(id: StringName, uids: Dictionary, diffs: Array) -> ItemInstance:
	var def: ItemDef = _db.get_def(id)
	var inst: ItemInstance = ItemInstance.create(def)
	if uids.has(inst.uid):
		diffs.append("dup_uid:%d" % inst.uid)
	uids[inst.uid] = true
	if ItemWeight.of(def) != int(WEIGHTS[id]) or int(def.cell_count()) != 2:
		diffs.append("def_mismatch:%s" % id)
	return inst

func _factor(def: ItemDef) -> float:
	return 1.0 / (1.0 + float(ItemWeight.of(def)) / float(def.cell_count()) / 2.0)

# 生成固定样本
func _specs(c: String, h: float, f: float) -> Array[Dictionary]:
	var s: Array[Dictionary] = []
	match c:
		"dt_9ms": s.append({"t": NOW - 0.009, "p": RELEASE - Vector2(60.0, 0.0)})
		"dt_10ms": s.append({"t": 0.0, "p": RELEASE - Vector2(60.0, 0.0)})
		"dt_90ms": s.append({"t": NOW - 0.090, "p": RELEASE - Vector2(300.0, 0.0)})
		"dt_91ms": s.append({"t": NOW - 0.091, "p": RELEASE - Vector2(300.0, 0.0)})
		"samples_10":
			for i: int in 10:
				s.append({"t": NOW - 0.1 + 0.01 * i, "p": RELEASE - Vector2(20.0, 5.0) * float(10 - i)})
		"stop":
			s.append({"t": NOW - 0.2, "p": RELEASE - Vector2(500.0, 0.0)})
			s.append({"t": NOW - 0.15, "p": RELEASE - Vector2(250.0, 0.0)})
			s.append({"t": NOW - 0.06, "p": RELEASE})
			s.append({"t": NOW - 0.02, "p": RELEASE})
		"reverse":
			s.append({"t": NOW - 0.2, "p": RELEASE - Vector2(400.0, 0.0)})
			s.append({"t": NOW - 0.08, "p": RELEASE + Vector2(240.0, 0.0)})
			s.append({"t": NOW - 0.04, "p": RELEASE + Vector2(120.0, 0.0)})
		"below_015h":
			s.append({"t": NOW - 0.05, "p": RELEASE - Vector2((0.15 * h - 0.5) / f * 0.05, 0.0)})
		"exact_015h":
			s.append({"t": NOW - 0.05, "p": RELEASE - Vector2(0.15 * h / f * 0.05, 0.0)})
		"diagonal_cap":
			var dir: Vector2 = Vector2(1.0, -1.0).normalized()
			s.append({"t": NOW - 0.05, "p": RELEASE - dir * (2.0 * h) / f * 0.05})
	return s

func _fixed_case(h: float, id: StringName, c: String, uids: Dictionary) -> Dictionary:
	var diffs: Array = []
	var rig: Dictionary = _rig(h)
	var board: GridInventory = rig["board"]
	var view: InventoryView = rig["view"]
	var drag: TimedDrag = rig["drag"]
	var inst: ItemInstance = _new_item(id, uids, diffs)
	var def: ItemDef = _db.get_def(id)
	board.place(inst, Vector2i.ZERO)
	view.grab_requested.emit(view, inst.uid, Vector2.ONE * InventoryView.CELL * 0.5)
	var row: Dictionary = {"mode": "fixed", "case": c, "item": String(id), "h": h, "uid": inst.uid}
	var input_samples := _specs(c, h, _factor(def))
	row["input_samples"] = _j(input_samples)
	for s: Dictionary in input_samples:
		drag.record_motion(s["p"], s["t"])
	row["motion_size"] = (drag._motion as Array).size()
	if row["motion_size"] != mini(input_samples.size(), 8) or drag._motion != input_samples.slice(maxi(0, input_samples.size()-8)):
		diffs.append("motion_cap")
	drag.forced = 0.01 if c == "dt_10ms" else NOW
	row["retained"] = _j(drag._motion)
	if not drag.drop_at(RELEASE):
		diffs.append("drop_rejected")
	_collect(row, rig, inst, def, input_samples, RELEASE, h, false, diffs)
	_free_rig(rig)
	return row

# 取消后换物品，样本不得残留
func _cancel_case(h: float, uids: Dictionary) -> Dictionary:
	var diffs: Array = []
	var rig: Dictionary = _rig(h)
	var board: GridInventory = rig["board"]
	var view: InventoryView = rig["view"]
	var drag: TimedDrag = rig["drag"]
	var a: ItemInstance = _new_item(&"knife", uids, diffs)
	var b: ItemInstance = _new_item(&"ironwood_branch", uids, diffs)
	board.place(a, Vector2i.ZERO)
	board.place(b, Vector2i(1, 0))
	view.grab_requested.emit(view, a.uid, Vector2.ONE * InventoryView.CELL * 0.5)
	drag.record_motion(RELEASE - Vector2(400.0, 0.0), NOW - 0.05)
	var prior: Array = drag._motion.duplicate(true)
	drag.cancel()
	if board.get_item(a.uid) != a or a.origin != Vector2i.ZERO or not drag._motion.is_empty():
		diffs.append("cancel_not_restored")
	var row: Dictionary = {"mode": "fixed", "case": "cancel_then_other", "item": "ironwood_branch", "h": h, "uid": b.uid, "cancel_uid": a.uid}
	row["cancel_samples"] = _j(prior)
	row["motion_after_cancel"] = (drag._motion as Array).size()
	view.grab_requested.emit(view, b.uid, Vector2(1.5, 0.5) * InventoryView.CELL)
	row["motion_after_grab"] = (drag._motion as Array).size()
	if row["motion_after_grab"] != 0:
		diffs.append("motion_carried")
	drag.forced = NOW
	var samples: Array = (drag._motion as Array).duplicate(true)
	if not drag.drop_at(RELEASE) or board.get_item(a.uid) != a:
		diffs.append("swap_identity")
	_collect(row, rig, b, _db.get_def(&"ironwood_branch"), samples, RELEASE, h, false, diffs)
	_free_rig(rig)
	return row

# 从地面拾起，原地放回 vs 旋转后放下
func _ground_case(h: float, id: StringName, rot: int, uids: Dictionary) -> Dictionary:
	var diffs: Array = []
	var rig: Dictionary = _rig(h)
	var stash: ItemStash = rig["stash"]
	var ground: GroundLayer = rig["ground"]
	var drag: TimedDrag = rig["drag"]
	var inst: ItemInstance = _new_item(id, uids, diffs)
	var uid: int = inst.uid
	stash.insert(inst, -1, Vector2(0.5, 0.4))
	stash.landing_from[uid] = false
	ground._scan()
	var row: Dictionary = {"mode": "fixed", "case": "ground_rot%d" % rot, "item": String(id), "h": h, "uid": uid}
	row["setup_consumed"] = not stash.landing_from.has(uid)
	if not row["setup_consumed"]:
		diffs.append("setup_not_consumed")
	var gp: Vector2 = ground.item_rect(uid).position + Vector2.ONE * InventoryView.CELL * 0.5
	ground.grab_requested.emit(ground, uid, gp)
	ground._scan()
	row["absent_while_dragged"] = not ground._known.has(uid) and not stash.has_item(uid) and drag._inst == inst
	if not row["absent_while_dragged"]:
		diffs.append("present_while_dragged")
	drag.record_motion(gp - Vector2(300.0, 0.0), NOW - 0.05)
	if rot != 0:
		drag.rotate_dragged(1)
	drag.forced = NOW
	var samples: Array = (drag._motion as Array).duplicate(true)
	if not drag.drop_at(gp):
		diffs.append("ground_drop_rejected")
	row["point"] = _j(gp)
	_collect(row, rig, inst, _db.get_def(id), samples, gp, h, rot == 0, diffs)
	_free_rig(rig)
	return row

# 实时输入：每物品一例
func _live_rows(uids: Dictionary) -> Array:
	var rows: Array = []
	var cal_ok: bool = await _calibrate()
	for id: StringName in ITEMS:
		var diffs: Array = []
		var row: Dictionary = {"mode": "live", "item": String(id), "calibrated": cal_ok, "calibration": _j(_calibration), "branch_host": ""}
		if not cal_ok:
			diffs.append("calibration_failed")
			row["diffs"] = diffs
			row["ok"] = false
			rows.append(row)
			continue
		var rig: Dictionary = _rig(800.0)
		var board: GridInventory = rig["board"]
		var view: InventoryView = rig["view"]
		var ground: GroundLayer = rig["ground"]
		var drag: TimedDrag = rig["drag"]
		var inst: ItemInstance = _new_item(id, uids, diffs)
		board.place(inst, Vector2i.ZERO)
		root.add_child(ground)
		root.add_child(view)
		root.add_child(drag)
		await process_frame
		await process_frame
		var h: float = ground.get_viewport_rect().size.y
		ground._sync_norms()
		row["h"] = h
		row["uid"] = inst.uid
		var vp: Vector2 = root.get_visible_rect().size
		var src: Vector2 = view.global_position + Vector2.ONE * InventoryView.CELL * 0.5
		var rel: Vector2 = Vector2(minf(RELEASE.x, vp.x - 20.0), minf(RELEASE.y, vp.y - 20.0))
		_motion(src, false)
		_btn(src, MOUSE_BUTTON_LEFT, true)
		await process_frame
		_motion(src.lerp(rel, 0.5))
		await create_timer(0.035).timeout
		_motion(rel)
		row["mouse_err"] = root.get_mouse_position().distance_to(rel)
		if row["mouse_err"] > 1.0:
			diffs.append("mouse_off")
		_btn(rel, MOUSE_BUTTON_LEFT, false)
		# 不等待，立即采集
		if drag.calls == 0:
			diffs.append("no_release_velocity")
			drag.last_point = rel
		if drag.last_samples.is_empty():
			diffs.append("no_samples")
		if drag.last_point.distance_to(rel) > 1.0:
			diffs.append("release_point_off")
		_collect(row, rig, inst, _db.get_def(id), drag.last_samples, drag.last_point, h, false, diffs)
		for k: String in ["drag", "view", "ground"]:
			(rig[k] as Node).queue_free()
		await process_frame
		rows.append(row)
	return rows

# 采集宿主结果并与模型比较
func _collect(row: Dictionary, rig: Dictionary, item: ItemInstance, def: ItemDef, samples: Array, point: Vector2, h: float, put_back: bool, diffs: Array) -> void:
	var stash: ItemStash = rig["stash"]
	var ground: GroundLayer = rig["ground"]
	var drag: TimedDrag = rig["drag"]
	var uid: int = item.uid
	var now: float = drag.last_time if drag.calls > 0 else drag.forced
	row["samples"] = _j(samples)
	row["now"] = now
	row["vel_calls"] = drag.calls
	row["host_hand"] = _j(drag.last_hand)
	row["point"] = _j(point)
	row["weight"] = ItemWeight.of(def)
	row["density_factor"] = GroundLayer.throw_factor(def)
	var board: GridInventory = rig["board"]
	var has_landing: bool = stash.landing_from.has(uid)
	row["counts"] = [board.item_count(), stash.item_count()]
	if stash.get_item(uid) != item or board.has_item(uid) or drag.is_dragging() or stash.item_count() != 1 or board.item_count() != int(row.has("cancel_uid")):
		diffs.append("identity")
	if drag.calls != (0 if put_back else 1):
		diffs.append("velocity_call_count")
	if put_back:
		if not is_same(stash.landing_from.get(uid), true):
			diffs.append("not_in_place")
	elif not _approx(stash.landing_from.get(uid), point - Vector2.ONE * InventoryView.CELL * 0.5):
		diffs.append("release_origin")
	var stash_origin: Variant = stash.landing_from.get(uid)
	row["landing_from"] = _j(stash.landing_from.get(uid, null))
	var lv: Variant = stash.landing_vel.get(uid, null)
	row["landing_vel"] = _j(lv)
	row["motion_cleared"] = (drag._motion as Array).is_empty()
	var m: Dictionary = Model.new().predict(samples, point, now, ItemWeight.of(def), int(def.cell_count()), h, put_back)
	row["model"] = _j(m)
	ground._scan()
	var body: Dictionary = (ground._bodies.get(uid, {}) as Dictionary).duplicate(true)
	var land: Dictionary = (ground._landing.get(uid, {}) as Dictionary).duplicate(true)
	var first: Dictionary = {"vel": _j(body.get("vel")), "thrown": body.get("thrown"), "in_place": land.get("in_place"), "pos": _j(ground.item_rect(uid).position)}
	row["first"] = first
	row["after_scan"] = [stash.landing_from.has(uid), stash.landing_vel.has(uid)]
	var original: Dictionary = ground._bodies.get(uid, ground._landing.get(uid, {}))
	var consumed: bool = not stash.landing_from.has(uid) and not stash.landing_vel.has(uid)
	ground._scan()
	var body2: Dictionary = (ground._bodies.get(uid, {}) as Dictionary)
	var land2: Dictionary = (ground._landing.get(uid, {}) as Dictionary)
	var second: Dictionary = {"vel": _j(body2.get("vel")), "thrown": body2.get("thrown"), "in_place": land2.get("in_place"), "pos": _j(ground.item_rect(uid).position)}
	row["second"] = second
	row["no_replay"] = is_same(original, ground._bodies.get(uid, ground._landing.get(uid))) and not stash.landing_vel.has(uid) and JSON.stringify(second, "", true, true) == JSON.stringify(first, "", true, true) and not stash.landing_from.has(uid)
	var hb: String = "put_back" if land.get("in_place", false) == true else ("throw" if body.get("thrown", false) == true else "fall")
	row["branch_host"] = hb
	if m.is_empty():
		diffs.append("model_empty")
	else:
		if hb != m["branch"]:
			diffs.append("branch:%s!=%s" % [hb, m["branch"]])
		if not is_equal_approx(GroundLayer.throw_factor(def), float(m["factor"])):
			diffs.append("density")
		var scaled: Vector2 = m["scaled"]
		if (scaled == Vector2.ZERO and lv != null) or (scaled != Vector2.ZERO and not _approx(lv, scaled)):
			diffs.append("landing_vel")
		if m["branch"] == "throw" and not _approx(body.get("vel"), m["velocity"]):
			diffs.append("body_vel")
		if not put_back and drag.calls > 0 and not _approx(drag.last_hand, m["hand"]):
			diffs.append("hand")
	if not has_landing:
		diffs.append("no_landing_entries")
	if hb == "throw":
		if not land.is_empty() or not _approx(body.get("pos"), stash_origin):
			diffs.append("throw_first_position")
	elif land.is_empty() or not body.is_empty():
		diffs.append("missing_or_mixed_fall")
	if row.get("case", "") == "exact_015h" and hb != "throw":
		diffs.append("exact_threshold")
	if row.get("case", "") == "below_015h" and hb != "fall":
		diffs.append("below_threshold")
	if not row["motion_cleared"]:
		diffs.append("motion_not_cleared")
	if not consumed:
		diffs.append("not_consumed")
	if not row["no_replay"]:
		diffs.append("replay")
	ground.advance_landing(1.0 / 60.0)
	ground.advance_bumps(1.0 / 60.0)
	row["frame_1"] = {"position": _j(ground.item_rect(uid).position), "velocity": _j(ground._bodies.get(uid, {}).get("vel")), "landing": ground.is_landing(uid)}
	if stash.get_item(uid) != item or board.has_item(uid):
		diffs.append("identity_after_frame")
	row["diffs"] = diffs
	row["ok"] = diffs.is_empty()

func _approx(a: Variant, b: Variant) -> bool:
	if not (a is Vector2) or not (b is Vector2):
		return false
	return (a as Vector2).distance_to(b) <= 0.01 + 0.0001 * (b as Vector2).length()

# 转为可 JSON 的原始证据
func _j(v: Variant) -> Variant:
	match typeof(v):
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [v.x, v.y]
		TYPE_STRING_NAME:
			return String(v)
		TYPE_FLOAT:
			return v if is_finite(v) else str(v)
		TYPE_DICTIONARY:
			var o: Dictionary = {}
			for k: Variant in v:
				o[str(k)] = _j(v[k])
			return o
		TYPE_ARRAY:
			var a: Array = []
			for e: Variant in v:
				a.append(_j(e))
			return a
		TYPE_OBJECT:
			return str(v)
	return v
