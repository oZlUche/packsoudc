## JOINT-04 走查：四种联合服务各走一趟，固定地图 two_shops_beasts。复制到 tools/ 下跑：
##   xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 -s res://tools/_walk_x.gd -- <目录> [en] [只跑哪一段]
extends SceneTree

const T := preload("res://tests/ui/test_joint_04.gd")
const F := preload("res://tests/ui/test_faction_specialty.gd")
const J2 := preload("res://tests/ui/test_joint_02.gd")
const J := preload("res://core/meta/joint_services.gd")
var _dir := "/tmp"
var _t := TestCase.new()


func _initialize() -> void:
	_dir = OS.get_cmdline_user_args()[0]
	if OS.get_cmdline_user_args().has("en"):
		UiText.lang = "en"
	_go()


func _shot(name: String, frames := 30) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_dir, name], 0.82)
	print("图：", name)


func _start(service: StringName) -> Array:
	var game = T._game(root, 100)
	if OS.get_cmdline_user_args().has("en"):
		UiText.lang = "en"
	for id in ["base_tour", "god_pick", "level_pick", "shop_first_visit"]:
		game.flow.meta.coach_seen.append(id)
	var setup = F._setup(game)
	print("选上 ", service, "：", setup.choose_joint(service))
	if service == J.ECOLOGY:
		setup.show_page(0)
		setup.open_bar(setup.BAR_SPECIALTY)
		setup.show_joint_page(true)
		await _shot("setup")
	var run: RunState = F._depart(_t, game, setup)
	if run.travel.current_id < 0:
		run.pick_spawn(1)
	run.wallet.earn(200, &"test")
	await process_frame
	return [game, run, JointModule.of(run)]


func _go() -> void:
	await process_frame
	var full := {}
	for f in ["legion", "cartographers", "growers", "greylamp", "society", "pantheon", "hunters", "envoy"]:
		full[f] = 100
	var all = F._game(root, full)
	UiText.lang = "en" if OS.get_cmdline_user_args().has("en") else "zh"
	all.flow.meta.commissions.grants["canteen"] = true
	var page = F._setup(all)
	page.show_page(0)
	page.open_bar(page.BAR_SPECIALTY)
	page.show_joint_page(true)
	await _shot("twelve")
	F._close(all)
	var got: Array = await _start(J.ECOLOGY)
	var map = got[0].base()
	map.use_joint()
	map.joint_panel().pick_want(&"snow_lynx")
	await _shot("ecology-pick")
	map.joint_panel().pick_want(&"")
	map.joint_panel()._survey()
	map.map_view().focus(5)
	await _shot("ecology-marked")
	print("活动区：", got[2].areas, " 绕行：", got[2].detour)
	F._close(got[0])

	got = await _start(J.TRAIL)
	map = got[0].base()
	for id in [&"turnip", &"cabbage"]:
		J2._give(got[0].flow, got[1], id)
	map._sync_station()
	map.use_joint()
	T._press(map.joint_panel(), "Offer_turnip")
	T._press(map.joint_panel(), "Way_8")
	T._press(map.joint_panel(), "Way_12")
	await _shot("trail-pick")
	T._press(map.joint_panel(), "Give")
	await _shot("trail-seen")
	print("看过：", got[2].seen)
	F._close(got[0])

	got = await _start(J.SEEDS)
	for id in [&"turnip", &"cabbage", &"cabbage"]:
		J2._give(got[0].flow, got[1], id)
	var shop = T._shop(got[0], 2)
	for i in 5:
		await process_frame
	shop.use_joint()
	T._press(shop.joint_panel(), "Crop_turnip")
	T._press(shop.joint_panel(), "Crop_cabbage")
	await _shot("seeds-pick")
	var out: Array = shop.joint_panel().find_children("Seed_*", "", true, false)
	(out[1] as Button).pressed.emit()
	T._press(shop.joint_panel(), "Swap")
	await _shot("seeds-got")
	print("地上：", got[1].storage.items().map(func(i: ItemInstance) -> String: return Names.of(i.def)))
	T._done(got[0])

	got = await _start(J.ORDER)
	var run: RunState = got[1]
	shop = T._shop(got[0], 2)
	for i in 5:
		await process_frame
	shop.use_joint()
	var listed := JointMarket.listed(run, 3)
	T._press(shop.joint_panel(), "Goods_%s" % listed[0])
	T._press(shop.joint_panel(), "Goods_%s" % listed[1])
	await _shot("order-ask")
	T._press(shop.joint_panel(), "Ask")
	for r: Dictionary in got[2].order["asked"]:
		print("问：", r)
		if r["has"] and shop.joint_panel().goods.is_empty():
			T._press(shop.joint_panel(), "Goods_%s" % r["id"])
	await _shot("order-lock")
	T._press(shop.joint_panel(), "Lock")
	print("锁了：", got[2].order_line(), " 剩 ", run.wallet.balance)
	run.events.current_shop.leave()
	got[0].flow._flush()
	map = got[0].base()
	map._sync_station()
	map.map_view().focus(3)
	await _shot("order-map")
	shop = T._shop(got[0], 3)
	for inst: ItemInstance in run.events.current_shop.board.items():
		if inst.state.has(JointMarket.ORDER_KEY):
			print("货架：", Names.of(inst.def), " ", run.events.current_shop.tag_price(inst))
	await _shot("order-shelf")
	T._done(got[0])
	quit()
