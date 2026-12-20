extends SceneTree

# 融合遮罩对照工具：两轮同种子，逐阶段比对模型与实际
const F = preload("res://tests/inventory/test_fusion_279.gd")
const Model = preload("res://core/run/mod_663/fuse_veil.gd")
const InvPanel = preload("res://ui/game/inventory_panel.gd")
const CASES: Array[String] = ["drag", "ask_fuse", "board_ground", "ground_board"]

var _initial: String
var _materials: Callable
var _hit: int = -1
var _t: float = 0.0
var _done: bool = false


func _initialize() -> void:
	call_deferred("_main")


# 看门狗：超时直接失败退出
func _process(delta: float) -> bool:
	_t += delta
	if not _done and _t > 30.0:
		_done = true
		print(JSON.stringify({"error": "watchdog"}))
		quit(1)
	return false


func _main() -> void:
	var r1: Dictionary = _round()
	var r2: Dictionary = _round()
	var same: bool = JSON.stringify(r1["mapped"]) == JSON.stringify(r2["mapped"])
	var ok: bool = bool(r1["ok"]) and bool(r2["ok"]) and same
	var diff := -1
	if not same:
		var left: Array = r1["mapped"]
		var right: Array = r2["mapped"]
		for i in range(maxi(left.size(), right.size())):
			if i >= left.size() or i >= right.size() or left[i] != right[i]:
				diff = i
				break
	r1.erase("mapped")
	r2.erase("mapped")
	print(JSON.stringify({"rounds": [r1, r2], "first_round_diff": diff, "rounds_equal": same, "ok": ok}))
	_done = true
	quit(0 if ok else 1)


# 一轮：新局、持久地面层、四个场景
func _round() -> Dictionary:
	var s: RunState = F._run()
	var rng := s.rng
	var rng0: String = JSON.stringify(rng.to_dict()) if rng != null else ""
	var saved := GroundLayer.current()
	var ground := GroundLayer.new()
	ground.fills_screen = true
	ground.size = Vector2(1600, 900)
	ground.stash = s.storage
	root.add_child(ground)
	GroundLayer.set_current(ground)
	var base: Array = [s.board.item_count(), s.storage.item_count()]
	var rows: Array = []
	var mapped: Array = []
	var life: Array = []
	var ok: bool = true
	for kind in CASES:
		ok = _case(kind, s, ground, rows, mapped, life, base) and ok
	var first: Variant = null
	for r in mapped:
		if not bool(r["ok"]):
			first = r
			break
	# 拆除：先恢复当前地面层再释放
	GroundLayer.set_current(saved)
	ground.free()
	var rng1: String = JSON.stringify(rng.to_dict()) if rng != null else ""
	var rng_ok: bool = rng != null and rng0 == rng1
	s.dispose()
	ok = ok and first == null and rng_ok and rows.size() == 36 and life.size() == 4
	return {"rows": rows, "life": life, "first_divergence": first, "rng_ok": rng_ok, "ok": ok, "mapped": mapped}


# 单个场景：新面板，九个阶段
func _case(kind: String, s: RunState, ground: GroundLayer, rows: Array, mapped: Array, life: Array, base: Array) -> bool:
	var a: ItemInstance = F._put(s.board, s.items, &"knife", Vector2i(0, 0))
	var b_ground: bool = kind == "board_ground" or kind == "ground_board"
	var b: ItemInstance
	if b_ground:
		b = ItemInstance.create(s.items.get_def(&"knife"))
		if not s.storage.admit(b):
			return false
		s.storage.set_spot(b.uid, Vector2(0.6, 0.65))
		ground.advance_landing(10.0)
	else:
		b = F._put(s.board, s.items, &"knife", Vector2i(3, 0))
	var c: ItemInstance = F._put(s.board, s.items, &"knife", Vector2i(0, 2))
	if a == null or b == null or c == null or ground.tip == null:
		return false
	var names: Dictionary = {a.uid: "A", b.uid: "B", c.uid: "C"}
	var items: Dictionary = {a.uid: a, b.uid: b, c.uid: c}
	var on_board: Dictionary = {a.uid: true, b.uid: not b_ground, c.uid: true}
	_materials = func() -> String: return _stab(s, items, on_board)
	var stab0: String = _materials.call()
	_initial = stab0
	var start := rows.size()
	var gt: HoverTip = ground.tip
	var q0: int = gt.quiet_count() if gt != null else -1
	var panel := InvPanel.new()
	panel.setup(s, null)
	root.add_child(panel)
	var m := Model.new()
	# 来源/目标/是否棋盘/是否残影
	var src: int = a.uid
	var tgt: int = b.uid
	var sb: bool = true
	var tb: bool = not b_ground
	var gh: bool = kind != "ask_fuse"
	if kind == "ground_board":
		src = b.uid
		tgt = a.uid
		sb = false
		tb = true
	var ok: bool = true
	var prev: HoverTip = null
	ok = _rec(rows, mapped, names, kind, "before", m, panel, ground, src, gh, -1, false, null) and ok
	_open(kind, panel, s, a, b)
	m.open(src, tgt, sb, tb, gh)
	ok = _rec(rows, mapped, names, kind, "open", m, panel, ground, src, gh, -1, false, null) and ok
	prev = _hover(panel, ground, tgt, items, on_board, prev)
	ok = _rec(rows, mapped, names, kind, "open_hover", m, panel, ground, src, gh, tgt, m.hover(tgt), prev) and ok
	_close(panel)
	m.cancel()
	ok = _rec(rows, mapped, names, kind, "close", m, panel, ground, src, gh, -1, false, null) and ok
	for st in [["stay_target", tgt], ["move_C", c.uid], ["return_target", tgt]]:
		var u: int = st[1]
		prev = _hover(panel, ground, u, items, on_board, prev)
		var sup: bool = m.hover(u)
		ok = _rec(rows, mapped, names, kind, st[0], m, panel, ground, src, gh, u, sup, prev) and ok
	_open(kind, panel, s, a, b)
	m.open(src, tgt, sb, tb, gh)
	ok = _rec(rows, mapped, names, kind, "reopen", m, panel, ground, src, gh, -1, false, null) and ok
	_close(panel)
	m.cancel()
	ok = _rec(rows, mapped, names, kind, "close_again", m, panel, ground, src, gh, -1, false, null) and ok
	var stable: bool = true
	for i in range(start, rows.size()):
		if rows[i]["act"]["materials"] != stab0:
			stable = false
	_materials = Callable()
	# 释放面板后不再触碰面板及其子节点
	prev = null
	panel.free()
	var q1: int = gt.quiet_count() if gt != null else -1
	var quiet_after: bool = gt.is_quiet(ground, tgt) if gt != null else true
	s.board.remove(a.uid)
	s.board.remove(c.uid)
	if b_ground:
		s.storage.remove(b.uid)
	else:
		s.board.remove(b.uid)
	var restored: bool = s.board.item_count() == int(base[0]) and s.storage.item_count() == int(base[1])
	var lok: bool = q0 == 0 and q1 == 0 and not quiet_after and stable and restored
	var row: Dictionary = {"case": kind, "q_before": q0, "q_after": q1, "quiet_after": quiet_after, "stable": stable, "restored": restored, "ok": lok}
	life.append(row)
	mapped.append(row.duplicate())
	return ok and lok


# 打开融合：真实拖拽或面板接口
func _open(kind: String, panel: Control, s: RunState, a: ItemInstance, b: ItemInstance) -> void:
	match kind:
		"drag":
			var view: InventoryView = panel.get("board_view")
			var drag: DragLayer = panel.call("drag_layer")
			var at := view.get_global_transform() * view.cell_origin_px(b.origin) + Vector2.ONE * view.cell_px * 0.5
			view.grab_requested.emit(view, a.uid, Vector2.ONE * view.cell_px * 0.5)
			drag.update_preview(at)
			drag.drop_at(at)
		"ask_fuse":
			panel.call("ask_fuse", a.uid, b.uid)
		"board_ground":
			panel.call("ask_fuse_items", a, s.board, b, s.storage, Rect2(100, 100, 60, 60))
		"ground_board":
			panel.call("ask_fuse_items", b, s.storage, a, s.board, Rect2(100, 100, 60, 60))


func _note(panel: Control) -> FuseNote:
	var nv: Variant = panel.get("fuse_note")
	if nv is Object and is_instance_valid(nv):
		return nv as FuseNote
	return null


func _close(panel: Control) -> void:
	var note: FuseNote = _note(panel)
	if note != null:
		note.close()


# 鼠标移动：棋盘格中心或地面矩形中心；仅切换视图时隐藏上一个窗
func _hover(panel: Control, ground: GroundLayer, uid: int, items: Dictionary, on_board: Dictionary, prev: HoverTip) -> HoverTip:
	var ev := InputEventMouseMotion.new()
	var tip: HoverTip
	if bool(on_board[uid]):
		var bv: InventoryView = panel.get("board_view")
		tip = panel.get("tip")
		var it: ItemInstance = items[uid]
		ev.position = bv.cell_origin_px(it.origin) + Vector2.ONE * bv.cell_px * 0.5
		if prev != null and prev != tip and is_instance_valid(prev):
			prev.hide_tip()
		_hit = tip._uid_under(bv, ev.position)
		tip._on_view_input(bv, ev)
	else:
		tip = ground.tip
		ev.position = ground.item_rect(uid).get_center()
		if prev != null and prev != tip and is_instance_valid(prev):
			prev.hide_tip()
		_hit = tip._uid_under(ground, ev.position)
		if _hit != uid:
			var rect := ground.item_rect(uid)
			for i in range(1, 100):
				ev.position = rect.position + rect.size * Vector2(i % 10, floori(i / 10.0)) / 10.0
				_hit = tip._uid_under(ground, ev.position)
				if _hit == uid:
					break
		tip._on_view_input(ground, ev)
	return tip


# 记录一行：期望来自模型快照，实际来自节点
func _rec(rows: Array, mapped: Array, names: Dictionary, kind: String, stage: String, m: Model, panel: Control, ground: GroundLayer, src: int, gh: bool, hov: int, sup: bool, tip: HoverTip) -> bool:
	var sn: Dictionary = m.snapshot()
	var live: bool = bool(sn["opened"])
	var exp: Dictionary = {
		"opened": live,
		"veiled": _one(int(sn["veil"])),
		"board_marks": _one(int(sn["board_mark"])),
		"ground_marks": _one(int(sn["ground_mark"])),
		"quiet": int(sn["quiet"]),
		"ghost": src if live and gh else -1,
		"board_hot": int(sn["quiet"]) if live else -1,
		"ground_hot": int(sn["quiet"]) if live else -1,
	}
	var note: FuseNote = _note(panel)
	var view: InventoryView = panel.get("board_view")
	var qv: Variant = panel.get("_quiet_uid")
	var ghost: int = -1
	if note != null:
		var gi: Variant = note.ghost_item
		if gi is Object and is_instance_valid(gi):
			ghost = int(gi.uid)
	var act: Dictionary = {
		"opened": note != null and note.is_open(),
		"veiled": _keys(view.veiled),
		"board_marks": _keys(view.fuse_marks),
		"ground_marks": _keys(ground.fuse_marks),
		"quiet": int(qv) if qv != null else -1,
		"ghost": ghost,
		"board_hot": view.fuse_hot,
		"ground_hot": ground.fuse_hot,
	}
	if hov >= 0:
		exp["hover"] = hov
		exp["tip_show"] = not sup
		exp["tip_uid"] = hov if not sup else -1
		var show: bool = tip != null and tip.is_showing()
		var tu: Variant = tip.get("_uid") if tip != null else null
		act["hover"] = _hit
		act["tip_show"] = show
		act["tip_uid"] = int(tu) if show and tu != null else -1
	var own: HoverTip = panel.get("tip")
	exp["materials"] = _initial
	act["materials"] = _materials.call()
	exp["listeners"] = [1, 1]
	act["listeners"] = [own.quiet_count(), ground.tip.quiet_count()]
	exp["tips"] = [not sup and tip == own, not sup and tip == ground.tip]
	act["tips"] = [own.is_showing(), ground.tip.is_showing()]
	var ok: bool = JSON.stringify(exp) == JSON.stringify(act)
	rows.append({"case": kind, "stage": stage, "exp": exp, "act": act, "ok": ok})
	mapped.append({"case": kind, "stage": stage, "exp": _map(exp, names), "act": _map(act, names), "ok": ok})
	return ok


func _one(u: int) -> Array:
	return [u] if u >= 0 else []


func _keys(d: Variant) -> Array:
	var out: Array = []
	if d is Dictionary:
		for k in d.keys():
			out.append(int(k))
	out.sort()
	return out


# 仅把 UID 字段映射到稳定的 ABC
func _map(d: Dictionary, names: Dictionary) -> Dictionary:
	var o: Dictionary = d.duplicate(true)
	for k in ["veiled", "board_marks", "ground_marks"]:
		var arr: Array = []
		for u in o[k]:
			arr.append(_nm(int(u), names))
		o[k] = arr
	for k in ["quiet", "ghost", "hover", "tip_uid", "board_hot", "ground_hot"]:
		if o.has(k):
			o[k] = _nm(int(o[k]), names)
	return o


func _nm(u: int, names: Dictionary) -> Variant:
	if u < 0:
		return -1
	return names.get(u, "?")


# 稳定性：数量、身份、位置
func _stab(s: RunState, items: Dictionary, on_board: Dictionary) -> String:
	var rows: Array = []
	for u in items.keys():
		var it: ItemInstance = items[u]
		if bool(on_board[u]):
			rows.append([is_same(s.board.get_item(u), it), str(it.origin), it.rotation])
		else:
			rows.append([is_same(s.storage.get_item(u), it), str(s.storage.spot_of(u))])
	return JSON.stringify([s.board.item_count(), s.storage.item_count(), rows])
