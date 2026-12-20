extends SceneTree
# MOD-672 交接采集器：两轮、十种模式、真实视口注入

const Model := preload("res://core/run/mod_672/handoff_plan.gd")
const RELEASE := Vector2(800, 320)
const POS_A := Vector2(20, 80)
const POS_B := Vector2(500, 80)
const CELL_PX := 60.0
const MODES: Array[String] = ["place", "same_cancel", "space_cancel", "full_cancel", "disconnected", "pair", "disabled", "locked", "pinned", "reject_second"]
const CONSTRUCTED: Array[String] = ["disconnected", "reject_second"]

# 拒收第二件的地面：只记录原始类型，避免循环引用
class RejectStash extends ItemStash:
	func _init() -> void:
		super(3, 1)

	var attempts: Array = []
	var removed: Array = []

	func admit(inst: ItemInstance) -> bool:
		var ok: bool = super.admit(inst)
		attempts.append([inst.uid, ok])
		return ok

	func remove(uid: int) -> ItemInstance:
		removed.append(uid)
		return super.remove(uid)

var _input_map := Transform2D.IDENTITY
var _calibration: Dictionary = {}
var _elapsed := 0.0
var _db: ItemDatabase
var _events: Array = []
var _active_drag: DragLayer
var _callback_hand: Array = []

func _trace_hand() -> void:
	_callback_hand.append(_active_drag._inst.uid if _active_drag._inst != null else 0)

func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > 180.0:
		printerr("MOD-672 watchdog_timeout")
		quit(1)
	return false

func _initialize() -> void:
	main.call_deferred()

func main() -> void:
	_db = TestSupport.load_content().items
	var old: ItemInstance = InventoryView.focused
	var rounds: Array = []
	var unexpected: bool = false
	for r: int in 2:
		ItemInstance.reset_uid_counter()
		var cal: bool = await _calibrate()
		if not cal:
			unexpected = true
		var live: Dictionary = {}
		var built: Dictionary = {}
		var first: String = "" if cal else "calibration"
		var risks: Array = []
		for m: String in MODES:
			var res: Dictionary = await _run_mode(m)
			if m in CONSTRUCTED:
				built[m] = res
			else:
				live[m] = res
			var fails: Array = res["fails"]
			if not fails.is_empty():
				unexpected = true
				if first == "":
					first = "%s:%s" % [m, fails[0]]
			risks.append_array(res["risks"])
		rounds.append({"round": r, "calibrated": cal, "calibration": _calibration.duplicate(true), "live": live, "constructed": built, "first_diff": first, "risks": risks})
	InventoryView.set_focused(old, self)
	# 轮次比较：去掉轮号后逐项对比
	var c0: Dictionary = (rounds[0] as Dictionary).duplicate(true)
	var c1: Dictionary = (rounds[1] as Dictionary).duplicate(true)
	c0.erase("round")
	c1.erase("round")
	var round_diff: String = _diff(c0, c1, "")
	if round_diff != "":
		unexpected = true
	var evidence: Dictionary = {"id": "MOD-672", "rounds": rounds, "rounds_equal": round_diff == "", "round_first_diff": round_diff, "risks": rounds[0]["risks"], "unexpected": unexpected}
	print(JSON.stringify(evidence, "", true))
	quit(1 if unexpected else 0)

func _run_mode(mode: String) -> Dictionary:
	var single: bool = mode in Model.SINGLE_MODES
	var fails: Array[String] = []
	var risks: Array[String] = []
	var size_a := Vector2i(1, 1)
	var size_b := Vector2i(1, 1)
	if single:
		if mode == "same_cancel":
			size_a = Vector2i(2, 1)
		elif mode in ["place", "space_cancel"]:
			size_b = Vector2i(2, 1)
	else:
		size_a = Vector2i(1, 2)
		size_b = Vector2i(5, 5)
	var a := GridInventory.new(size_a, 1, false)
	var b := GridInventory.new(size_b, 2, false)
	var va: InventoryView = _view(a, POS_A)
	var vb: InventoryView = _view(b, POS_B)
	var drag := DragLayer.new()
	drag.register_view(va)
	drag.register_view(vb)
	root.add_child(drag)
	await _frames()
	var stash: ItemStash = null
	if mode == "reject_second":
		stash = RejectStash.new()
	elif mode != "disconnected":
		stash = ItemStash.new(3, 0)
	drag.stash = stash
	if mode == "disabled":
		drag.displace_to_stash = false
	_active_drag = drag
	_callback_hand.clear()
	drag.drag_started.connect(_on_start)
	drag.drag_finished.connect(_on_finish)
	drag.items_displaced.connect(_on_displaced)
	# 布置物品
	var inc: ItemInstance
	var victims: Array[ItemInstance] = []
	var dst_view: InventoryView = vb
	var dst_cell := Vector2i.ZERO
	var setup: bool = true
	if single:
		inc = ItemInstance.create(_db.get_def(&"wild_berry"))
		var v := ItemInstance.create(_db.get_def(&"ale"))
		victims.append(v)
		setup = a.place(inc, Vector2i.ZERO, 0)
		if mode == "same_cancel":
			setup = a.place(v, Vector2i(1, 0), 0) and setup
			dst_view = va
			dst_cell = Vector2i(1, 0)
		else:
			setup = b.place(v, Vector2i.ZERO, 0) and setup
	else:
		inc = ItemInstance.create(_db.get_def(&"knife"))
		var ale := ItemInstance.create(_db.get_def(&"ale"))
		var berry := ItemInstance.create(_db.get_def(&"wild_berry"))
		victims.append(ale)
		victims.append(berry)
		setup = a.place(inc, Vector2i.ZERO, 0)
		setup = b.place(ale, Vector2i(2, 1), 1) and setup
		setup = b.place(berry, Vector2i(2, 2), 3) and setup
		dst_cell = Vector2i(2, 1)
		if mode == "locked":
			victims[1].set_stone(true)
		elif mode == "pinned":
			victims[1].set_pinned(true, true)
	if not setup:
		fails.append("setup")
	# 移动前抓取原始原点，生成计划
	var uids: Array = [inc.uid]
	var vinfo: Array = []
	for v: ItemInstance in victims:
		uids.append(v.uid)
		vinfo.append({"uid": v.uid, "origin": v.origin})
	var plan: Dictionary = Model.plan(inc.uid, vinfo, mode, vb.global_position, CELL_PX)
	var expect: Dictionary = _expect(mode, inc.uid, victims)
	_events.clear()
	var snaps: Dictionary = {}
	snaps["before"] = _snap(a, b, stash, drag, uids)
	var src: Vector2 = _center(va, Vector2i.ZERO)
	var dst: Vector2 = _center(dst_view, dst_cell)
	_motion(src, false)
	_btn(src, MOUSE_BUTTON_LEFT, true)
	await process_frame
	_motion(dst, true)
	await _frames()
	var preview: Array = _sorted(dst_view._preview_victims)
	var preview_ok: bool = dst_view.preview_ok()
	var cursor_error := root.get_mouse_position().distance_to(dst)
	if cursor_error > 1.0 or not dst_view._preview_on:
		fails.append("cursor_or_preview_off")
	if preview_ok != (not (plan["preview"] as Array).is_empty()):
		fails.append("preview_validity")
	var preview_matches: bool = _js(preview) == _js(plan["preview"])
	if not preview_matches:
		fails.append("preview")
	snaps["held"] = _snap(a, b, stash, drag, uids)
	_btn(dst, MOUSE_BUTTON_LEFT, false)
	snaps["immediate"] = _snap(a, b, stash, drag, uids)
	await _frames()
	snaps["released"] = _snap(a, b, stash, drag, uids)
	if single:
		var held_uid: int = drag._inst.uid if drag._inst != null else -1
		if _js(_events) != _js((plan["events"] as Array).slice(0, 4)):
			fails.append("handoff_order")
		if not is_same(drag._inst, victims[0]) or drag._source != dst_view.inventory:
			fails.append("handoff_identity")
		if held_uid != victims[0].uid:
			fails.append("hand_not_victim")
		if mode == "place":
			var p: Vector2 = _center(vb, Vector2i(1, 0))
			_motion(p, false)
			_btn(p, MOUSE_BUTTON_LEFT, true)
			await process_frame
			_btn(p, MOUSE_BUTTON_LEFT, false)
		else:
			# 原拖拽左键已经松开，右键取消时不模拟按住左键。
			for down: bool in [true, false]:
				var right := InputEventMouseButton.new()
				right.button_index = MOUSE_BUTTON_RIGHT
				right.button_mask = MOUSE_BUTTON_MASK_RIGHT if down else 0
				right.pressed = down
				_send(right, dst)
		await _frames()
	snaps["resolved"] = _snap(a, b, stash, drag, uids)
	await process_frame
	snaps["next"] = _snap(a, b, stash, drag, uids)
	var events: Array = _events.duplicate(true)
	var hands := _callback_hand.duplicate()
	var expected_hands: Array = [inc.uid, 0]
	if single:
		expected_hands.append_array([victims[0].uid, victims[0].uid, 0])
	elif mode == "pair":
		expected_hands.append(0)
	if hands != expected_hands:
		fails.append("callback_hand")
	_callback_hand.clear()
	if _js(events) != _js(plan["events"]):
		fails.append("events")
	# 手部检查
	var want_hand: Dictionary = {"before": [], "held": [inc.uid], "released": [victims[0].uid] if single else [], "resolved": [], "next": []}
	want_hand["immediate"] = want_hand["released"]
	for step: String in want_hand.keys():
		if _js(snaps[step]["hand"]) != _js(want_hand[step]):
			fails.append("hand:%s" % step)
	# 审计：断连缺失作为显式风险，不算通过也不算意外
	var v0: int = victims[0].uid
	for step: String in snaps.keys():
		var au: Array = snaps[step]["audit"]
		if au.is_empty():
			continue
		if mode == "disconnected" and step in ["resolved", "next"] and _js(au) == _js(["missing:%d" % v0]):
			var label: String = "disconnected:missing_uid:%d" % v0
			if not risks.has(label):
				risks.append(label)
			continue
		fails.append("audit:%s:%s" % [step, _js(au)])
	if not single and mode != "pair" and stash != null and not stash.items().is_empty():
		fails.append("unexpected_ground")
	if not single and _js(snaps["immediate"]["where"]) != _js(expect):
		fails.append("immediate_route")
	if single and (snaps["released"]["where"][str(inc.uid)] != expect[str(inc.uid)]):
		fails.append("handoff_incoming")
	# 精确路线
	for step: String in ["resolved", "next"]:
		for k: String in expect.keys():
			if _js(snaps[step]["where"][k]) != _js(expect[k]):
				fails.append("route:%s:%s" % [step, k])
	# 实例身份
	var all_insts: Array[ItemInstance] = [inc]
	all_insts.append_array(victims)
	for it: ItemInstance in all_insts:
		var loc: Array = expect[str(it.uid)]
		var g: GridInventory = a if loc[0] == "a" else (b if loc[0] == "b" else null)
		if loc[0] == "stash" and (stash == null or stash.get_item(it.uid) != it or it.container_id != stash.id):
			fails.append("stash_identity:%d" % it.uid)
		if g != null and (g.get_item(it.uid) != it or g.id != it.container_id):
			fails.append("identity:%d" % it.uid)
	# 落点对比：保留首个差异，不改预期
	var landing_diff: String = ""
	var landing: Array = []
	if mode == "pair" and stash != null:
		var plan_landing: Dictionary = plan["landing"]
		var keys: Array = plan_landing.keys()
		keys.sort()
		for u: int in keys:
			var want: Vector2 = plan_landing[u]
			var got: Variant = stash.landing_from.get(u)
			landing.append({"uid": u, "expected": [want.x, want.y], "actual": [got.x, got.y] if got is Vector2 else null})
			if not (got is Vector2 and (got as Vector2).is_equal_approx(want)) and landing_diff == "":
				landing_diff = "landing:%d:%s:%s" % [u, str(want), str(got)]
				fails.append(landing_diff)
	var reject: Dictionary = {}
	if mode == "reject_second":
		var rs := stash as RejectStash
		reject = {"attempts": rs.attempts.duplicate(true), "removed": rs.removed.duplicate(), "stash_empty": stash.items().is_empty()}
		if _js(rs.attempts) != _js([[victims[0].uid, true], [victims[1].uid, false]]):
			fails.append("reject:attempts")
		if _js(rs.removed) != _js([victims[0].uid]):
			fails.append("reject:rollback")
		if not stash.items().is_empty() or not stash.landing_from.is_empty() or not stash.spots.is_empty():
			fails.append("reject:stash_not_empty")
	# 下一次输入：重新抓起来，右键取消，再松左键，应完全复原
	var layout_before: String = _js(snaps["next"]["where"])
	_events.clear()
	var iloc: Array = _where(inc.uid, a, b, stash, drag)
	var regrab_ok: bool = false
	if iloc[0] == "a" or iloc[0] == "b":
		var rv: InventoryView = va if iloc[0] == "a" else vb
		var rp: Vector2 = _center(rv, Vector2i(int(iloc[1]), int(iloc[2])))
		_motion(rp, false)
		_btn(rp, MOUSE_BUTTON_LEFT, true)
		await process_frame
		snaps["regrab"] = _snap(a, b, stash, drag, uids)
		if not is_same(drag._inst, inc) or _js(snaps["regrab"]["audit"]) != _js(snaps["next"]["audit"]):
			fails.append("regrab_ownership")
		_motion(RELEASE, true)
		await _frames()
		_btn(RELEASE, MOUSE_BUTTON_RIGHT, true)
		_btn(RELEASE, MOUSE_BUTTON_RIGHT, false)
		await _frames()
		_btn(RELEASE, MOUSE_BUTTON_LEFT, false)
		await _frames()
		var after: Dictionary = _snap(a, b, stash, drag, uids)
		snaps["regrab_cancel"] = after
		regrab_ok = _js(after["audit"]) == _js(snaps["next"]["audit"]) and _js(after["where"]) == layout_before and (after["hand"] as Array).is_empty() and _js(_events) == _js([["start", inc.uid], ["finish", inc.uid, false]])
	if _callback_hand != [inc.uid, 0]:
		fails.append("regrab_callbacks")
	if not regrab_ok:
		fails.append("regrab")
	var regrab_events: Array = _events.duplicate(true)
	_events.clear()
	drag.queue_free()
	va.queue_free()
	vb.queue_free()
	await _frames()
	_active_drag = null
	return {"mode": mode, "callback_hand": hands, "expected_hand": expected_hands, "input": [[src.x, src.y], [dst.x, dst.y]], "cursor_error": cursor_error, "landing": landing, "uids": uids, "preview": preview, "plan_preview": plan["preview"], "preview_ok": preview_ok, "events": events, "plan_events": plan["events"], "plan_ok": plan["ok"], "plan_route": plan["route"], "expect": expect, "snaps": snaps, "landing_first_diff": landing_diff, "reject": reject, "regrab_ok": regrab_ok, "regrab_events": regrab_events, "fails": fails, "risks": risks}

# 每种模式的最终位置：[区域, x, y, 旋转]
func _expect(mode: String, inc: int, vs: Array[ItemInstance]) -> Dictionary:
	var v0: String = str(vs[0].uid)
	var e: Dictionary = {}
	match mode:
		"place", "space_cancel":
			e = {str(inc): ["b", 0, 0, 0], v0: ["b", 1, 0, 0]}
		"same_cancel":
			e = {str(inc): ["a", 1, 0, 0], v0: ["a", 0, 0, 0]}
		"full_cancel":
			e = {str(inc): ["b", 0, 0, 0], v0: ["stash"]}
		"disconnected":
			e = {str(inc): ["b", 0, 0, 0], v0: ["missing"]}
		"pair":
			e = {str(inc): ["b", 2, 1, 0], v0: ["stash"], str(vs[1].uid): ["stash"]}
		_:
			e = {str(inc): ["a", 0, 0, 0], v0: ["b", 2, 1, 1], str(vs[1].uid): ["b", 2, 2, 3]}
	return e

func _view(inv: GridInventory, pos: Vector2) -> InventoryView:
	var v := InventoryView.new()
	v.inventory = inv
	v.position = pos
	v.size = Vector2(inv.size) * InventoryView.CELL
	v.auto_tooltip = false
	root.add_child(v)
	return v

func _center(view: InventoryView, cell: Vector2i) -> Vector2:
	return view.global_position + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_PX

func _snap(a: GridInventory, b: GridInventory, stash: ItemStash, drag: DragLayer, uids: Array) -> Dictionary:
	var hand: Array = [] if drag._inst == null else [drag._inst.uid]
	var ground: Array = [] if stash == null else _uids(stash.items())
	var ua: Array = _uids(a.items())
	var ub: Array = _uids(b.items())
	var where: Dictionary = {}
	for u: int in uids:
		where[str(u)] = _where(u, a, b, stash, drag)
	return {"events": _events.duplicate(true), "a": ua, "b": ub, "stash": ground, "hand": hand, "where": where, "audit": Model.audit(uids, ua, ub, hand, ground)}

func _where(uid: int, a: GridInventory, b: GridInventory, stash: ItemStash, drag: DragLayer) -> Array:
	var ia: ItemInstance = a.get_item(uid)
	if ia != null:
		return ["a", ia.origin.x, ia.origin.y, ia.rotation]
	var ib: ItemInstance = b.get_item(uid)
	if ib != null:
		return ["b", ib.origin.x, ib.origin.y, ib.rotation]
	if stash != null and stash.has_item(uid):
		return ["stash"]
	if drag._inst != null and drag._inst.uid == uid:
		return ["hand"]
	return ["missing"]

func _uids(arr: Array) -> Array:
	var out: Array = []
	for it: Variant in arr:
		out.append((it as ItemInstance).uid)
	out.sort()
	return out

func _sorted(arr: Array) -> Array:
	var out: Array = []
	for x: Variant in arr:
		out.append(int(x))
	out.sort()
	return out

func _js(v: Variant) -> String:
	return JSON.stringify(v, "", true)

# 首个差异路径，空串表示一致
func _diff(x: Variant, y: Variant, path: String) -> String:
	if x is Dictionary and y is Dictionary:
		var keys: Array = (x as Dictionary).keys()
		for k: Variant in (y as Dictionary).keys():
			if not keys.has(k):
				keys.append(k)
		keys.sort()
		for k: Variant in keys:
			var d: String = _diff((x as Dictionary).get(k), (y as Dictionary).get(k), "%s/%s" % [path, k])
			if d != "":
				return d
		return ""
	return "" if _js(x) == _js(y) else path

func _on_start(uid: int) -> void:
	_trace_hand()
	_events.append(["start", uid])

func _on_finish(uid: int, dropped: bool) -> void:
	_trace_hand()
	_events.append(["finish", uid, dropped])

func _on_displaced(instances: Array, grabbed: bool) -> void:
	var ordered: Array = []
	for it: ItemInstance in instances:
		ordered.append(it.uid)
	_trace_hand()
	_events.append(["displaced", ordered, grabbed])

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
