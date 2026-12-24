## FIELD-01 界面：苗圃的「摆件」一栏能买能摆；地里的摆件拖得动、右键收起，拖不进仓库；堆肥先替玩家选好、能改、能不交
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const M := preload("res://tests/meta/test_field_01.gd")
const M3 := preload("res://tests/meta/test_faction03.gd")


static func _key(from: Node, name_: String) -> Button:
	return from.find_child(name_, true, false) as Button


static func _click(p: Object, cell: Vector2i, button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.position = p.field_view.cell_origin_px(cell) + Vector2.ONE * 10.0
	p._on_field_input(e)


static func frame_gear(t: TestCase, root: Window) -> void:
	t.begin("FIELD-01 · 界面：买、摆、拖、收")
	ItemInstance.reset_uid_counter()
	var f := M._flow(t, 24)
	var s: Control = W178._screen(f, root)
	s.show_tab("nursery")
	var p = s.nursery_panel()
	t.check(_key(p, "Group_gear") == null, "24 声望不露这一栏")
	f.meta.commissions.rep["growers"] = 25
	p.refresh()
	_key(p, "Group_gear").pressed.emit()
	t.check(_key(p, "Put_field_jar") == null, "没买过没有【摆上】")
	_key(p, "Buy_field_jar").pressed.emit()
	p.refresh()
	_key(p, "Put_field_jar").pressed.emit()
	p.refresh()
	var n := f.meta.nursery
	var jar := FieldGear.placed(n, 0)[0]
	t.eq([jar.origin, f.meta.funds], [Vector2i.ZERO, 4960], "摆进第一个空处，扣 40 金")
	var tip: String = p._overlay_tip(p.field_view.cell_origin_px(Vector2i.ZERO) + Vector2.ONE * 10.0)
	t.check(tip.contains("水缸") and tip.contains(UiText.t("gear.move_tip")), "悬停写名字和怎么挪（%s）" % tip)
	var drag: DragLayer = p.drag
	t.check(drag.drop_filter.call(jar, p.field_view.inventory) and not drag.drop_filter.call(jar, f.meta.warehouse.pages[0]), "只能在这片地里挪")
	_click(p, Vector2i.ZERO, MOUSE_BUTTON_LEFT)
	t.check(drag.is_dragging(), "左键拿起来")
	drag.drop_at(p.field_view.global_position + p.field_view.cell_origin_px(Vector2i(2, 2)) + Vector2.ONE * 10.0)
	t.check(not drag.is_dragging() and n.field(0).has_item(jar.uid) and n.gear.has(jar.uid), "放下还是这一件（%s）" % jar.origin)
	p.refresh()
	_click(p, jar.origin, MOUSE_BUTTON_RIGHT)
	t.eq([FieldGear.placed(n, 0).size(), FieldGear.shed_count(n, FieldGear.JAR)], [0, 1], "右键收起")
	_key(p, "Buy_field_jar").pressed.emit()
	p.refresh()
	t.check(_key(p, "Buy_field_jar") == null, "两件买齐，价钱键收走")
	s.queue_free()


static func frame_compost(t: TestCase, root: Window) -> void:
	t.begin("FIELD-01 · 界面：堆肥按下先选好，两样都能改，再按不交")
	ItemInstance.reset_uid_counter()
	var f := M._flow(t)
	M._put(t, f, FieldGear.COMPOST, Vector2i(1, 1))
	M._sow(t, f, &"wild_scallion", Vector2i(1, 0))
	M._sow(t, f, &"sour_wheat", Vector2i(0, 1))
	Nursery.advance(f.meta, "a")
	Nursery.advance(f.meta, "b")
	var s: Control = W178._screen(f, root)
	s.show_tab("nursery")
	var p = s.nursery_panel()
	t.check(_key(p, "Compost") == null, "手上没有食材：不露")
	M3.t_add(f, &"turnip")
	M3.t_add(f, &"mint_bundle")
	p.refresh()
	_key(p, "Compost").pressed.emit()
	t.check(_key(p, "Give_mint_bundle").button_pressed, "先选便宜的薄荷")
	_key(p, "Give_turnip").pressed.emit()
	_key(p, "To_sour_wheat").pressed.emit()
	t.check(_key(p, "Give_turnip").button_pressed and _key(p, "To_sour_wheat").button_pressed, "改成大头菜、酸麦")
	_key(p, "Compost").pressed.emit()
	t.check(p.compost.is_empty() and M3._count(f, &"turnip") == 1, "再按一下不交，什么也没扣")
	_key(p, "Compost").pressed.emit()
	_key(p, "Give_turnip").pressed.emit()
	_key(p, "To_sour_wheat").pressed.emit()
	p.harvest(0)
	t.eq([M3._count(f, &"turnip"), M3._count(f, &"mint_bundle"), M3._count(f, &"sour_wheat"), p.compost], [0, 1, 2, {}], "收获时才扣，酸麦收 2 件")
	s.queue_free()
