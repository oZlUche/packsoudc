## RULE-RUN-01 截图：出征页立个规矩、地图上的键和放弃页、陈列室的墙
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/rule_run_01_shot.gd -- <目录> zh|en
extends SceneTree

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "rule_01_shot"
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
	f.meta.core_clears.append(&"free_mode")
	f.meta.pace = {}     # 老存档：规矩早就露面了
	f.to_main_menu()
	f.new_run()
	UiText.lang = _lang
	var setup = game.base()
	for i in f.characters.size():
		if f.characters[i].id == &"marcus":
			setup.choose_character(i)
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.show_page(0)
	setup.open_bar(setup.BAR_RULE)
	setup.choose_rule(BoardVow.ONE_BAG)
	await _shot("setup", 60)
	f.vow = BoardVow.NO_DROP
	f.begin(f.chapter_of(&"free_mode"), null, 5, [] as Array[int], setup.character(), [], null, &"small")
	f.pick_spawn(f.run.map.entry_ids[0])
	await _shot("map", 60)
	var map: Node = root.find_children("RuleKey", "", true, false)[0].get_parent()
	map.ask_rule()
	await _shot("give_up", 30)
	map.close_rule()
	for i in 13:
		f.meta.rule_marks.get_or_add(String(BoardVow.ALL[(i * 3) % 4]), []).append({"who": "marcus", "map": "free_mode", "steps": 20 + i, "run": str(i)})
	f.meta.rule_marks[String(BoardVow.STILL)] = f.characters.map(func(c: CharacterDef) -> Dictionary: return {"who": String(c.id), "map": "free_mode", "steps": 30, "run": String(c.id)})
	var gallery := preload("res://ui/game/gallery_panel.gd").new()
	var back := ColorRect.new()
	back.color = Color("3a342c")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	layer.add_child(back)
	gallery.rule_mode = true
	layer.add_child(gallery)
	gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 60)
	gallery.setup(f)
	await _shot("wall", 40)
	S.cleanup(PREFIX)
	quit()
