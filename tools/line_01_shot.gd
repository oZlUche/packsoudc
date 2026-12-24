## LINE-01 截图：刚到、铺好路放了料、走到一半、出来以后，染过冲过的说明，铁匠铺用线索刷新
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/line_01_shot.gd -- <目录> zh|en
extends SceneTree

var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go.call_deferred()


func _shot(name: String, frames := 30) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _feed(s: LineScreen, id: StringName) -> void:
	var run := s.flow.run
	for inst: ItemInstance in run._owned_now():
		if inst.def.id == id:
			InventoryService.transfer_auto(run.holder_of(inst.uid), inst.uid, s._cart.bed)
			return


func _go() -> void:
	var game: GameDirector = load("res://ui/game/game.tscn").instantiate()
	game.save_path = "user://line_01_shot_run.json"
	game.meta_path = "user://line_01_shot_meta.json"
	game.settings_path = "user://line_01_shot_settings.json"
	root.add_child(game)
	await process_frame
	UiText.lang = _lang
	var why := NodeTrial.enter(game.flow, {"kind": "search", "spot": PuzzleSpot.LINE, "seed": 5, "items": "bag_leather,iron_ore,iron_ore,shortsword"})
	await _shot("fresh")
	var s := game._overlay as LineScreen
	if s == null:
		push_error("打不开：%s" % why)
		quit(1)
		return
	var b := s._table.board
	b.machines = {Vector2i(1, 1): LineBoard.PRESS, Vector2i(3, 2): LineBoard.PACK, Vector2i(4, 2): LineBoard.SORT}
	b.entry = 1
	for part in [[Vector2i(0, 1), "belt", 0], [Vector2i(2, 1), "turn", 1], [Vector2i(2, 2), "turn", 3]]:
		b.laid[part[0]] = [part[1]] if part[1] == "belt" else [part[1], part[2]]
	b.lay(Vector2i(4, 1), LineBoard.BELT)
	_feed(s, &"iron_ore")
	_feed(s, &"iron_ore")
	s._table._keep()
	s._refresh()
	await _shot("sort")
	b.machines = {Vector2i(1, 1): LineBoard.DYE, Vector2i(3, 2): LineBoard.PUNCH, Vector2i(5, 0): LineBoard.MELT}
	b.laid.clear()
	for part in [[Vector2i(0, 1), "belt", 0], [Vector2i(2, 1), "turn", 1], [Vector2i(2, 2), "turn", 3], [Vector2i(4, 2), "belt", 0], [Vector2i(5, 2), "belt", 0]]:
		b.laid[part[0]] = [part[1]] if part[1] == "belt" else [part[1], part[2]]
	for inst: ItemInstance in s._cart.bed.items().duplicate():
		s.take_back(inst.uid)
	_feed(s, &"shortsword")
	s._table._keep()
	s._refresh()
	await _shot("ready")
	s.line.start(s._table.judge()["roll"], s._table.bed.items())
	s.line.show_at(4.3)
	await _shot("rolling", 3)
	s.land()
	s = game._overlay
	await _shot("out", 5)
	var sword: ItemInstance = game.flow.run._owned_now().filter(func(i: ItemInstance) -> bool: return i.def.id == &"shortsword")[0]
	InventoryService.transfer_auto(game.flow.run.holder_of(sword.uid), sword.uid, s._cart.bed)
	await process_frame
	var r := s._view.get_global_rect()
	var e := InputEventMouseMotion.new()
	e.position = r.position + Vector2(20, 20)
	e.global_position = e.position
	root.push_input(e)
	await _shot("tip", 80)
	quit()
