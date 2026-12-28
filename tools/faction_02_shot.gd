## FACTION-02 截图：出征页专精栏、神坛上巡礼那一次、地图、炼金页的【转换】。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/faction_02_shot.gd -- <目录> zh|en
extends SceneTree

const T := preload("res://tests/ui/test_faction_specialty_2.gd")
const A354 := preload("res://tests/meta/test_alchemy_354.gd")
const F := preload("res://tests/ui/test_faction_specialty.gd")
const Formal := preload("res://tests/run/p04_formal.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String, frames := 40) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go() -> void:
	await process_frame
	var t := TestCase.new()
	var game = F._game(root, {"growers": 25, "society": 10, "pantheon": 75, "legion": 25, "cartographers": 25, "greylamp": 25})
	var flow: GameFlow = game.flow
	UiText.lang = _lang
	for id in ["base_tour", "god_pick", "level_pick"]:
		flow.meta.coach_seen.append(id)
	flow.meta.commissions.grants[String(Canteen.ID)] = true
	Formal.open_temple(flow, &"brute")
	Pantheon.choose(flow.meta, &"brute")
	var setup = F._setup(game)
	setup.show_page(0)
	setup.open_bar(setup.BAR_SPECIALTY)
	setup.choose_specialty(&"growers")
	await _shot("setup", 80)
	setup.choose_specialty(&"pantheon")
	var run: RunState = F._depart(t, game, setup)
	T._put(run, T._blessable(run), "search")
	T._visit(run, T._rests(run)[0])
	flow._flush()
	await _shot("altar", 80)
	flow.close_altar()
	await _shot("map", 80)
	run.force_extract()
	flow.resume()
	flow.finish_result()
	A354._open(flow)
	flow.meta.dust = 120
	flow.meta.canteen.store.try_add(ItemInstance.create(flow.items.get_def(&"turnip")), true)
	for id: StringName in [&"fire_crystal_low", &"fire_crystal_low", &"ice_crystal", &"cabbage", &"red_berry_cluster", &"iron_ore"]:
		var it := ItemInstance.create(flow.items.get_def(id))
		it.uid = flow.meta.allocate_uid()
		flow.meta.warehouse.admit(it)
	flow.show_meta()
	var camp = game.base()
	camp.close_arrival(Pantheon.FACTION)
	camp.show_tab("alchemy")
	var panel = camp.alchemy_panel()
	flow.meta.coach_seen.append("guide.transmute")
	panel.set_mode(true)
	camp.shelf().select_only([flow.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"fire_crystal_low")[0].uid])
	await _shot("transmute", 80)
	panel.go_btn.pressed.emit()
	await _shot("transmuted", 80)
	camp.shelf().show_extra()
	await _shot("pantry", 40)
	F._close(game)
	quit()
