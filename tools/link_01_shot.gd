## LINK-01 截图：打赢核心后的「接着走？」、第二张图的结算
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/link_01_shot.gd -- <目录> zh|en
extends SceneTree

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "link_01_shot"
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


func _go() -> void:
	var game: Node = T180._game(root, PREFIX)
	var f: GameFlow = game.flow
	UiText.lang = _lang
	S.pass_tutorials(f)
	f.meta.pace = {}     # 老存档：接着走早就露面了
	for ch: ChapterDef in f.chapters:
		f.meta.grant_unlock(StringName("main:" + String(ch.id)))
	var rs := f.begin(f.chapter_of(&"free_mode"), null, 5, [] as Array[int], null, [], null, &"small")
	rs.ways_out = true
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	for id: StringName in [&"shortsword", &"round_shield", &"salve", &"knife"]:
		_give(f, id)
	for l in LevelModule.of(rs).pending():
		LevelModule.of(rs).pick(0)
	rs.boss_cleared = true
	for key: String in ["boss_won", "battles_won"]:
		rs.tally[key] = 1
	f._flush()
	f.leave_trophy()     # TROPHY-01
	_give(f, &"steel_axe", true)
	_give(f, &"poison_vial", true)
	(game.overlay() as LinkScreen).choose(f.link_targets()[0])
	await _shot("link")
	var why := f.take_link(f.link_targets()[0])
	if why != "":
		push_error(why)
	await _shot("spawn")
	f.pick_spawn(f.run.map.entry_ids[0])
	S.settle(f)
	f._flush()
	await _shot("map")
	f.run.fail(&"defeat")
	f._flush()
	await _shot("result", 400)
	S.cleanup(PREFIX)
	quit()
