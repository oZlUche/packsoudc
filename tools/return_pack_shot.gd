## BAG-EVEN-02 截图：带着折返包走到一处，看包上、悬浮窗、状态栏写的剩几步；走两步回头路再看，再走第三步
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/return_pack_shot.gd -- <目录> zh|en
extends SceneTree

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "return_pack_shot"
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
	var hard: DifficultyDef = f.difficulties.filter(func(d: DifficultyDef) -> bool: return d.id == &"normal")[0]
	var rs := f.begin(f.chapter_of(&"free_mode"), null, 5, [] as Array[int], null, [], hard, &"small")
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	rs.board.clear()
	rs.board.place(ItemInstance.create(f.items.get_def(&"return_pack")), Vector2i(0, 0))
	rs.board.place(ItemInstance.create(f.items.get_def(&"iron_ore")), Vector2i(0, 0))
	rs.board.place(ItemInstance.create(f.items.get_def(&"bag_leather")), Vector2i(2, 0))
	var lv := LevelModule.of(rs)
	for n in 5:
		if lv.pending() > 0:
			lv.offer()
			lv.pick(0)
	var here := rs.travel.current_id
	var to: int = rs.travel.available_moves()[0]
	rs.map.get_node(to).type = &"safe"
	var steps: Array[int] = [to, here, to, here]
	for i in steps.size():
		var said := int(ActionPreview.of(rs, [steps[i]] as Array[int])[ActionPreview.ACTIONS])
		if f.has_method("travel_to"):
			f.travel_to(steps[i])
		else:
			rs.travel.step_to(steps[i])
		S.settle(f)
		f._flush()
		print("STEP %d 预览 %d 真走 %d 剩 %d" % [i, said, rs.travel.last_cost, HaulRelief.backs_left(rs)])
		for c in root.find_children("*", "LevelPickPanel", true, false):
			c.queue_free()
		if i != 1:
			game.base().toggle_bag()
			await _shot("step%d" % i, 60)
			game.base().toggle_bag()
	S.cleanup(PREFIX)
	quit()
