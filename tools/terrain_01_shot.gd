## TERRAIN-01 截图：六种地形的战前准备屏、一场战斗、带记号的地图
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/terrain_01_shot.gd -- <目录> zh|en
extends SceneTree

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "terrain_01_shot"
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


func _go() -> void:
	var game: Node = T180._game(root, PREFIX)
	var f: GameFlow = game.flow
	UiText.lang = _lang
	S.pass_tutorials(f)
	f.meta.grant_unlock(&"main:thunder_ridge")
	var rs := f.begin(f.chapter_of(&"thunder_ridge"), null, 5, [] as Array[int], null, [], null, &"small")
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	var kinds: Array[StringName] = [Terrain.PASS, Terrain.GRAVEL, Terrain.WIND]
	for id in rs.map.node_ids():
		var n := rs.map.get_node(id)
		if n.type in [&"battle", &"elite"] and not kinds.is_empty():
			n.content[Terrain.KEY] = Terrain.make(kinds.pop_back())
	await _shot("x")
	var at: Node = root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is MapView and (n as MapView).is_visible_in_tree())[0]
	var hidden: Array[CanvasItem] = []
	while at.get_parent() != null:     # 开局的几层弹窗先收起来，只拍地图
		for n in at.get_parent().get_children():
			if n is CanvasItem and n != at and n.get_index() > at.get_index() and (n as CanvasItem).visible:
				(n as CanvasItem).hide()
				hidden.append(n)
		at = at.get_parent()
	await _shot("map")
	for n in hidden:
		n.show()
	rs.board.clear()
	for x in [0, 3]:
		rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), Vector2i(x, 0))
		rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), Vector2i(x, 3))
	for row in [[&"longsword", 1, 0], [&"hardwood_spear", 5, 0], [&"knife", 2, 0], [&"whetstone", 3, 1], [&"rope_coil", 4, 0], [&"round_shield", 0, 4]]:
		if not rs.board.place(ItemInstance.create(rs.items.get_def(row[0])), Vector2i(row[1], row[2])):
			push_error("摆不下 %s" % str(row))
	for l in LevelModule.of(rs).pending():
		LevelModule.of(rs).pick(0)
	rs.player_baseline = CombatantBaseline.with_hp(900)
	var node := rs.map.get_node(rs.map.node_ids().filter(func(id: int) -> bool: return rs.map.get_node(id).type == &"battle")[0])
	for id in Terrain.ALL:
		node.content[Terrain.KEY] = Terrain.make(id, 7)
		rs.events.pending_battle = {"node": node.id, "content": node.content, "type": "battle", "kind": "node"}
		f._go(GameFlow.Screen.PREBATTLE, f._prebattle_payload())
		await _shot("pre_" + String(id))
	f.start_battle()
	await _shot("x", 5)
	for view in root.find_children("*", "", true, false):
		if view is BattleView:
			(view as BattleView).seek(4.0)
			(view as BattleView).hold(&"shot")
	await _shot("fight", 20)
	S.cleanup(PREFIX)
	quit()
