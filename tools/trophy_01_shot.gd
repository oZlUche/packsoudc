## TROPHY-01 截图：打赢以后搬不搬、搬在路上、接着走时先送回营、结算、陈列室
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/trophy_01_shot.gd -- <目录> zh|en
extends SceneTree

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "trophy_01_shot"
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go.call_deferred()


func _shot(name: String, frames := 40) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _give(f: GameFlow, id: StringName, bed := false) -> void:
	var it := ItemInstance.create(f.items.get_def(id))
	(f.run.cart.bed if bed else f.run.board).try_add(it, true)


func _win(game: Node, map: StringName) -> GameFlow:
	var f: GameFlow = game.flow
	var hard: DifficultyDef = f.difficulties.filter(func(d: DifficultyDef) -> bool: return d.id == &"normal")[0]
	var rs := f.begin(f.chapter_of(map), null, 5, [] as Array[int], null, [], hard, &"small")
	rs.ways_out = true
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	for x in 2:     # 两只 3×3 的包
		rs.board.place(ItemInstance.create(f.items.get_def(&"bag_leather")), Vector2i(x * 3, 0))
	_give(f, &"shortsword")
	_give(f, &"round_shield")
	for l in LevelModule.of(rs).pending():
		LevelModule.of(rs).pick(0)
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == &"core":
			rs.travel.current_id = id
	rs.boss_cleared = true
	f._flush()
	return f


func _go() -> void:
	var game: Node = T180._game(root, PREFIX)
	var f: GameFlow = game.flow
	UiText.lang = _lang
	S.pass_tutorials(f)
	for ch: ChapterDef in f.chapters:
		f.meta.grant_unlock(StringName("main:" + String(ch.id)))
	_win(game, &"thunder_ridge")
	await _shot("offer")
	var bed := f.run.cart.bed
	if not InventoryService.transfer_auto(bed, bed.items()[0].uid, f.run.board):
		push_error("放不进背包")
	await _shot("taken", 10)
	f.haul_trophy()
	await _shot("road", 60)
	f.run.force_extract()
	f._flush()
	await _shot("result", 400)
	_win(game, &"free_mode")
	f.leave_trophy()
	var link := game.overlay() as LinkScreen
	link.choose(f.link_targets()[0])
	link.toggle_big()
	await _shot("send")
	for id: StringName in TrophyModule.OF_MAP.values():
		Trophies.bring(f.meta, id, f.run, f.items)
	var gallery := preload("res://ui/game/gallery_panel.gd").new()
	var back := ColorRect.new()
	back.color = Color("3a342c")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 150
	root.add_child(layer)
	layer.add_child(back)
	layer.add_child(gallery)
	gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 60)
	gallery.setup(f)
	await _shot("gallery", 30)
	gallery.select(int(f.meta.gallery.statues.filter(func(s: Dictionary) -> bool: return s["ref"] == "trophy_slab")[0]["id"]))
	await _shot("slab", 20)
	S.cleanup(PREFIX)
	quit()
