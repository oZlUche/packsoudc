## MAP07 截图：出征页的船骸预览、局内的甲板地图。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/map07_shot.gd -- <目录> zh|en setup|map small|medium|large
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
	await _shot("%s_%s" % [part, scale])
	S.cleanup(PREFIX)
	quit()
