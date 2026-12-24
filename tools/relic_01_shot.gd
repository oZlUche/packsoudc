## RELIC-01 截图：旧物桌拼到一半、拿着一块、拼好；图鉴「旧物」；出发页挑一个点、看清一个点；局内左右翻一件。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/relic_01_shot.gd -- <输出目录> <zh|en>
extends SceneTree

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const TF := preload("res://tests/ui/test_faction_specialty.gd")
const R := preload("res://tests/run/test_relic_01.gd")
const PREFIX := "relic01_shot"
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String, frames: int = 30) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go() -> void:
	await process_frame
	var game: Node = Setup._game(root, PREFIX)
	var f: GameFlow = game.flow
	UiText.lang = _lang
	S.pass_tutorials(f)
	R._give_all(f.meta, Relics.PLATE)
	for i in [0, 2]:
		Relics._note(f.meta, "have", R._id(Relics.CLOCK, i))
	R._done(f.meta, Relics.MIRROR)
	f._go(GameFlow.Screen.META)
	var meta = game.base()
	meta.show_tab("gallery")
	var table = meta.relic_table()
	table.take(0)
	table.lay(Vector2i.ZERO)
	table.take(1)
	table.turn(1)
	table.lay(Vector2i(1, 1))
	await _shot("table_half")
	table.take(2)
	Input.warp_mouse(table.board.get_global_transform_with_canvas() * Vector2(110, 270))
	await _shot("table_held")
	table.drop_back()
	table.open(Relics.MIRROR)
	await _shot("table_done")
	meta.show_tab("codex")
	meta.show_codex_filter("relics")
	await _shot("codex")
	R._done(f.meta, Relics.MAP)
	var setup = TF._setup(game)
	setup.show_page(2)
	await _shot("peek_pick", 120)
	setup.close_god_book()
	await _shot("peek_pick", 60)
	var keys: Array = setup._preview.places.keys()
	setup.peek_place(keys[12])
	await _shot("peek_seen", 30)
	f.next_run_seed = 5
	if setup.needs_spawn():
		setup.pick_spawn(setup._preview.entry_ids()[0])
	S.depart(setup)
	S.skip_opening_pick(game.base(), f.run)
	var it: ItemInstance = null
	for id: StringName in f.items.ids():
		var d := f.items.get_def(id)
		if Relics.lopsided(d.shape) and d.has_tag(&"weapon"):
			it = ItemInstance.create(d)
			if f.run.board.try_add(it, true):
				break
			it = null
	game.base().toggle_bag()
	print("item ", it.def.id if it != null else &"-", " ", Relics.flip_why(f.run, it))
	await _shot("bag_before", 60)
	Relics.flip(f.run, it)
	await _shot("bag_after", 60)
	S.cleanup(PREFIX)
	quit()
