## STALL-01 小摊页，从真实营地走：五次撤离才有这一页；仓库双击摆上、双击收回；不能摆的说一句；加价减价；上次卖掉的；回来说一句
extends RefCounted

const TF := preload("res://tests/ui/test_faction_specialty.gd")
const Stall := preload("res://core/meta/front_stall.gd")


static func _put(f: GameFlow, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id), 0)
	it.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(it, true)
	return it


static func frame_stall(t: TestCase, root: Window) -> void:
	t.begin("STALL-01 · 小摊页：不到五次没有；双击摆、收；锁着的说一句；加价减价、卖出的机会、上次卖掉的、回来那句")
	var game = TF._game(root, {})
	var flow: GameFlow = game.flow
	flow.meta.extractions = 4
	flow._go(GameFlow.Screen.META)
	t.check(not game.base().sub_tab_buttons().has("stall"), "四次：没有这一页")
	flow.meta.extractions = 5
	flow._go(GameFlow.Screen.META)
	var meta = game.base()
	t.check(meta.sub_tab_buttons().has("stall"), "五次：有了")
	var berry := _put(flow, &"bandage")
	var sword := _put(flow, &"longsword")
	meta.show_tab("stall")
	var panel = meta.stall_panel()
	t.check(meta._right.visible, "仓库露着")
	t.is_null(panel.find_child("More", true, false), "桌子空着：没有价")
	meta._shelf.view.item_double_clicked.emit(meta._shelf.view, berry.uid)
	t.check(flow.meta.stall.grid.has_item(berry.uid) and not flow.meta.warehouse.has_item(berry.uid), "双击：摆上去")
	sword.set_locked(true)
	t.check(not panel.put(sword.uid) and flow.meta.warehouse.has_item(sword.uid), "锁着的不动")
	sword.set_locked(false)
	t.check(panel.put(sword.uid), "解了锁就行")
	t.check(not panel._dirty, "存过了")
	var on_disk := FileAccess.get_file_as_string(flow.meta_path)
	t.check(on_disk.contains("\"stall\""), "在存档里")
	var line: Node = panel.find_child("Price_longsword_%d" % sword.uid, true, false)
	t.not_null(line, "长剑有一行价")
	var odds: String = line.find_child("Odds", true, false).text
	var was: int = flow.meta.stall.ask_of(sword, flow.sell_ratio())
	line.find_child("More", true, false).pressed.emit()
	t.eq(flow.meta.stall.ask_of(sword, flow.sell_ratio()), was + Stall.step_of(sword, flow.sell_ratio()), "加价")
	t.check(line.find_child("Odds", true, false).text != odds, "机会跟着变")
	while not line.find_child("Less", true, false).disabled:
		line.find_child("Less", true, false).pressed.emit()
	t.eq(flow.meta.stall.ask_of(sword, flow.sell_ratio()), Stall.base_of(sword, flow.sell_ratio()), "减到收购价为止")
	t.check(panel.take_back(sword.uid) and flow.meta.warehouse.has_item(sword.uid), "收回仓库")
	t.is_null(panel.find_child("Last", true, false), "还没卖过")
	for n in 30:
		if flow.meta.stall.grid.has_item(berry.uid):
			flow.stall_sold = flow.meta.stall.after_run(flow.meta, "ui%d" % n, flow.sell_ratio())
	t.eq(flow.stall_sold.x, 1, "卖了一件")
	panel.refresh()
	t.not_null(panel.find_child("Last", true, false), "写着上次的")
	meta._refresh()
	t.eq(flow.stall_sold, Vector2i.ZERO, "说过一句就清")
	game.queue_free()
	TF.Support.cleanup(TF.PREFIX)
