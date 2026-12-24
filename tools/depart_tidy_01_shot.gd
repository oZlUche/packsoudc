## DEPART-TIDY-01 截图：选图页，所有出发前选项都开着的存档
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/depart_tidy_01_shot.gd -- <目录> zh|en small|medium|large <章节>
extends SceneTree

const T := preload("res://tests/meta/test_sluice_01.gd")
var _tag := ""


func _initialize() -> void:
	_go.call_deferred()


func _shot(name: String, frames := 40) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s_%s.png" % [_tag, name])


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	_tag = "%s/%s_%s_%s" % [a[0], a[1], a[2], a[3]]
	var game = T._game(root, 100)
	var flow: GameFlow = game.flow
	UiText.lang = a[1]
	flow.settings.text_size = StringName(a[2])
	UiTheme.set_text_size(StringName(a[2]))
	for id in ["base_tour", "god_pick", "level_pick"]:
		flow.meta.coach_seen.append(id)
	flow.meta.pace = {}
	for c in flow.chapters:
		flow.meta.core_clears.append(c.id)
	for d in flow.difficulties:
		if d.requires_unlock != &"":
			flow.meta.grant_unlock(d.requires_unlock)
	var setup = T._at_map(game, StringName(a[3]), 120)
	setup.choose_scale(&"medium")
	await _shot("平时", 60)
	if setup.has_method("open_extras"):
		setup.open_extras(true)
		await _shot("展开")
		setup.choose_night(true)
		setup.choose_rule(BoardVow.NO_DROP)
		setup.choose_sluice(0)
		setup.choose_difficulty(flow.available_difficulties().size() - 1)
		setup._extras.hinted.emit(setup._extras.find_child("Night_2", true, false), Night.tip())
		await _shot("选了三样")
		setup.open_extras(false)
		await _shot("折起")
	game.queue_free()
	quit()
