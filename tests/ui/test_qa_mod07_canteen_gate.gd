## QA-Entrust-Coverage（MOD-07 旧食堂面板，P2）：营地备餐 camp.canteen_cook 关了，挂着的旧食堂面板在提交那一刻再看开关 ——
## 锅 ↔ 食材仓拖放（关后拿起 / 关前拿起关后放下）和【烤肉】都拒绝，原物归位，锅、仓、钱、主仓与磁盘不变；重开后只执行一次；
## 只关出发用餐（camp.canteen_eat）营地备餐照常；面板没有卖出 / 转存入口（两块盘不挂动作、不接双击）
extends RefCounted

const H := preload("res://tests/run/test_mod_07_camp.gd")
const P := preload("res://ui/game/canteen_panel.gd")
const AT := Vector2(18, 18)


static func _rig(t: TestCase, root: Window, tag: String) -> Dictionary:
	var c := TestSupport.load_content("free_mode")
	var f := H._flow(c, tag, {})
	H.C355._open(f)
	var a := f.meta.canteen
	var bean := H.A2._new(f, &"black_bean")
	var meat := H.A2._new(f, &"bear_paw")
	t.check(a.pot.try_add(bean, true) and a.store.try_add(meat, true), "%s: bean in the pot, bear paw in the pantry" % tag)
	f.save_meta()
	var drag := DragLayer.new()
	var panel = P.new()
	root.add_child(panel)
	root.add_child(drag)
	panel.setup(f, drag, ThemeDB.fallback_font)
	panel.size = Vector2(1200, 800)
	return {"f": f, "a": a, "bean": bean, "meat": meat, "drag": drag, "panel": panel}


static func _free(r: Dictionary, tag: String) -> void:
	(r["drag"] as Node).free()
	(r["panel"] as Node).free()
	H.S.cleanup(H.A2.PREFIX + tag)


static func _state(r: Dictionary) -> Array:
	var f: GameFlow = r["f"]
	var a: Canteen = r["a"]
	var bean: ItemInstance = r["bean"]
	return [a.pot.get_item(bean.uid) != null, a.store.get_item(bean.uid) != null, a.store.item_count(), f.meta.funds,
		f.meta.warehouse.item_count()]


static func _set_cook(r: Dictionary, on: bool, eat: bool = true) -> void:
	(r["f"] as GameFlow).module_switches = {H.K.CANTEEN_COOK: on, H.K.CANTEEN_EAT: eat}


## 拿起锅里的黑豆；[param switch_off] 真 = 拿在手上时才关；放到食材仓空格，返回放没放下
static func _bean_to_store(r: Dictionary, switch_off: bool = false) -> bool:
	var drag: DragLayer = r["drag"]
	var panel = r["panel"]
	drag._on_grab_requested(panel.pot_view, (r["bean"] as ItemInstance).uid, AT)
	if not drag.is_dragging():
		return false
	if switch_off:
		_set_cook(r, false)
	var store: InventoryView = panel.store_view
	var ok := drag.drop_at(store.global_position + Vector2(3, 3) * store.cell_px + AT)
	if drag.is_dragging():
		drag.cancel()
	return ok


static func frame_closed_drag(t: TestCase, root: Window) -> void:
	t.begin("QA MOD-07 旧食堂面板：关后拿起放下、关前拿起关后放下 —— 都拒绝，原物归位，磁盘不变；重开后只执行一次")
	for late in [false, true]:
		var tag := "m07_gate_%s" % ("late" if late else "off")
		var r := _rig(t, root, tag)
		var f: GameFlow = r["f"]
		if not late:
			_set_cook(r, false)
		var before := _state(r)
		var file := FileAccess.get_file_as_string(f.meta_path)
		var dropped := _bean_to_store(r, late)
		t.eq(f.canteen_open(), false, "%s: canteen_open() false" % tag)
		t.eq(dropped, false, "%s: drop refused" % tag)
		t.eq(_state(r), before, "%s: bean back in the pot; pantry, money, warehouse as before" % tag)
		t.eq(FileAccess.get_file_as_string(f.meta_path), file, "%s: save file unchanged" % tag)
		var disk := MetaSave.read(f.items, f.meta_path, f.meta_rules)
		t.eq([disk.canteen.pot.item_count(), disk.canteen.store.item_count()], [1, 1], "%s: read back pot 1, pantry 1" % tag)
		# 重开：同一只旧面板，这一次照常，且只执行一次
		_set_cook(r, true)
		t.eq(_bean_to_store(r), true, "%s: reopened: the drop goes through" % tag)
		var a: Canteen = r["a"]
		t.eq([a.pot.item_count(), a.store.item_count()], [0, 2], "%s: once: pot 0, pantry 2" % tag)
		disk = MetaSave.read(f.items, f.meta_path, f.meta_rules)
		t.eq([disk.canteen.pot.item_count(), disk.canteen.store.item_count()], [0, 2], "%s: saved once" % tag)
		_free(r, tag)


static func frame_closed_roast(t: TestCase, root: Window) -> void:
	t.begin("QA MOD-07 旧食堂面板：关后【烤肉】直调拒绝，熊掌、主仓、磁盘不变；重开照常烤一次")
	var r := _rig(t, root, "m07_gate_roast")
	var f: GameFlow = r["f"]
	var panel = r["panel"]
	var meat: ItemInstance = r["meat"]
	_set_cook(r, false)
	var before := _state(r)
	var file := FileAccess.get_file_as_string(f.meta_path)
	t.eq(panel.roast(), {}, "closed: roast does nothing")
	t.eq([_state(r), (r["a"] as Canteen).store.get_item(meat.uid) != null], [before, true], "closed: the bear paw stays raw, warehouse as before")
	t.eq(FileAccess.get_file_as_string(f.meta_path), file, "closed: save file unchanged")
	_set_cook(r, true)
	var got: Dictionary = panel.roast()
	t.eq(got.size(), 1, "reopened: one kind roasted (%s)" % str(got))
	t.eq((r["a"] as Canteen).store.get_item(meat.uid), null, "reopened: the bear paw is gone from the pantry")
	t.eq(panel.roast(), {}, "reopened: a second press finds nothing more")
	_free(r, "m07_gate_roast")


static func frame_eat_off_cook_on(t: TestCase, root: Window) -> void:
	t.begin("QA MOD-07 旧食堂面板：只关出发用餐，营地备餐照常（拖放、烤肉、写档）；面板没有卖出 / 转存入口")
	var r := _rig(t, root, "m07_gate_eat")
	var f: GameFlow = r["f"]
	var panel = r["panel"]
	_set_cook(r, true, false)
	t.eq(f.canteen_open(), true, "eat off, cook on: canteen open")
	t.eq(_bean_to_store(r), true, "drag works")
	t.eq(panel.roast().size(), 1, "roast works")
	var disk := MetaSave.read(f.items, f.meta_path, f.meta_rules)
	t.eq([disk.canteen.pot.item_count(), disk.canteen.store.get_item((r["bean"] as ItemInstance).uid) != null], [0, true], "written to disk")
	for v in [panel.pot_view, panel.store_view]:
		var view := v as InventoryView
		t.check(not view.actions_for.is_valid() and view.item_double_clicked.get_connections().is_empty(),
			"%s: no item actions (sell / transfer) and no double-click move" % view.name)
	_free(r, "m07_gate_eat")
