## ENVOY-02 截图：声望页、借展厅、出征页的展品、店里代订和取货。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/envoy_02_shot.gd -- <目录> zh|en
extends SceneTree

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/ui/test_envoy_01.gd")
const M := preload("res://tests/meta/test_envoy_01.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String, frames := 30) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


## 大字
func _large(flow: GameFlow) -> void:
	UiText.lang = _lang     # 进游戏时按设置改回了中文
	flow.settings.text_size = &"large"
	UiTheme.set_text_size(&"large")


func _go() -> void:
	await process_frame

	const T2 := preload("res://tests/ui/test_envoy_02.gd")
	var game = T._game(root, 100, M.EARLY)
	var flow: GameFlow = game.flow
	_large(flow)
	for id in ExhibitHall.pool(flow.items, 0).slice(0, 2) + ExhibitHall.pool(flow.items, 1).slice(0, 2):
		T2.M2._store(flow, id)
	T2._small(flow)
	var s = T._camp(game)
	s._commissions.show_sub("reputation")
	await _shot("1_rep")
	var mine: ItemInstance = ExhibitHall.pledgeable(flow.meta)[0]
	s._pledge = mine.uid
	s._exhibit = ExhibitHall.offers(flow.meta, flow.items, GridTidy.kind_of(mine.def))[1]
	s.show_exhibit()
	await _shot("2_hall")
	var cell: Control = s._arrival.find_child("Exhibits", true, false).find_children("Pick_*", "", true, false)[1]
	cell.mouse_entered.emit()
	await _shot("2b_tip")
	cell.mouse_exited.emit()
	s.borrow_exhibit()
	await _shot("3_borrowed")
	s._close_choice()
	var setup = F._setup(game)
	setup.choose_specialty(M.ENVOY)
	setup.show_page(1)
	await _shot("4_setup")
	var run: RunState = F._depart(TestCase.new(), game, setup)
	run.wallet.earn(3000, &"shot")
	var shops: Array = M.Licence._shops(run.map, run.map.entry_ids[0])
	run.travel.current_id = shops[0]
	run.events._open_shop(run.map.get_node(shops[0]))
	flow._flush()
	var screen = game.overlay()
	var goods: ItemInstance = screen._session.board.items().filter(AdvanceOrderModule.of(run).offered)[0]
	screen.book(goods.uid)
	await _shot("5_booked")
	screen.leave()
	flow._flush()
	run.events._open_shop(run.map.get_node(shops[0]))
	flow._flush()
	await _shot("6_collect")
	F._close(game)
	quit()
