## JOINT-05 截图：旧存档那一趟，店里的晶货鉴样、腺体分离。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/joint_05_shot.gd -- <目录> zh|en assay|gland
extends SceneTree

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/ui/test_joint_05.gd")
const E1 := preload("res://tests/meta/test_envoy_01.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go(a[2])


func _shot(name: String, frames := 25) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go(part: String) -> void:
	await process_frame
	var got := T.stand(root, JointServices.ASSAY if part == "assay" else JointServices.GLAND)
	var game = got[0]
	var run: RunState = got[1]
	UiText.lang = _lang
	if part == "assay":
		var mine := E1._give(run, &"fire_crystal_low")
		T.to_shop(game, run, T.M.SHOPS[1])
		game.overlay().leave()
		T.to_shop(game, run, T.M.SHOPS[0])
		await _shot("assay_shop")
		game.overlay().use_joint()
		var panel: JointPanel = game.overlay().joint_panel()
		panel.pick_offering(mine.uid)
		panel.pick_want(JointTrade.offers(run, mine, 3)[-1]["id"])
	else:
		var gland := E1._give(run, &"viper_gland", "loot")
		run.travel.current_id = T.M.RESTS[0]
		run.map.get_node(T.M.RESTS[0]).state = MapNode.State.VISITED
		await _shot("gland_map")
		game.base().use_joint()
		var panel: JointPanel = game.base().joint_panel()
		panel.pick_offering(gland.uid)
		panel.pick_want(&"frost_gland")
	await _shot(part)
	F._close(game)
	quit()
