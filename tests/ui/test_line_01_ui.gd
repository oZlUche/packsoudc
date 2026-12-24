## LINE-01 流水线屏：地图上写着；点格子铺、点转角转、右键收回，手里的数跟着变；放料、拉杆、看它走完；走不到头东西还在；包里的双击进料，包说原因。中英文
extends RefCounted

const LS := preload("res://tests/ui/test_live_star_09.gd")
const Line := preload("res://tests/run/test_line_01.gd")


static func _open(root: Window, lang := "zh") -> Node:
	var game = LS._game(root)
	UiText.lang = lang
	NodeTrial.enter(game.flow, {"kind": "search", "spot": PuzzleSpot.LINE, "items": "bag_leather,iron_ore,shortsword"})
	var table := game.flow.run.cart as LineTable
	table.board.machines.clear()
	table.board.laid.clear()
	table.board.entry = 1
	table.board.machines[Vector2i(2, 1)] = LineBoard.PRESS
	table.board.machines[Vector2i(4, 2)] = LineBoard.DYE
	table._keep()
	game._overlay._refresh()
	return game


static func _tap(line: LineScreen.LineView, at: Vector2i, key := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = key
	e.pressed = true
	e.position = (Vector2(at) + Vector2.ONE * 0.5) * LineScreen.LineView.PX
	line._gui_input(e)


static func frame_line(t: TestCase, root: Window) -> void:
	t.begin("LINE-01 流水线屏：点格子铺路、转角、收回，放料拉杆，出来的退回背包，屏还开着")
	var game = _open(root)
	var flow: GameFlow = game.flow
	var s: LineScreen = game._overlay
	t.eq(SpotScreen.label(flow.run, flow.run.current_node().id), "没停下来的流水线", "地图上的记号")
	var board := (flow.run.cart as LineTable).board
	_tap(s.line, Vector2i(0, 1))
	t.eq([board.laid.size(), s._tools[LineBoard.BELT].text], [1, "带子 4"], "铺了一块")
	_tap(s.line, Vector2i(0, 1))
	t.eq(board.laid.size(), 0, "再点一下收回")
	_tap(s.line, Vector2i(2, 1))
	t.eq(board.laid.size(), 0, "机器上铺不了")
	for x in [0, 1]:
		s._on_drag(Vector2i(x, 1))
	s.hold(LineBoard.TURN)
	_tap(s.line, Vector2i(3, 1))
	var rot: int = board.laid[Vector2i(3, 1)][1]
	_tap(s.line, Vector2i(3, 1))
	t.eq(board.laid[Vector2i(3, 1)][1], (rot + 1) % 4, "点转角转一下")
	_tap(s.line, Vector2i(3, 1), MOUSE_BUTTON_RIGHT)
	t.check(not board.laid.has(Vector2i(3, 1)) and s._push.disabled, "右键收回；没放料拉不了")
	var ore: ItemInstance = flow.run._owned_now().filter(func(i: ItemInstance) -> bool: return i.def.id == &"iron_ore")[0]
	var bag: ItemInstance = flow.run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.is_bag)[0]
	t.check(s._pick_cart(bag) == null and s._inv.quick_refused.contains("不能上传送带"), "包：说原因")
	t.eq(s._pick_cart(ore), s._cart.bed, "矿石双击进料口")
	InventoryService.transfer_auto(flow.run.holder_of(ore.uid), ore.uid, s._cart.bed)
	t.check(not s._push.disabled and s._state.text.contains("还没接到右边"), "写着还没接通")
	t.check(s.push() and s.running() and not s.push(), "拉了，走着的时候不能再拉")
	t.check(not s.land() and s._cart.bed.has_item(ore.uid) and s._state.text.contains("还能用 3 次"), "停在半路：东西在，次数没少")
	s.hold(LineBoard.BELT)
	for x in [3, 4, 5]:
		_tap(s.line, Vector2i(x, 1))
	t.check(s._state.text.contains("出来：钢锭"), "接通了，写着出来什么：%s" % s._state.text)
	t.check(s.line._get_tooltip(Vector2(2.5, 1.5) * LineScreen.LineView.PX).contains("出来：钢锭"), "机器的悬浮说明")
	t.check(s.push(), "再拉")
	for i in 8:
		s.line.show_at(float(i))
	t.check(s.land(), "走到头")
	var next: LineScreen = game._overlay
	t.check(next != null and next != s and next._state.text.contains("还能用 2 次"), "屏又开着，剩两次")
	t.check(flow.run._owned_now().any(func(i: ItemInstance) -> bool: return i.uid == ore.uid and i.def.id == &"steel_ingot"), "手上是钢锭")
	t.check(next.escape() and flow.screen == GameFlow.Screen.MAP, "收起回地图")
	LS._close(game)


static func frame_en(t: TestCase, root: Window) -> void:
	t.begin("LINE-01 流水线屏：英文没有漏的中文，线索有名字")
	var game = _open(root, "en")
	var s: LineScreen = game._overlay
	for node in s.find_children("*", "Label", true, false) + s.find_children("*", "Button", true, false):
		for ch: String in node.text:
			if ch.unicode_at(0) >= 0x4e00 and ch.unicode_at(0) < 0xa000:
				t.check(false, "中文：%s" % node.text)
				break
	for id in ItemAffixes.rules()["candidates"]:
		t.check(LineScreen.clue_word(id) != "" and not LineScreen.clue_word(id).contains("."), "%s：%s" % [id, LineScreen.clue_word(id)])
	UiText.lang = "zh"
	LS._close(game)
