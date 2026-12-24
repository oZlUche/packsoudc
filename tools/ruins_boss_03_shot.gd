## RUINS-BOSS-03 截图：战前背包上标的先后、回放停在登记过两类的时候
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/ruins_boss_03_shot.gd -- <目录> zh|en
extends SceneTree

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "ruins_boss_03_shot"
const BOSS := &"archivist"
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


func _go() -> void:
	var game: Node = T180._game(root, PREFIX)
	var f: GameFlow = game.flow
	UiText.lang = _lang
	S.pass_tutorials(f)
	var rs := f.begin(f.chapter_of(&"free_mode"), null, 5, [] as Array[int], null, [], null, &"small")
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	rs.board.clear()
	for x in [0, 3]:
		rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), Vector2i(x, 0))
		rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), Vector2i(x, 3))
	for row in [[&"longsword", 0, 0], [&"index_book", 1, 0], [&"hardwood_spear", 5, 0], [&"knife", 2, 0], [&"warding_charm", 3, 0], [&"whetstone", 3, 1], [&"rope_coil", 4, 0], [&"round_shield", 0, 4]]:
		if not rs.board.place(ItemInstance.create(rs.items.get_def(row[0])), Vector2i(row[1], row[2])):
			push_error("摆不下 %s" % str(row))
	for l in LevelModule.of(rs).pending():
		LevelModule.of(rs).pick(0)
	rs.player_baseline = CombatantBaseline.with_hp(900)
	var core: MapNode = null
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == &"core":
			core = rs.map.get_node(id)
	core.content = EnemyPlacer.build_content(rs.enemies.enemy(BOSS), rs.pool, rs.items, 3, RandomNumberGenerator.new(), rs.carry_rule)["content"]
	rs.travel.start_at(core.id)
	rs.events.pending_battle = {"node": core.id, "content": core.content, "type": "core", "kind": "node"}
	f._go(GameFlow.Screen.PREBATTLE, f._prebattle_payload())
	await _shot("pre")
	f.start_battle()
	await _shot("x", 5)
	for view in root.find_children("*", "", true, false):
		if view is BattleView:
			(view as BattleView).seek(12.0)
			(view as BattleView).hold(&"shot")
	await _shot("fight", 20)
	S.cleanup(PREFIX)
	quit()
