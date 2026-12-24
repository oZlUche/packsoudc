## DAILY-01 截图：地图协会那页的木牌、【今天的路】、翻看以前的一次、【这周的路】、结算页、回营的「获得」。字号用最大一档
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 --script res://tools/road_01_shot.gd -- <目录> zh|en
extends SceneTree

const Fixture := preload("res://tests/ui/test_setup_180.gd")
const T := preload("res://tests/ui/test_steward_01.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String, frames := 25) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _finish(f: GameFlow) -> void:
	f.run.boss_cleared = true
	f.run.phase = RunState.Phase.EXTRACTED
	f._show_result()


func _go() -> void:
	await process_frame
	var game = Fixture._game(root, T.PREFIX, true)
	var f: GameFlow = game.flow
	RoadTrip.drop_files(RoadTrip.path_of(f.save_path), RoadTrip.path_of(f.meta_path))
	UiText.lang = _lang
	UiTheme.set_text_size(&"large")
	for id in ["base_tour", "god_pick", "level_pick"]:
		f.meta.coach_seen.append(id)
	Commissions.arrive(f.meta.commissions, 9, [&"free_mode", &"clockwork_hourglass"])
	for x in Commissions.listed_factions():
		f.meta.set_flag(StringName("arrival_seen_" + String(x.id)))
	T.ready_trip(game, [&"knife", &"whetstone", &"ration"])
	print("木牌 ", f.road_open(), " ", Commissions.listed_factions().map(func(x: FactionDef) -> StringName: return x.id))
	game.base().show_tab("commissions")
	game.base()._commissions.show_faction(AtlasPerks.FACTION)
	await _shot("board", 5)
	var plate: Control = game.base()._commissions.find_child("RoadBoard", true, false)
	var up: Node = plate
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		(up as ScrollContainer).ensure_control_visible(plate)
	await _shot("board")
	var sheet := RoadSheet.open(game.base(), f, SameRoad.DAY)
	await _shot("day")
	sheet.go()
	await _shot("map", 60)
	_finish(f)
	await _shot("result", 60)
	f.finish_result()
	await _shot("home")
	sheet = RoadSheet.open(game.base(), f, SameRoad.DAY)
	sheet.show_past(SameRoad.today())
	await _shot("past")
	sheet.close()
	sheet = RoadSheet.open(game.base(), f, SameRoad.WEEK)
	await _shot("week")
	sheet.go()
	await _shot("week_map", 60)
	_finish(f)
	await _shot("week_result", 60)
	f.finish_result()
	await _shot("week_home")
	game.free()
	quit()
