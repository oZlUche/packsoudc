## MAP07 截图：出征页的船骸预览、局内的甲板地图、背包页和战前准备的船身切换。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/map07_shot.gd -- <目录> zh|en setup|map|bag|prebattle|anchor_warden|tide_lady small|medium|large
## 两名首领各出两张：战前准备（标出会砸的那一列 / 会淹的几行）和回放停在第 20 秒
extends SceneTree

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "map07_shot"
const HULK := &"stranded_hulk"
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go(a[2], StringName(a[3]))


func _shot(name: String, frames := 40) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _pack(rs: RunState) -> void:
	rs.board.clear()
	for x in [0, 3]:
		rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), Vector2i(x, 0), 0)
	for row in [[&"shortsword", 2, 0], [&"round_shield", 4, 0], [&"salve", 1, 1]]:
		rs.board.place(ItemInstance.create(rs.items.get_def(row[0])), Vector2i(row[1], row[2]), 0)


func _boss(f: GameFlow, game: Node, boss: StringName) -> void:
	var rs := f.run
	var core := HulkCore.core_node(rs)
	core.content = EnemyPlacer.build_content(rs.enemies.enemy(boss), rs.pool, rs.items, 3, RandomNumberGenerator.new(), rs.carry_rule)["content"]
	for row in [[&"steel_axe", 0, 2], [&"knife", 5, 2]]:
		rs.board.place(ItemInstance.create(rs.items.get_def(row[0])), Vector2i(row[1], row[2]), 0)
	rs.player_baseline = CombatantBaseline.with_hp(2000)
	rs.travel.start_at(core.id)
	rs.travel.clock.total = 1
	rs.events.pending_battle = {"node": core.id, "content": core.content, "type": "core", "kind": "node"}
	f._go(GameFlow.Screen.PREBATTLE, f._prebattle_payload())
	await _shot("%s_pre" % boss)
	f.start_battle()
	await _shot("x", 5)
	for view in root.find_children("*", "", true, false):
		if view is BattleView:
			(view as BattleView).seek(20.0)
			(view as BattleView).hold(&"shot")


func _go(part: String, scale: StringName) -> void:
	await process_frame
	var game: Node = T180._game(root, PREFIX)
	var f: GameFlow = game.flow
	UiText.lang = _lang
	for ch: ChapterDef in f.chapters:
		f.meta.grant_unlock(StringName("main:" + String(ch.id)))
	f._go(GameFlow.Screen.META)
	f.new_run()
	if part == "setup":
		var setup = game.base()
		setup.choose_character(0)
		for i in setup._chapters.size():
			if setup._chapters[i].id == HULK:
				setup.choose_chapter(i)
		setup.choose_scale(scale)
		setup.set_run_seed(5)
		setup.show_page(2)
	else:
		var rs: RunState = f.begin(f.chapter_of(HULK), null, 5, [], null, [], null, scale)
		f.pick_spawn(rs.map.entry_ids[0])
		S.settle(f)
		f._flush()
		for i in 6:
			await process_frame
			for b: Button in root.find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and b.text.contains("Esc"):
					b.pressed.emit()
					break
		for i in 200:
			if game.overlay() == null:
				break
			game.overlay().queue_free()
			await process_frame
		if part != "map":
			_pack(rs)
			rs.travel.clock.total = 1
		if part == "bag":
			game.base().toggle_bag()
			await _shot("bag_flat")
			game.base().bag_panel().hull_view.show_low(BoardSlide.LEFT)
		elif StringName(part) in HulkCore.BOSSES:
			await _boss(f, game, StringName(part))
		elif part == "prebattle":
			for id: int in rs.map.node_ids():
				var n := rs.map.get_node(id)
				if n.type == &"battle" and n.content.has("enemy"):
					rs.events.pending_battle = {"node": id, "content": n.content, "type": "battle", "kind": "node"}
					break
			f._go(GameFlow.Screen.PREBATTLE, f._prebattle_payload())
	await _shot("%s_%s" % [part, scale])
	S.cleanup(PREFIX)
	quit()
