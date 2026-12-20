extends SceneTree
# mod_665 滚动容器拖放对比：push 与 direct 两种模式，每模式两轮全新运行
const Model = preload("res://core/run/mod_665/scroll_hit.gd")
const PX: float = 48.0
const SRC: Vector2i = Vector2i(0, 1)
const CASES: Array = [
	{"n": "fit_up", "rows": 4, "wheel": "up"},
	{"n": "fit_down", "rows": 4, "wheel": "down"},
	{"n": "extra_down", "rows": 5, "wheel": "down"},
	{"n": "bottom_up", "rows": 5, "wheel": "up", "bottom": true},
	{"n": "still_down", "rows": 5, "wheel": "down", "still": true},
	{"n": "top_up", "rows": 5, "wheel": "up", "limit": true},
	{"n": "bottom_down", "rows": 5, "wheel": "down", "bottom": true, "limit": true},
	{"n": "resize", "rows": 5, "resize": true},
	{"n": "footprint", "rows": 4, "at": Vector2(3.5, -0.1)},
	{"n": "clipped", "rows": 6, "at": Vector2(3.5, 5.5), "source": true},
	{"n": "occupied", "rows": 4, "blocker": true},
	{"n": "cancel", "rows": 4, "cancel": true, "source": true},
]
var _model: Model
var _db: ItemDatabase
var _to_input := Transform2D.IDENTITY
var _calibration: Dictionary = {}
var _elapsed: float = 0.0
var _finished: bool = false
var _first_error: Dictionary = {}
var _ok: bool = true

func _initialize() -> void:
	call_deferred("_main")

# 看门狗：超时直接失败退出
func _process(delta: float) -> bool:
	_elapsed += delta
	if not _finished and _elapsed > 90.0:
		_finished = true
		print(JSON.stringify({"ok": false, "first_error": {"msg": "watchdog_timeout"}}))
		quit(1)
	return false

func _err(row: Dictionary, msg: String) -> void:
	_ok = false
	row["errors"].append(msg)
	if _first_error.is_empty():
		_first_error = {"mode": row["mode"], "case": row["case"], "round": row["round"], "msg": msg}

func _frames() -> void:
	await process_frame
	await process_frame

# 运动和按钮均由同一输入队列投递。采样时尚未创建拖拽视图。
func _inject(event: InputEventMouse, local: Vector2) -> void:
	event.position = _to_input * local
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _motion(p: Vector2, held: bool = true) -> void:
	var e := InputEventMouseMotion.new()
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	_inject(e, p)

func _btn(p: Vector2, idx: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = idx
	e.pressed = down
	if idx == MOUSE_BUTTON_RIGHT:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT | (MOUSE_BUTTON_MASK_RIGHT if down else 0)
	else:
		e.button_mask = 0 if idx == MOUSE_BUTTON_LEFT and not down else MOUSE_BUTTON_MASK_LEFT
	_inject(e, p)

func _calibrate() -> bool:
	_calibration = {"window": str(root.size), "viewport": str(root.get_visible_rect()),
		"screen": str(root.get_screen_transform()), "final": str(root.get_final_transform()),
		"canvas": str(root.get_canvas_transform())}
	var base := Vector2(4, 4)
	_motion(base, false)
	var origin := root.get_mouse_position()
	_motion(base + Vector2(16, 0), false)
	var x := (root.get_mouse_position() - origin) / 16.0
	_motion(base + Vector2(0, 16), false)
	var y := (root.get_mouse_position() - origin) / 16.0
	var measured := Transform2D(x, y, origin - x * base.x - y * base.y)
	_calibration["input_to_viewport"] = str(measured)
	if is_zero_approx(measured.determinant()):
		return false
	_to_input = measured.affine_inverse()
	var first := Vector2(180, 180) + Vector2(3.5, 1.5) * PX
	_motion(first, false)
	await _frames()
	var observed := root.get_mouse_position()
	_calibration.merge({"viewport_to_input": str(_to_input), "expected": str(first),
		"injected": str(_to_input * first), "observed": str(observed)})
	return observed.distance_to(first) <= 1.0

func _move(push: bool, drag: DragLayer, p: Vector2) -> void:
	if push:
		_motion(p)
	else:
		drag.update_preview(p)
	await _frames()

# 用网格登记、每个占格和手中实例三方核对。
func _inventory_ok(inv: GridInventory, drag: DragLayer, knife: ItemInstance, berry: ItemInstance) -> bool:
	for it: ItemInstance in [knife, berry]:
		if it == null:
			continue
		var held := drag._inst == it
		if held == (inv.get_item(it.uid) == it):
			return false
		if held and inv.has_item(it.uid):
			return false
		for y in inv.size.y:
			for x in inv.size.x:
				var pos := Vector2i(x, y)
				var occupied := not held and it.cells().has(pos - it.origin)
				if (inv.cell_uid(pos) == it.uid) != occupied:
					return false
	return inv.item_count() + int(drag.is_dragging()) == (2 if berry != null else 1)

func _snap(row: Dictionary, phase: String, view: InventoryView, sc: ScrollContainer, drag: DragLayer, knife: ItemInstance, p: Vector2, fresh: bool) -> Dictionary:
	var bar: bool = sc.get_v_scroll_bar().visible
	var span: Vector2i = knife.def.shape.size_rotated(drag._rot)
	var m: Dictionary = _model.sample(view.get_global_rect(), [sc.get_global_rect()], p, PX, view.inventory.size, span, Vector2i.ZERO, bar)
	var hit: bool = drag.view_at(p) == view
	var vis: Rect2 = DragLayer.visible_rect(view)
	var cell: Vector2i = view.cell_at_global(p)
	var org: Vector2i = drag.target_origin(view, p)
	row["phases"].append({"phase": phase, "event": str(p), "measured": str(drag.get_global_mouse_position()),
		"bar": bar, "scroll": sc.scroll_vertical, "rot": drag._rot, "span": str(span),
		"model": {"visible": str(m.get("visible")), "cell": str(m.get("cell")), "path": m.get("path"), "origin": str(m.get("origin")), "wheel": m.get("wheel")},
		"hit": hit, "visible": str(vis), "cell": str(cell), "origin": str(org),
		"pv_on": view._preview_on, "pv_origin": str(view._preview_origin), "pv_valid": view._preview_valid, "pv_victims": view._preview_victims.duplicate()})
	if m.is_empty():
		_err(row, phase + ":model_empty")
		return m
	if row["mode"] == "push" and drag.get_global_mouse_position().distance_to(p) > 1.0:
		_err(row, phase + ":event_mouse_mismatch")
	if bar != (view.inventory.size.y > int(sc.get_meta("max_rows"))):
		_err(row, phase + ":scrollbar")
	if drag._inst != knife or view.inventory.has_item(knife.uid):
		_err(row, phase + ":held_identity")
	var want_hit: bool = m["path"] != "none"
	if want_hit != hit:
		_err(row, "%s:hit %s!=%s" % [phase, hit, want_hit])
	if not vis.is_equal_approx(m["visible"]):
		_err(row, "%s:visible %s!=%s" % [phase, vis, m["visible"]])
	if cell != m["cell"]:
		_err(row, "%s:cell %s!=%s" % [phase, cell, m["cell"]])
	if want_hit and org != m["origin"]:
		_err(row, "%s:origin %s!=%s" % [phase, org, m["origin"]])
	if fresh:
		if want_hit and not view._preview_valid:
			_err(row, phase + ":invalid_preview")
		if want_hit and view._held_rot != drag._rot:
			_err(row, phase + ":preview_rotation")
		if row["case"] == "occupied" and view._preview_victims != [row["berry"]]:
			_err(row, phase + ":preview_victims")
		if bool(view._preview_on) != want_hit:
			_err(row, phase + ":preview_on")
		elif want_hit and view._preview_origin != m["origin"]:
			_err(row, "%s:preview_origin %s" % [phase, view._preview_origin])
	return m

func _cleanup(drag: DragLayer, sc: ScrollContainer) -> void:
	if is_instance_valid(drag):
		if drag._inst != null:
			drag.cancel()
		drag.free()
	if is_instance_valid(sc):
		sc.free()
	await process_frame

func _case(mode: String, cfg: Dictionary, rnd: int) -> Dictionary:
	var row: Dictionary = {"mode": mode, "case": cfg["n"], "round": rnd, "errors": [], "phases": []}
	var push: bool = mode == "push"
	var inv := GridInventory.new(Vector2i(6, int(cfg["rows"])), 1, false)
	var view := InventoryView.new()
	view.inventory = inv
	view.auto_tooltip = false
	view.cell_px = 48
	view.custom_minimum_size = Vector2(inv.size) * PX
	var sc: ScrollContainer = ScrollBox.wrap(view, 4)
	sc.position = Vector2(180, 180)
	sc.size = sc.custom_minimum_size
	root.add_child(sc)
	var drag := DragLayer.new()
	root.add_child(drag)
	drag.register_view(view)
	var knife: ItemInstance = ItemInstance.create(_db.get_def(&"knife"), 0)
	if not inv.place(knife, SRC):
		_err(row, "knife_fixture")
	var berry: ItemInstance = null
	if cfg.get("blocker", false):
		berry = ItemInstance.create(_db.get_def(&"wild_berry"), 0)
		if not inv.place(berry, Vector2i(3, 1)):
			_err(row, "berry_fixture")
		row["berry"] = berry.uid
	row["uid"] = knife.uid
	await _frames()
	if cfg.get("bottom", false):
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
		await _frames()
	# 抓取刀的第一格中心
	row["initial_scroll"] = sc.scroll_vertical
	row["source"] = str(knife.origin)
	if cfg.get("bottom", false) and sc.scroll_vertical != int(PX):
		_err(row, "bottom_fixture")
	var local: Vector2 = Vector2(0.5, 1.5) * PX
	var grab: Vector2 = view.get_global_rect().position + local
	if push:
		_motion(grab, false)
		_btn(grab, MOUSE_BUTTON_LEFT, true)
	else:
		view.grab_requested.emit(view, knife.uid, local)
	await _frames()
	if push and drag._inst != knife:
		_btn(grab, MOUSE_BUTTON_LEFT, false)
	if drag._inst != knife:
		_err(row, "grab_failed")
		await _cleanup(drag, sc)
		return row
	var p: Vector2 = sc.position + (cfg.get("at", Vector2(3.5, 1.5)) as Vector2) * PX
	await _move(push, drag, p)
	var m: Dictionary = _snap(row, "move", view, sc, drag, knife, p, true)
	if cfg.get("resize", false):
		# 拖动中把可见行从 4 缩到 3
		ScrollBox.set_rows(sc, view, 3)
		sc.size = sc.custom_minimum_size
		await _frames()
		_snap(row, "resize_stale", view, sc, drag, knife, p, false)
		await _move(push, drag, p)
		m = _snap(row, "resize", view, sc, drag, knife, p, true)
	var wheel: String = cfg.get("wheel", "")
	if wheel != "" and not m.is_empty():
		var up: bool = wheel == "up"
		var w: String = m["wheel"]
		var s0: int = sc.scroll_vertical
		var r0: int = drag._rot
		var over: bool = drag._over_scroller(p)
		if push:
			var idx: MouseButton = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
			_btn(p, idx, true)
			_btn(p, idx, false)
		else:
			if over:
				sc.scroll_vertical += -48 if up else 48
			else:
				drag.rotate_dragged(1 if up else -1)
		await _frames()
		var ds: int = sc.scroll_vertical - s0
		var want_rot: int = _model.rotation(r0, up, w)
		row["wheel"] = {"dir": wheel, "model": w, "over": over, "dscroll": ds, "rot0": r0, "rot": drag._rot, "want_rot": want_rot}
		if over != (w == "scroll"):
			_err(row, "wheel:over_scroller")
		var direction := 0 if cfg.get("limit", false) else (-1 if up else 1)
		if w == "scroll" and signi(ds) != direction:
			_err(row, "wheel:scroll_dir %d" % ds)
		if w == "rotate" and ds != 0:
			_err(row, "wheel:scrolled_in_rotate")
		if drag._rot != want_rot:
			_err(row, "wheel:rot %d!=%d" % [drag._rot, want_rot])
		m = _snap(row, "wheel_stale", view, sc, drag, knife, p, false)
		if not cfg.get("still", false):
			await _move(push, drag, p)
			m = _snap(row, "wheel", view, sc, drag, knife, p, true)
	if cfg["n"] == "footprint" and m.get("path") != "footprint":
		_err(row, "missing_footprint")
	if cfg["n"] == "clipped" and m.get("path") != "none":
		_err(row, "missing_clip")
	row["pre_release"] = {"pointer": str(p), "mouse": str(drag.get_global_mouse_position()), "uid": knife.uid, "preview_matches": view._preview_on and view._preview_origin == m.get("origin")}
	var rot_drop: int = drag._rot
	if cfg.get("still", false) and not row["pre_release"]["preview_matches"]:
		_err(row, "stationary:preview_lags_current_cell")
	var cancel: bool = cfg.get("cancel", false)
	if push:
		if cancel:
			_btn(p, MOUSE_BUTTON_RIGHT, true)
			_btn(p, MOUSE_BUTTON_RIGHT, false)
			_btn(p, MOUSE_BUTTON_LEFT, false)
		else:
			_btn(p, MOUSE_BUTTON_LEFT, false)
	elif cancel:
		drag.cancel()
	else:
		drag.drop_at(p)
	await _frames()
	# 期望：取消/裁剪回源位，否则落到模型原点
	var to_src: bool = cfg.get("source", false) or m.is_empty() or m["path"] == "none"
	var want_o: Vector2i = SRC if to_src else m["origin"]
	var want_r: int = 0 if to_src else rot_drop
	row["final"] = {"uid": inv.cell_uid(want_o), "origin": str(knife.origin), "rot": knife.rotation, "want_origin": str(want_o), "want_rot": want_r,
		"held": drag._inst.uid if drag._inst != null else null, "count": inv.item_count()}
	if inv.get_item(knife.uid) != knife or knife.origin != want_o or knife.rotation != want_r:
		_err(row, "final:knife_position_or_rotation")
	if not _inventory_ok(inv, drag, knife, berry):
		_err(row, "final:identity_or_cells")
	if berry != null:
		if drag._inst != berry:
			_err(row, "final:blocker_not_displaced")
		else:
			# 顶出后单独归置到原刀位，避免取消回已占格。
			var empty_point := view.get_global_rect().position + (Vector2(SRC) + Vector2(0.5, 0.5)) * PX
			drag.drop_at(empty_point)
			row["cleanup"] = {"berry": inv.cell_uid(SRC), "count": inv.item_count()}
			if inv.get_item(berry.uid) != berry or berry.origin != SRC or not _inventory_ok(inv, drag, knife, berry):
				_err(row, "cleanup:blocker")
	await _cleanup(drag, sc)
	return row

func _strip(r: Dictionary) -> String:
	var d: Dictionary = r.duplicate(true)
	d.erase("round")
	return JSON.stringify(d)

func _main() -> void:
	await _frames()
	var calibrated: bool = await _calibrate()
	_calibration["ok"] = calibrated
	if not calibrated:
		_ok = false
		_first_error = {"msg": "coordinate_calibration_failed"}
	_model = Model.new()
	_db = TestSupport.load_content().items
	var saved: ItemInstance = InventoryView.focused
	var all: Array = []
	var diffs: Dictionary = {}
	for mode in ["push", "direct"]:
		if mode == "push" and not calibrated:
			continue
		var rounds: Array = []
		for r in 2:
			ItemInstance.reset_uid_counter()
			var rr: Array = []
			for cfg in CASES:
				rr.append(await _case(mode, cfg, r))
			rounds.append(rr)
			all.append_array(rr)
		# 两轮首个差异行
		for i in rounds[0].size():
			if _strip(rounds[0][i]) != _strip(rounds[1][i]):
				diffs[mode] = {"a": rounds[0][i], "b": rounds[1][i]}
				_ok = false
				break
	InventoryView.set_focused(saved, self)
	_finished = true
	print(JSON.stringify({"ok": _ok, "calibration": _calibration, "first_error": _first_error, "first_diff": diffs, "rows": all}))
	quit(0 if _ok else 1)
