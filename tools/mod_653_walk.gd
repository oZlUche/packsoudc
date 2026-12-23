## MOD-653：真实游戏屏（game.tscn，挂在根窗口上）开局到地图，按种子 / 起点 / 窗口 / 语言摆好，然后在顶栏、读数、两端、下沿内外实按。
## 鼠标事件经根窗口 push_input（视口逻辑坐标）真分发：先给最上面接鼠标的控件，顶栏不接的就落到地图视图。
## 存档写在 flow_support 的临时前缀下，关掉时删；开场选牌收掉、教程纸条记作看过、关猎手（同 MOD-646 的布置）。
## 每一下记一行：窗口坐标、指针下的控件、压着栏上哪一块、视图发出的信号、副本判定、站在哪、走了几步、花费
class_name Mod653Walk
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const CHAPTER := &"free_mode"

var root: Window = null
var prefix := ""
var sd := 0
var entry := -1
var size := Vector2i(1600, 1000)
var lang := "zh"
var copy := false
var game = null
var flow: GameFlow = null
var run: RunState = null
var bar: Mod653Bar = null
var gate: Mod653Gate = null
var rows: Array = []
var _signals: Array[String] = []
var notes: Array[String] = []


static func open(p_root: Window, p_prefix: String, p_sd: int, p_entry: int, p_size: Vector2i, p_lang: String, p_copy: bool) -> Mod653Walk:
	var w := Mod653Walk.new()
	w.root = p_root
	w.prefix = p_prefix
	w.sd = p_sd
	w.entry = p_entry
	w.size = p_size
	w.lang = p_lang
	w.copy = p_copy
	w._start()
	return w


func _start() -> void:
	var p := Support.paths(prefix)
	Support.cleanup(prefix)
	game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	flow = game.flow
	Support.pass_tutorials(flow)
	var dir := DirAccess.open(CoachOverlay.DIR)
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".json") and not flow.meta.coach_seen.has(f.get_basename()):
				flow.meta.coach_seen.append(f.get_basename())
	root.size = size
	UiText.lang = lang
	if flow.settings != null:
		flow.settings.language = lang
		flow.settings.ui_fades = false
		flow.settings.leave_ground_warn = false
	GameDirector.fades_allowed = false
	flow.next_run_seed = sd
	flow.new_run()
	var setup = game.base()
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.choose_chapter(gi)
	var went: bool = setup.depart()
	if went and flow.screen == GameFlow.Screen.EVENT and bool(flow.last_payload.get("briefing", false)):
		flow.close_briefing()
	run = flow.run
	if run == null:
		notes.append("没开成局")
		return
	run.set_module_enabled(&"hunters", false)
	var ms = map()
	if run.phase == RunState.Phase.PICK_SPAWN:
		ms.pick_spawn(entry if run.map.entry_ids.has(entry) else run.map.entry_ids[0])
	_drop_pick()
	tick(6)
	var v = view()
	if v != null and (v.get("_last_size") as Vector2) == Vector2.ZERO and v.size.x > 0.0:
		v.resized.emit()     # 真窗口进树后引擎会送一次 resized（回正到安全区），headless 下补发（同 MOD-646）
		tick(2)
	bar = Mod653Bar.new(hud())
	v.node_pressed.connect(func(id: int, button: int, shift: bool) -> void: _signals.append("node_pressed(%d, %d, %s)" % [id, button, shift]))
	v.edge_pressed.connect(func(e: MapEdge, button: int) -> void: _signals.append("edge_pressed(%d—%d, %d)" % [e.from_id, e.to_id, button]))
	v.slot_pressed.connect(func(_slot: Dictionary) -> void: _signals.append("slot_pressed"))
	v.empty_pressed.connect(func() -> void: _signals.append("empty_pressed"))
	v.right_pressed.connect(func() -> void: _signals.append("right_pressed"))
	if copy:
		gate = Mod653Gate.new().attach(v, bar.part_at)


func _drop_pick() -> void:
	var lv := LevelModule.of(run)
	var ms = map()
	if ms.get("_level_pick") != null and lv != null and lv.offer_qual:
		ms.call("_drop_level_pick")
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	elif ms.get("_level_pick") != null:
		ms.close_level_pick()


func close() -> void:
	if gate != null:
		gate.detach()
	if game != null and is_instance_valid(game):
		if game.get_parent() != null:
			game.get_parent().remove_child(game)
		game.free()
	game = null
	Support.cleanup(prefix)


func map():
	return game.base() if game != null else null


func view():
	var m = map()
	return m.get("_view") if m != null else null


func hud() -> HudHost:
	var m = map()
	return m.get("_hud_host") as HudHost if m != null else null


func tick(n: int = 3) -> void:
	for i in n:
		game._process(1.0 / 60.0)
		var h := hud()
		if h != null:
			h.arrange()
		_flush(game)
		_flush(map())


## 同一帧里排了删除的子节点当场删掉（逐帧手动推时引擎不替我们收）
static func _flush(n: Node) -> void:
	if n == null:
		return
	for c in n.get_children():
		if c.is_queued_for_deletion():
			c.free()


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func state() -> Dictionary:
	var tv = run.travel if run != null else null
	return {"here": here(), "steps": tv.history.size() if tv != null else 0, "cost": int(tv.clock.total) if tv != null else 0}


func window_text() -> String:
	var logical := root.get_visible_rect().size
	return "真实 %dx%d / 逻辑 %dx%d" % [root.size.x, root.size.y, int(logical.x), int(logical.y)]


## 视图里节点 [param id] 的中心（视口逻辑坐标）
func node_at_screen(id: int) -> Vector2:
	var v = view()
	return v.get_global_transform_with_canvas() * v.to_screen(v.positions()[id])


## 指针下是谁（逻辑坐标）
func hit_at(at: Vector2) -> Control:
	var mo := InputEventMouseMotion.new()
	mo.position = at
	mo.global_position = at
	root.push_input(mo, true)
	return root.gui_get_hovered_control()


static func name_of(c: Control) -> String:
	if c == null:
		return "—"
	var s: Script = c.get_script()
	if s != null and s.resource_path != "":
		return s.resource_path.get_file().get_basename()
	var n: Node = c.get_parent()
	while n != null:
		var ns: Script = n.get_script()
		if ns != null and ns.resource_path != "":
			return "%s ∈ %s" % [c.get_class(), ns.resource_path.get_file().get_basename()]
		n = n.get_parent()
	return c.get_class()


func _mouse(at: Vector2, down: bool, button: int = MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button as MouseButton
	e.pressed = down
	e.position = at
	e.global_position = at
	if down and button == MOUSE_BUTTON_LEFT:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)


func _move(at: Vector2, held: bool) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	if held:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)


## 按下在 [param a]、（挪到 [param b] 再）松开；一行记下前后
func press(a: Vector2, label: String, b: Variant = null) -> Dictionary:
	var before := state()
	var to: Vector2 = b if b is Vector2 else a
	var hit_a := hit_at(a)
	var part_a := bar.part_at(a)
	var part_b := bar.part_at(to)
	_signals.clear()
	var g0 := gate.rows.size() if gate != null else 0
	_mouse(a, true)
	if b is Vector2:
		var steps := 8
		for k in range(1, steps + 1):
			_move(a.lerp(to, float(k) / steps), true)
	_mouse(to, false)
	tick()
	var hit_b := root.gui_get_hovered_control()
	var verdict := ""
	if gate != null:
		var parts: Array[String] = []
		for k in range(g0, gate.rows.size()):
			var r: Dictionary = gate.rows[k]
			parts.append("%s%s" % [r["kind"], r["action"]])
		verdict = "、".join(parts)
	var after := state()
	var row := {"label": label, "a": a, "b": to, "hit_a": name_of(hit_a), "hit_b": name_of(hit_b), "part_a": part_a, "part_b": part_b,
		"signals": ", ".join(_signals), "verdict": verdict, "before": before, "after": after,
		"steps": int(after["steps"]) - int(before["steps"]), "cost": int(after["cost"]) - int(before["cost"])}
	rows.append(row)
	return row
