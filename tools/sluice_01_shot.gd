## SLUICE-01 截图：选图页的开闸一行、预览上的两条路、说明小签、阵营页。
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/sluice_01_shot.gd -- <目录> zh|en <章节> small|medium|large
extends SceneTree

const T := preload("res://tests/meta/test_sluice_01.gd")
var _tag := ""


func _initialize() -> void:
	_go()


func _shot(name: String, frames := 40) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s_%s.png" % [_tag, name])


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	_tag = "%s/%s_%s" % [a[0], a[1], a[2]]
	await process_frame
	var game = T._game(root, 100)
	var flow: GameFlow = game.flow
	UiText.lang = a[1]
	flow.settings.text_size = &"large"
	UiTheme.set_text_size(&"large")
	for id in ["base_tour", "god_pick", "level_pick"]:
		flow.meta.coach_seen.append(id)
	var setup = T._at_map(game, StringName(a[2]), 120)
	setup.choose_scale(StringName(a[3]))
	await _shot("闭闸", 60)
	setup.choose_sluice(0)
	setup._show_side_tip(setup._map_list.find_child("SluiceRow", true, false), setup.sluice_note(0))
	await _shot("一号")
	setup.choose_sluice(1)
	await _shot("二号")
	setup.choose_atlas(true)
	setup._show_side_tip(setup._map_list.find_child("SluiceRow", true, false), setup.sluice_note(0))
	await _shot("底图二")
	flow.meta.commissions.arrived["cartographers"] = true
	flow.show_meta()
	game.base().show_tab("commissions")
	game.base()._commissions.show_sub("reputation")
	await _shot("阵营")
	game.queue_free()
	quit()
