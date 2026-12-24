## POT-01：食堂页的锅具一栏、右键收起、出发吃掉一锅后锅具还在
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T355 := preload("res://tests/meta/test_canteen_355.gd")


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("POT-01 · 食堂页：49 不露；50 买、摆、右键收起；悬浮窗写用处；出发后食材吃掉、铁板还在锅里")
	var game = F._game(root, {"greylamp": 49})
	var flow: GameFlow = game.flow
	flow.meta.commissions.grants[String(Canteen.ID)] = true
	flow.meta.funds = 500
	flow.show_meta()
	game.base().show_tab("canteen")
	var panel = game.base()._canteen
	t.eq(panel._ware_box.get_child_count(), 0, "49：没有这一栏")
	flow.meta.commissions.rep["greylamp"] = 50
	flow.sync_canteen()
	panel.refresh()
	var c := flow.meta.canteen
	var key := func(row: String, name: String) -> Button: return panel._ware_box.find_child(row, true, false).find_child(name, true, false) as Button
	t.check(key.call("pot_griddle", "Put") == null, "没买：没有【摆上】")
	(key.call("pot_griddle", "Buy") as Button).pressed.emit()
	panel.refresh()
	t.eq([flow.meta.funds, Cookware.owned(c, Cookware.GRIDDLE)], [420, 1], "80 金一块")
	(key.call("pot_griddle", "Put") as Button).pressed.emit()
	panel.refresh()
	var it := c.wares[0]
	t.check(c.pot.has_item(it.uid) and key.call("pot_griddle", "Put") == null, "摆上了")
	var tip := Glossary.strip_bbcode(String(ItemTooltip.describe_full(it, c.pot).get("pot", "")))
	t.check(tip.contains("50%"), "悬浮窗：%s" % tip)
	panel.pot_view.item_context.emit(panel.pot_view, it.uid)
	panel.refresh()
	t.check(not c.pot.has_item(it.uid) and key.call("pot_griddle", "Put") != null, "右键收起")
	flow.cookware(&"put", Cookware.GRIDDLE)
	var meat := T355._inst(flow.items, &"spider_leg_meat", flow.meta.allocate_uid())
	t.check(c.pot.place(meat, it.origin + Vector2i(2, 0)), "肉贴着铁板")
	t.check(flow.canteen_eat(), "开饭")
	var run: RunState = F._depart(t, game, F._setup(game))
	t.eq([c.food_count(), c.pot.has_item(it.uid)], [0, true], "食材吃掉，铁板还在")
	t.eq(float(MealModule.of(run).meal["flat"]["max_stamina"]), 9.0, "进局的是加过的数")
	F._close(game)
