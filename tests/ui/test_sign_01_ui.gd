extends RefCounted
## SIGN-01 地图上：能立就有键，拼木片的窗（点、拖、换位置、换掉旧的），走到牌子跟前弹出来看；商店写收购价；营地里两个人说一次。

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Board := preload("res://ui/widgets/sign_board.gd")
const PREFIX := "sign01_ui"


static func _mouse(b: Control, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	b._gui_input(e)


static func _drag(b: Control, from: Vector2, to: Vector2) -> void:
	_mouse(b, from, true)
	var m := InputEventMouseMotion.new()
	m.position = to
	b._gui_input(m)
	_mouse(b, to, false)


static func frame_board(t: TestCase, root: Window) -> void:
	t.begin("SIGN-01 · 木片板：点一下放上、再点拿下；拖到哪格放哪格，放不下回原处，拖出板外拿下；零碎空格够就并拢；键盘也行")
	var b: Variant = Board.make([], [], true)
	root.add_child(b)
	b.size = b.custom_minimum_size
	for id: String in RoadSigns.TILES:
		var r: Rect2 = b.tile_rect(id)
		t.check(r.has_area() and Rect2(Vector2.ZERO, b.size).encloses(r), "%s 在窗里" % id)
	_mouse(b, b.tile_rect("food").get_center(), true)
	_mouse(b, b.tile_rect("food").get_center(), false)
	t.eq(b.tiles, [["food", 0]], "点一下放到头一个空处")
	var cell: float = Board.CELL
	_drag(b, b.tile_rect("food").get_center(), b.tile_rect("food").get_center() + Vector2(cell, 0.0))
	t.eq(b.tiles, [["food", 1]], "拖着挪一格")
	_drag(b, b.tile_rect("rest").get_center(), b._cell_rect(1, 3).get_center())
	t.eq(b.tiles, [["food", 1]], "叠着的放不下")
	b.tap("rest")
	t.eq(RoadSigns.in_order(b.tiles), [["food", 0], ["rest", 2]], "前面的让一让")
	b.tap("care")
	t.eq(b.tiles.size(), 2, "满了放不上")
	_drag(b, b.tile_rect("rest").get_center(), Vector2(200, b.size.y - 4.0))
	t.eq(b.tiles, [["food", 0]], "拖出去拿下来")
	b.picked = "care"
	var e := InputEventAction.new()
	e.action = &"ui_accept"
	e.pressed = true
	b._gui_input(e)
	t.eq(RoadSigns.in_order(b.tiles), [["food", 0], ["care", 2]], "确认键放上")
	b.queue_free()


static func frame_map(t: TestCase, root: Window) -> void:
	t.begin("SIGN-01 · 地图屏：能立才有键；满两块要挑一块换掉；立好了键没了；走到牌子跟前弹一次，写着谁、哪天、有人回；营地里说一次")
	S.cleanup(PREFIX)
	var game: Node = Setup._game(root, PREFIX, false)
	Card.prepare(t, game, &"marcus")
	var f: GameFlow = game.flow
	var screen: Variant = game.base()
	var run := f.run
	screen._sync_sign()
	t.check(screen._sign_key == null, "出生点上没有键")
	var at := run.travel.available_moves()[0]
	run.map.get_node(at).state = MapNode.State.VISITED
	run.travel.current_id = at
	screen._sync_sign()
	t.check(screen._sign_key == null, "没有木料没有键")
	run.storage.admit(ItemInstance.create(run.items.get_def(&"hardwood_plank")))
	var row := {"tiles": [["me", 0], ["thanks", 1], ["food", 2]], "depth": 30, "char": "andreus", "day": "2026-12-20", "used": ["food"], "reply": ""}
	f.meta.signs = {"free_mode": [row, row.duplicate(true)]}
	screen._sync_sign()
	t.check(screen._sign_key != null and screen._sign_key.visible, "能立了")
	t.check(screen.open_sign(), "打开")
	var box: RoadSignBox = screen.sign_box()
	var ok := box.find_child("Plant", true, false) as Button
	t.check(ok.disabled, "空板不能立")
	box.board.call("tap", "onward")
	t.check(ok.disabled, "还没挑换掉哪块")
	(box.find_child("Old1", true, false) as Button).pressed.emit()
	t.check(not ok.disabled, "能立了")
	ok.pressed.emit()
	t.check(screen.sign_box() == null and RoadSigns.mine(run) == at, "立好了，窗合上")
	t.check(screen.map_view().road_signs.has(at), "地图上画着")
	screen._sync_sign()
	t.check(not screen._sign_key.visible, "一趟一次")
	# 以前立的一块，就在旁边那个点
	var to: int = run.travel.available_moves()[0]
	var up := row.duplicate(true)
	up.merge({"i": 0, "node": to, "read": false})
	run.map.layout_meta[RoadSigns.KEY]["up"] = [up]
	run.travel.current_id = to
	RoadSigns.arrive(run, to)
	screen._sync_sign()
	box = screen.sign_box()
	t.check(box != null, "弹出来看")
	if box != null:
		var said := "\n".join(Setup._texts(box))
		t.check(said.contains("2026-12-20") and said.contains(RoadSignText.who("andreus")) and said.contains(RoadSignText.REPLIES["marcus"]["zh"]), said)
		(box.find_child("Ok", true, false) as Button).pressed.emit()
	screen._sync_sign()
	t.check(screen.sign_box() == null, "只弹一次")
	screen.refresh()
	t.check(String(screen.map_view().store_labels.get(to, "")).contains(UiText.pick(RoadSignText.TILES["food"])), "点上写着牌子上的话")
	f.meta.sign_talks = {"andreus+marcus": false}
	run._set_phase(RunState.Phase.DEFEATED, &"abandoned")
	f._settle_run()
	f.show_meta()
	var camp: Variant = game.base()
	camp._sync_letter()
	t.check(camp._talk_key.visible, "营地里有人在聊")
	camp.show_sign_talk()
	t.check("\n".join(Setup._texts(camp._talk_sheet)).contains(RoadSignText.TALKS["andreus+marcus"][1]["zh"]), "说的是那一句")
	camp.close_sign_talk()
	t.check(not camp._talk_key.visible, "只说一次")
	game.queue_free()
	S.cleanup(PREFIX)


static func frame_shop(t: TestCase, root: Window) -> void:
	t.begin("SIGN-01 ·「别信他」：头一家店里自己的和商人的都写着收购价；没看过牌子的店不写")
	for has: bool in [true, false]:
		S.cleanup(PREFIX)
		var game: Node = Setup._game(root, PREFIX, true)
		var f: GameFlow = game.flow
		t.eq(NodeTrial.enter(f, {"kind": "shop"}), "", "进店")
		if has:
			var run := f.run
			run.map.layout_meta[RoadSigns.KEY] = {"shop": 0, "up": [{"i": 0, "node": run.travel.current_id, "tiles": [["doubt", 0]], "used": [], "char": "", "reply": "", "read": true}]}
		f._go(GameFlow.Screen.MAP)
		t.check(f.reopen_node() and f.screen == GameFlow.Screen.SHOP, "店开着")
		var layers := game.find_children("Prices", "", true, false)
		t.eq(layers.size(), 2 if has else 0, "价钱")
		for l: Variant in layers:
			for inst: ItemInstance in l.view.inventory.items():
				t.eq(l.price_of.call(inst), f.run.events.current_shop.sell_price_of(inst.def, inst), "收购价")
		game.queue_free()
	S.cleanup(PREFIX)
