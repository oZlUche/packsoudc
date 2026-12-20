extends SceneTree
# MOD-669 整组拖拽采集器：两轮确定性对比，输出 JSON 行
const Model := preload("res://core/run/mod_669/group_plan.gd")
const RELEASE := Vector2(800, 320)
const A_POS := Vector2(20, 40)
const B_POS := Vector2(550, 40)
const GRID := Vector2i(8, 7)

var _input_map := Transform2D.IDENTITY
var _calibration: Dictionary = {}
var _elapsed := 0.0
var _batch: Array = []
var _db: ItemDatabase
var _ev: Array[String] = []
var _bad: int = 0

func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > 180.0:
		printerr("MOD-669 watchdog_timeout")
		quit(1)
	return false

func _initialize() -> void:
	main.call_deferred()

func main() -> void:
	_db = TestSupport.load_content().items
	var old: ItemInstance = InventoryView.focused
	var rounds: Array = []
	for r: int in 2:
		ItemInstance.reset_uid_counter()
		var cal: bool = await _calibrate()
		if not cal:
			_bad += 1
		var rd: Dictionary = {"calibration": cal, "calibration_data": _calibration.duplicate(true), "normal": [], "constructed": []}
		print(JSON.stringify({"round": r, "calibration": cal, "calibration_data": _calibration.duplicate(true)}))
		for spec: Dictionary in _specs():
			var row: Dictionary = await _run(spec)
			(rd[spec["kind"]] as Array).append(row)
			print(JSON.stringify(row))
		rounds.append(rd)
	# 两轮逐字节比较
	var same: bool = JSON.stringify(rounds[0], "", true) == JSON.stringify(rounds[1], "", true)
	if not same:
		_bad += 1
	print(JSON.stringify({"deterministic": same, "first_diff": _diff(rounds[0], rounds[1], ""), "unexpected": _bad}))
	InventoryView.set_focused(old, self)
	quit(1 if _bad > 0 else 0)

func _specs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n: int in [2, 3]:
		var lg: Vector2i = Vector2i(0, 1) if n == 2 else Vector2i(1, 0)
		var one: Vector2i = Vector2i(1, 1)
		out.append({"name": "cross_%d" % n, "kind": "normal", "n": n, "dst": "B", "lead": 0, "grip": Vector2i.ZERO, "back": lg, "t": one, "mode": "", "reason": ""})
		out.append({"name": "cross_swap_%d" % n, "kind": "normal", "n": n, "dst": "B", "lead": -1, "grip": lg, "back": Vector2i.ZERO, "t": one, "mode": "", "reason": ""})
		out.append({"name": "same_%d" % n, "kind": "normal", "n": n, "dst": "A", "lead": 0, "grip": Vector2i(1, 0), "back": lg, "t": one, "mode": "", "reason": ""})
		for m: String in ["bounds", "occupied", "denied", "changed"]:
			var t: Vector2i = Vector2i(4, 0) if m == "bounds" else one
			var rs: String = "occupied" if m == "changed" else m
			out.append({"name": "%s_%d" % [m, n], "kind": "constructed", "n": n, "dst": "B", "lead": 0, "grip": Vector2i(0, 1), "back": Vector2i.ZERO, "t": t, "mode": m, "reason": rs})
	return out

func _view(board: GridInventory, at: Vector2) -> InventoryView:
	var v: InventoryView = InventoryView.new()
	v.inventory = board
	v.position = at
	v.size = Vector2(board.size) * InventoryView.CELL
	v.auto_tooltip = false
	return v

func _run(s: Dictionary) -> Dictionary:
	var errs: Array[String] = []
	var a: GridInventory = GridInventory.new(GRID, 1, false)
	var b: GridInventory = GridInventory.new(GRID, 2, false)
	var va: InventoryView = _view(a, A_POS)
	var vb: InventoryView = _view(b, B_POS)
	root.add_child(va)
	root.add_child(vb)
	var drag: DragLayer = DragLayer.new()
	drag.register_view(va)
	drag.register_view(vb)
	root.add_child(drag)
	await _frames()
	var defs: Array = [["jade_branch", Vector2i(1, 1), 1], ["knife", Vector2i(4, 1), 0]]
	if int(s["n"]) == 3:
		defs.append(["ironwood_branch", Vector2i(2, 4), 1])
	var uids: Array[int] = []
	var insts: Dictionary = {}
	for e: Array in defs:
		var it: ItemInstance = ItemInstance.create(_db.get_def(StringName(e[0])))
		a.place(it, e[1], int(e[2]))
		_expect(errs, "setup.place.%s" % e[0], a.get_item(it.uid) != null, true)
		uids.append(it.uid)
		insts[it.uid] = it
	# 形状自检：玉枝 L、刀竖、铁木横
	_expect(errs, "shape.jade", _cells(Model._rot((insts[uids[0]] as ItemInstance).def.shape.cells, 1)), [[0, 0], [1, 0], [0, 1]])
	_expect(errs, "shape.knife", _cells(Model._rot((insts[uids[1]] as ItemInstance).def.shape.cells, 0)), [[0, 0], [0, 1]])
	if uids.size() == 3:
		_expect(errs, "shape.ironwood", _cells(Model._rot((insts[uids[2]] as ItemInstance).def.shape.cells, 1)), [[0, 0], [1, 0]])
	var mode: String = s["mode"]
	var blk: ItemInstance = null
	var blocked: Array = []
	if mode == "occupied" or mode == "changed":
		blk = ItemInstance.create(_db.get_def(&"knife"))
		for p: Vector2i in Model._rot(blk.def.shape.cells, 0):
			blocked.append(Vector2i(5, 2) + p)
		if mode == "occupied":
			b.place(blk, Vector2i(5, 2), 0)
	if mode == "denied":
		var last: int = uids[-1]
		drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool: return not (inst.uid == last and target == b)
	# 布置完成后再连信号
	var ca: Callable = _on_changed.bind("A", a)
	var cb: Callable = _on_changed.bind("B", b)
	var pa: Callable = _on_placed.bind("A", a)
	var pb: Callable = _on_placed.bind("B", b)
	a.placed.connect(pa)
	b.placed.connect(pb)
	a.changed.connect(ca)
	b.changed.connect(cb)
	drag.drag_started.connect(_on_started)
	drag.drag_finished.connect(_on_finished)
	va.set_selection(uids)
	var c: Dictionary = {"a": a, "b": b, "va": va, "vb": vb, "drag": drag, "uids": uids, "insts": insts, "blk": blk, "blk_on": mode == "occupied"}
	var li: int = int(s["lead"])
	var dv: InventoryView = va if s["dst"] == "A" else vb
	var bp: Array = blocked if mode == "occupied" else []
	var den: Array = [uids[-1]] if mode == "denied" else []
	var steps: Array = []
	var st: Dictionary = await _step(c, va, dv, uids[li], s["grip"], s["t"], bp, blocked, den, mode, errs, "s0")
	steps.append(st)
	_expect(errs, "reason", st["final"]["reason"], s["reason"])
	if s["kind"] == "normal" and bool(st["final"]["ok"]) and errs.is_empty():
		var l2: int = uids[0] if li != 0 else uids[-1]
		steps.append(await _step(c, dv, va, l2, s["back"], Vector2i(-1, -1), [], [], [], "", errs, "s1"))
	# 拆除：断信号、清过滤器、释放节点
	a.placed.disconnect(pa)
	b.placed.disconnect(pb)
	a.changed.disconnect(ca)
	b.changed.disconnect(cb)
	drag.drag_started.disconnect(_on_started)
	drag.drag_finished.disconnect(_on_finished)
	drag.drop_filter = Callable()
	c.clear()
	va.queue_free()
	vb.queue_free()
	drag.queue_free()
	await _frames()
	if not errs.is_empty():
		_bad += 1
	return {"name": s["name"], "kind": s["kind"], "size": s["n"], "expected_reason": s["reason"], "steps": steps, "errors": errs, "first_diff": errs[0] if not errs.is_empty() else ""}

func _step(c: Dictionary, sv: InventoryView, dv: InventoryView, lead: int, grip: Vector2i, t: Vector2i, bp: Array, bf: Array, den: Array, mode: String, errs: Array[String], tag: String) -> Dictionary:
	var drag: DragLayer = c["drag"]
	var uids: Array[int] = c["uids"]
	var insts: Dictionary = c["insts"]
	var items: Array = []
	for u: int in uids:
		var it: ItemInstance = insts[u]
		items.append({"uid": u, "origin": it.origin, "rot": it.rotation, "cells": it.def.shape.cells})
	var lo: Vector2i = (insts[lead] as ItemInstance).origin
	var cur: Vector2i = lo + grip + t
	var pp: Dictionary = Model.plan(items, lead, grip, cur, GRID, bp, den)
	var fp: Dictionary = Model.plan(items, lead, grip, cur, GRID, bf if mode in ["occupied", "changed"] else [], den)
	var src: Vector2 = sv.position + (Vector2(lo + grip) + Vector2(0.5, 0.5)) * InventoryView.CELL
	var dst: Vector2 = dv.position + (Vector2(cur) + Vector2(0.5, 0.5)) * InventoryView.CELL
	var before: Dictionary = _pos(c)
	var initial: Array = [_sel(c["va"]), _sel(c["vb"])]
	_expect(errs, tag + ".initial_selection", _sel(sv), uids)
	if tag == "s1":
		_expect(errs, tag + ".second_move", fp["ok"], true)
	_ev.clear()
	_batch.clear()
	_motion(src, false)
	_btn(src, MOUSE_BUTTON_LEFT, true)
	await process_frame
	_motion(dst, true)
	await _frames()
	var g: Array = []
	for x: Variant in drag.group_items():
		g.append((x as ItemInstance).uid)
	g.sort()
	for u: int in uids:
		_expect(errs, tag + ".removed.%d" % u, (c["a"] as GridInventory).has_item(u) or (c["b"] as GridInventory).has_item(u), false)
	_expect(errs, tag + ".grip", drag._grab_cell == grip, true)
	_expect(errs, tag + ".cursor", root.get_mouse_position().distance_to(dst) <= 1.0, true)
	var held: Dictionary = {"group": g, "selection": [_sel(c["va"]), _sel(c["vb"])], "preview_on": dv._preview_on, "preview_ok": dv.preview_ok(), "cells": _cells(dv._preview_cells), "pos": _pos(c)}
	_expect(errs, tag + ".held.group", g, pp["selected"])
	_expect(errs, tag + ".held.on", held["preview_on"], true)
	_expect(errs, tag + ".held.ok", held["preview_ok"], pp["ok"])
	_expect(errs, tag + ".held.cells", held["cells"], _cells(pp["cells"]))
	_expect(errs, tag + ".pickup_events", _ev, ["changed:" + _name(c, sv), "started:%d" % lead])
	if mode == "changed":
		_expect(errs, tag + ".before_block", pp["ok"], true)
		# 绿色预览后、松手前直接塞入阻挡物，不再移动
		(c["b"] as GridInventory).place(c["blk"], Vector2i(5, 2), 0)
		c["blk_on"] = true
	_btn(dst, MOUSE_BUTTON_LEFT, false)
	await _frames()
	var ok: bool = fp["ok"]
	var land: InventoryView = dv if ok else sv
	var other: InventoryView = c["vb"] if land == c["va"] else c["va"]
	_expect(errs, tag + ".sel.land", _sel(land), fp["selected"])
	_expect(errs, tag + ".sel.other", _sel(other), [])
	var want: Dictionary = {"A": {}, "B": {}}
	var ln: String = _name(c, land)
	for d: Dictionary in items:
		var u: int = d["uid"]
		var it: ItemInstance = insts[u]
		var ga: ItemInstance = (c["a"] as GridInventory).get_item(u)
		var gb: ItemInstance = (c["b"] as GridInventory).get_item(u)
		_expect(errs, tag + ".dup.%d" % u, int(ga != null) + int(gb != null), 1)
		_expect(errs, tag + ".same.%d" % u, is_same(ga if ln == "A" else gb, it), true)
		_expect(errs, tag + ".cid.%d" % u, it.container_id, land.inventory.id)
		var o: Vector2i = fp["origins"][u]
		_expect(errs, tag + ".origin.%d" % u, [it.origin.x, it.origin.y], [o.x, o.y])
		_expect(errs, tag + ".rot.%d" % u, it.rotation, d["rot"])
		for p: Vector2i in Model._rot(it.def.shape.cells, int(d["rot"])):
			(want[ln] as Dictionary)[o + p] = u
	if bool(c["blk_on"]):
		var bk: ItemInstance = c["blk"]
		_expect(errs, tag + ".blocker", is_same((c["b"] as GridInventory).get_item(bk.uid), bk) and bk.origin == Vector2i(5, 2), true)
		for p: Vector2i in Model._rot(bk.def.shape.cells, 0):
			(want["B"] as Dictionary)[Vector2i(5, 2) + p] = bk.uid
	# 全格扫描归属
	for k: String in ["A", "B"]:
		var gi: GridInventory = c["a"] if k == "A" else c["b"]
		var wm: Dictionary = want[k]
		for y: int in GRID.y:
			for x: int in GRID.x:
				var cell: Vector2i = Vector2i(x, y)
				var got: int = gi.cell_uid(cell)
				_expect(errs, "%s.scan.%s.%d,%d" % [tag, k, x, y], got, int(wm.get(cell, GridInventory.EMPTY_UID)))
	var ev: Array = ["changed:" + _name(c, sv), "started:%d" % lead]
	if mode == "changed":
		ev.append("changed:B")
		ev.append("placed:B:%d" % (c["blk"] as ItemInstance).uid)
	if ok and sv != dv:
		for u: int in uids:
			ev.append("placed:%s:%d" % [ln, u])
	ev.append("changed:" + ln)
	ev.append("finished:%d:%s" % [lead, ok])
	_expect(errs, tag + ".events", _ev, ev)
	for evt: Array in _batch:
		var depth: int = 1 if evt[0] == "placed" and ok and sv != dv else 0
		_expect(errs, tag + ".depth", evt[2], depth)
	_expect(errs, tag + ".ended", drag.is_dragging(), false)
	if not _batch.is_empty():
		_expect(errs, tag + ".pickup_batch", _batch[0][3], [])
		_expect(errs, tag + ".landing_batch", _batch[-1][3], uids)
	var after: Dictionary = _pos(c)
	if not ok:
		_expect(errs, tag + ".restore", after, before)
	_expect(errs, tag + ".preview_clear", [(c["va"] as InventoryView)._preview_on, (c["vb"] as InventoryView)._preview_on], [false, false])
	return {"lead": lead, "grip": [grip.x, grip.y], "t": [t.x, t.y], "src": _name(c, sv), "dst": _name(c, dv),
		"preview": _pp(pp), "final": _pp(fp), "before": before, "initial_selection": initial, "held": held, "after": after,
		"selection": {"A": _sel(c["va"]), "B": _sel(c["vb"])}, "batches": _batch.duplicate(true), "events": _ev.duplicate(), "expected_events": ev}

func _name(c: Dictionary, v: InventoryView) -> String:
	return "A" if v == c["va"] else "B"

# 原始快照：每件所在棋盘/原点/旋转
func _pos(c: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for u: int in c["uids"]:
		var it: ItemInstance = c["insts"][u]
		var at: String = ""
		if (c["a"] as GridInventory).get_item(u) != null: at += "A"
		if (c["b"] as GridInventory).get_item(u) != null: at += "B"
		out[str(u)] = [at if at != "" else "none", it.origin.x, it.origin.y, it.rotation, it.container_id]
	return out

func _pp(p: Dictionary) -> Dictionary:
	var o: Dictionary = {}
	for u: Variant in p["origins"]:
		var v: Vector2i = p["origins"][u]
		o[str(u)] = [v.x, v.y]
	return {"ok": p["ok"], "reason": p["reason"], "cells": _cells(p["cells"]), "origins": o, "selected": Array(p["selected"])}

func _sel(v: InventoryView) -> Array:
	var r: Array = []
	for u: Variant in v.selected_uids():
		r.append(int(u))
	r.sort()
	return r

# 先 y 后 x 排序成 [x,y]
func _cells(arr: Array) -> Array:
	var r: Array[Vector2i] = []
	for v: Variant in arr:
		r.append(v)
	r.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y or (p.y == q.y and p.x < q.x))
	var out: Array = []
	for v: Vector2i in r:
		out.append([v.x, v.y])
	return out

func _expect(errs: Array[String], key: String, got: Variant, want: Variant) -> void:
	var gs: String = JSON.stringify(got)
	var ws: String = JSON.stringify(want)
	if gs != ws:
		errs.append("%s: got %s want %s" % [key, gs, ws])

func _diff(x: Variant, y: Variant, path: String) -> String:
	if typeof(x) != typeof(y):
		return path + ":type"
	if x is Dictionary:
		for k: Variant in x:
			if not (y as Dictionary).has(k):
				return "%s/%s" % [path, k]
			var d: String = _diff(x[k], y[k], "%s/%s" % [path, k])
			if d != "":
				return d
		return "" if (x as Dictionary).size() == (y as Dictionary).size() else path + "/#"
	if x is Array:
		for i: int in mini((x as Array).size(), (y as Array).size()):
			var d: String = _diff(x[i], y[i], "%s/%d" % [path, i])
			if d != "":
				return d
		return "" if (x as Array).size() == (y as Array).size() else path + "/#"
	return "" if x == y else path

func _on_placed(it: ItemInstance, tag: String, grid: GridInventory) -> void:
	_ev.append("placed:%s:%d" % [tag, it.uid])
	_batch.append(["placed", tag, grid._batch_depth, it.uid])

func _on_changed(tag: String, grid: GridInventory) -> void:
	var ids: Array[int] = []
	for it: ItemInstance in grid.items():
		ids.append(it.uid)
	ids.sort()
	_batch.append(["changed", tag, grid._batch_depth, ids])
	_ev.append("changed:" + tag)

func _on_started(uid: int) -> void:
	_ev.append("started:%d" % uid)

func _on_finished(uid: int, dropped: bool) -> void:
	_ev.append("finished:%d:%s" % [uid, dropped])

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
