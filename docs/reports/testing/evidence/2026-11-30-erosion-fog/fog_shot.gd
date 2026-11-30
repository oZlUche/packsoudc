## 侵蚀雾气样张 / 落地截图：开一局只开侵蚀的自由模式（同心环图），走几步，截地图屏。
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://docs/reports/testing/evidence/2026-11-30-erosion-fog/fog_shot.gd -- <out.png> [侵蚀档数] [悬停节点 id]
extends CliTool

var _frames := 0
var _out := "user://fog.png"
var _steps := 4
var _hover := -1
var _scene: GameDirector = null
var _done_at := 1 << 30


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_steps = int(args[1])
	if args.size() > 2:
		_hover = int(args[2])
	GameDirector.fades_allowed = false
	_scene = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	current_scene = _scene


func _start() -> void:
	var flow := _scene.flow
	flow.save_path = "user://fog_run.json"
	flow.meta_path = "user://fog_meta.json"
	flow.meta.set_flag(GameFlow.SLICE_LEGACY)
	var ed := DifficultyDef.new()
	ed.id = &"fog_demo"
	var em := ErosionMechanic.new()
	em.first_at_action = 1
	em.interval_actions = 2
	em.warn_lead_actions = 1
	em.effects.append(ErodeSpendVitality.new())
	ed.mechanics.append(em)
	var chapter: ChapterDef = null
	for c in flow.chapters:
		if c.id == &"free_mode":
			chapter = c
	var run := flow.begin(chapter, flow.default_loadout(), 7, [] as Array[int], null, [], ed)
	if run == null:
		push_error("begin failed")
		return
	flow.pick_spawn(run.map.entry_ids[0])
	var lv := LevelModule.of(run)
	while lv != null and lv.pending() > 0:
		if lv.pick(0) == &"":
			break
	for i in _steps:
		var moves := run.travel.available_moves()
		if moves.is_empty() or run.is_over():
			break
		flow.step_to(moves[0])
		while lv != null and lv.pending() > 0:
			if lv.pick(0) == &"":
				break
		var ov := _scene.overlay()
		var guard := 0
		while ov != null and guard < 10:
			flow.call("close_overlay") if flow.has_method("close_overlay") else null
			if ov.has_method("leave"):
				ov.call("leave")
			guard += 1
			if _scene.overlay() == ov:
				break
			ov = _scene.overlay()


func _hide_overlays(n: Node) -> void:
	for c in n.get_children():
		var nm := String(c.name).to_lower()
		if c is LevelPickPanel:
			(c as CanvasItem).visible = false
		if c is CanvasItem and (nm.contains("levelpick") or nm.contains("coach") or nm.contains("brief") or nm.contains("notice")):
			(c as CanvasItem).visible = false
		_hide_overlays(c)


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 20:
		_start()
	if _frames > 20:
		var ov := _scene.overlay()
		if ov != null:
			ov.visible = false
		_hide_overlays(_scene)
		if _frames == 60:
			var ms0 := _scene.base()
			var f := _scene.flow.run.travel.erosion
			f.eroded_bands = mini(_steps, f.max_band)     # 样张：直接把侵蚀推到第 _steps 档
			ms0.call("_refresh_erosion_view")
			var view: MapView = ms0.get("_view")
			view.fit()
		if _frames == 100 and _hover >= 0:
			var ms := _scene.base()
			if ms != null and ms.has_method("_on_node_hovered"):
				ms.call("_on_node_hovered", _hover)
	if _frames < 130:
		return false
	_dump(_scene, 0)
	var img := root.get_texture().get_image()
	img.save_png(_out)
	print("saved ", _out)
	finish(0)
	return true


func _dump(n: Node, d: int) -> void:
	if d > 4:
		return
	for c in n.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is ColorRect or c is CanvasLayer or d < 2:
			print("  ".repeat(d), c.name, " ", c.get_class(), " ", (c as ColorRect).color if c is ColorRect else "")
		_dump(c, d + 1)
