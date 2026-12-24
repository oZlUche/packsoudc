## 作者 11-28：苗圃只有几种默认作物不用持有就能种；别的要一件带隐藏标签【可播种】的种苗（就是收成本身），
## 纸条上【种下】从仓库 / 食材仓库扣一件，或者直接从仓库拖进地里、落在哪就种在哪；种下的动不了，熟了收两件
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const G342 := preload("res://tests/meta/test_growers_342b3.gd")
const C355 := preload("res://tests/meta/test_canteen_355.gd")
const PREFIX := "nursery_plantable"


static func _new(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	return inst


## 像拖拽层那样：从仓库拿起、放进地里 [param at]
static func _drop(f: GameFlow, inst: ItemInstance, at: Vector2i) -> bool:
	if f.meta.warehouse.has_item(inst.uid):
		f.meta.warehouse.remove(inst.uid)
	return f.meta.nursery.field(0).place(inst, at, 0)


static func run_data(t: TestCase) -> void:
	t.begin("作者 11-28 · 默认作物每栏一种；【可播种】是内部标签，带它的每件都对得上一种作物，种苗就是收成本身")
	var c := TestSupport.load_content("free_mode")
	var defaults: Array[StringName] = []
	for crop in Nursery.ORDER:
		if Nursery.is_default(crop):
			defaults.append(crop)
	t.eq(defaults, [&"rope_hemp", &"sour_wheat", &"wild_scallion", &"wild_berry"] as Array[StringName], "默认四种：绳麻、酸麦、野葱、野莓")
	for g in Nursery.GROUPS:
		t.eq(Nursery.crops_in(g).filter(func(x: StringName) -> bool: return Nursery.is_default(x)).size(), 1, "%s 一栏一种默认" % g)
	t.check(TagRegistry.is_internal(Nursery.PLANTABLE), "【可播种】玩家看不到")
	var tagged := 0
	for id in c.items.ids(true):
		var d := c.items.get_def(StringName(id))
		if d == null or not d.tags.has(Nursery.PLANTABLE):
			continue
		tagged += 1
		var crop := Nursery.crop_for_seed(d)
		t.check(crop != &"", "%s 能种出东西" % d.id)
		t.eq(StringName(Nursery.CROPS[crop]["product"]), d.id, "%s 种下去收的还是它" % d.id)
		t.check(int(Nursery.CROPS[crop]["yield"]) >= 2, "%s 一件种下收两件以上（不然白种）" % d.id)
	for crop in Nursery.ORDER:
		for id in (Nursery.CROPS[crop]["seed"] as Dictionary):
			var d := c.items.get_def(StringName(id))
			t.check(d != null and d.tags.has(Nursery.PLANTABLE), "%s 的种苗 %s 带【可播种】" % [crop, id])
		var prod := c.items.get_def(StringName(Nursery.CROPS[crop]["product"]))
		t.check(prod != null, "%s 的收成在" % crop)
	t.eq(tagged, 17, "带【可播种】的 17 件")
	t.eq(Nursery.crop_for_seed(c.items.get_def(&"rope_coil")), &"", "麻绳不能种")


static func run_drop(t: TestCase) -> void:
	t.begin("作者 11-28 · 从仓库拖一件黑豆进地里：落在哪种在哪、扎在地里拿不出、三局熟、收两件；不能种的退回仓库")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	Support.pass_tutorials(f)
	G342._open(f)
	var bean := _new(f, &"black_bean")
	t.check(f.meta.warehouse.try_add(bean, true), "仓库里一件黑豆")
	t.eq(Nursery.why_not_seed(f.meta, bean.def), Nursery.WHY_CANTEEN, "食堂没开：食材作物种不了")
	C355._open(f)
	t.eq(Nursery.why_not_seed(f.meta, bean.def), "", "食堂开了：黑豆能种")
	t.eq(Nursery.why_not_seed(f.meta, c.items.get_def(&"rope_coil")), Nursery.WHY_UNKNOWN, "麻绳不能种")
	t.eq(f.sow_crop(0, &"black_bean"), "", "纸条【种下】：从仓库扣那件黑豆")
	t.eq(f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"black_bean").size(), 0, "仓库里的黑豆扣掉了")
	var pantry := _new(f, &"black_bean")
	t.check(f.meta.canteen.store.try_add(pantry, true), "食材仓库里一件黑豆")
	t.eq(f.sow_crop(0, &"black_bean"), "", "食材仓库里的也能当种苗")
	t.check(not f.meta.canteen.store.has_item(pantry.uid), "食材仓库那件扣了")
	t.eq(f.sow_crop(0, &"black_bean"), Nursery.WHY_SEED, "没了：种不了")
	var bean2 := _new(f, &"black_bean")
	f.meta.warehouse.try_add(bean2, true)
	t.check(_drop(f, bean2, Vector2i(3, 3)), "拖进右下角")
	t.eq(f.plant_dropped(), 1, "就地种下一株")
	t.eq(f.meta.nursery.crop_of(bean2.uid), &"black_bean", "这一株是黑豆")
	t.eq(f.meta.nursery.left_of(bean2.uid), int(Nursery.CROPS[&"black_bean"]["runs"]), "还差三局")
	t.eq(f.meta.nursery.field(0).get_item(bean2.uid).origin, Vector2i(3, 3), "就在放手的那格")
	t.check(f.meta.nursery.field(0).is_locked(bean2.uid), "种下的拿不出来")
	t.eq(f.plant_dropped(), 0, "再查一遍：没有新的")
	var rope := _new(f, &"rope_coil")
	t.check(_drop(f, rope, Vector2i(3, 0)), "硬塞一卷麻绳进去（拖拽层本该拦住）")
	t.eq(f.plant_dropped(), 0, "不算种下")
	t.check(f.meta.warehouse.has_item(rope.uid) and not f.meta.nursery.field(0).has_item(rope.uid), "退回仓库")
	for k in 3:
		Nursery.advance(f.meta, "r%d" % k)
	var got := f.harvest_crop(0)
	t.eq(String(got["why"]), "", "熟了收")
	t.eq(int(got["items"]), 6, "三株黑豆收六件")
	var back := Nursery.from_dict(f.meta.nursery.to_dict(), c.items)
	t.check(back.field(0).lock_all, "读回来的地也锁着")
	Support.cleanup(PREFIX)


## 苗圃页：地登记进拖拽层；拖拽层只许能种的落进地里
static func frame_drag(t: TestCase, root: Window) -> void:
	t.begin("作者 11-28 · 苗圃页：地能接拖拽；能种的放得进、麻绳放不进；默认作物的纸条不写缺种苗")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	Support.pass_tutorials(f)
	G342._open(f)
	C355._open(f)
	var s: Control = W178._screen(f, root)
	s.show_tab("nursery")
	var p = s.nursery_panel()
	var drag: DragLayer = s.drag_layer()
	t.check(p.drag == drag and drag.drop_filter.is_valid(), "苗圃拿到了整屏的拖拽层")
	var field: GridInventory = p.field_view.inventory
	t.check(bool(drag.drop_filter.call(_new(f, &"turnip"), field)), "大头菜能放进地里")
	t.check(not bool(drag.drop_filter.call(_new(f, &"rope_coil"), field)), "麻绳放不进")
	t.check(bool(drag.drop_filter.call(_new(f, &"rope_coil"), f.meta.warehouse)), "别处照旧")
	for crop in Nursery.ORDER:
		t.check(not String(p.crop_name(crop)).begins_with("nursery."), "%s 有名字（不是字表键）" % crop)
	p.show_group(&"veg")
	t.check(p.find_child("Why_wild_scallion", true, false) == null, "野葱默认：不缺种苗")
	t.check(p.find_child("Why_turnip", true, false) != null, "大头菜：写着缺种苗")
	t.check(not s._right.visible, "仓库不露，种苗从表里拖")
	var turnip := _new(f, &"turnip")
	t.check(f.meta.warehouse.try_add(turnip, true), "仓库里一件大头菜")
	var was := [f.meta.warehouse.page_of(turnip.uid), turnip.origin]
	p.refresh()
	t.check(p.grab_seed(&"turnip") and drag.is_dragging(), "从表里拿起来")
	drag.cancel()
	t.eq([f.meta.warehouse.page_of(turnip.uid), turnip.origin], was, "放弃：回仓库原处")
	t.check(p.grab_seed(&"turnip"), "再拿起来")
	drag.drop_at(p.field_view.global_position + p.field_view.cell_origin_px(Vector2i(2, 1)) + Vector2.ONE * 10.0)
	t.eq([f.meta.nursery.crop_of(turnip.uid), turnip.origin, f.meta.warehouse.has_item(turnip.uid)], [&"turnip", Vector2i(2, 1), false], "落在哪就种在哪，仓库里扣掉")
	s.queue_free()
	W178._cleanup()
