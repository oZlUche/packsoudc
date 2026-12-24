extends RefCounted
## DISH-01：正饱着一道地方菜时再吃别的，先问一声；「先不吃」什么也不变，「吃」才换掉。

const Shop := preload("res://tests/ui/test_qa_shop_use.gd")


static func frame_ask_first(t: TestCase, root: Window) -> void:
	t.begin("DISH-01 · 换掉之前先问一声")
	var o := Shop._open(root)
	var screen: Variant = o["screen"]
	var f: GameFlow = o["flow"]
	var fm := FoodModule.of(f.run)
	var wing := Shop._add(f, &"cliff_wing")
	t.check(screen._inv.eat_food(wing), "没饱着地方菜：直接吃")
	t.eq(root.find_children("NoticeModal", "", true, false).size(), 0, "不问")
	var food := Shop._add(f, &"ration")
	t.check(not screen._inv.eat_food(food), "再吃口粮：先不吃")
	var box := _box(root)
	t.not_null(box, "问一声")
	box.key(UiText.t("dish.swap_no")).pressed.emit()
	t.eq([fm.dish()["id"], f.run.board.has_item(food.uid)], ["cliff_wing", true], "先不吃：都在")
	screen._inv.eat_food(food)
	_box(root).key(UiText.t("dish.swap_yes")).pressed.emit()
	t.eq([fm.dish().is_empty(), f.run.board.has_item(food.uid), fm.count()], [true, false, 1], "吃：换掉了")
	Shop._done(o)


static func _box(root: Node) -> NoticeModal:
	var list := root.find_children("NoticeModal*", "", true, false)
	return list[-1] as NoticeModal if not list.is_empty() else null
