## 作者 12-25：苗圃种什么都不用再拿一件原作物。白、绿的付种苗钱就能一直种，蓝色及以上的一株扣一颗专门的种子；
## 从表里拖进地里也行，落在哪就种在哪；种下的动不了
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
	t.begin("作者 12-25 · 白、绿的不要种子，蓝色及以上每种一颗专门的种子；种子集市常备、局内搜得到；【可播种】的都是苗圃里的作物")
	var c := TestSupport.load_content("free_mode")
	var goods := Market.catalogue(Market.load_rules(), c.items, Market.stall(&"goods"), 1)
	var found := SearchSession.candidates(SearchRules.new(), c.items)
	var seeds := {}
	for crop in Nursery.ORDER:
		var prod := c.items.get_def(StringName(Nursery.CROPS[crop]["product"]))
		t.check(prod != null, "%s 的收成在" % crop)
		t.eq(Nursery.is_free(crop), prod.rarity <= 1, "%s（稀有度 %d）要不要种子" % [crop, prod.rarity])
		if Nursery.is_free(crop):
			continue
		var seed_ := c.items.get_def(Nursery.seed_of(crop))
		t.check(seed_ != null and seed_.has_tag(Nursery.SEED_TAG) and not seeds.has(seed_.id), "%s 有自己的种子" % crop)
		seeds[seed_.id] = true
		t.check(goods.has(seed_.id) and found.has(seed_.id), "%s 买得到、搜得到" % seed_.id)
	t.eq(Nursery.ORDER.size(), Nursery.CROPS.size(), "表里的都排了先后")
	t.check(TagRegistry.is_internal(Nursery.PLANTABLE), "【可播种】玩家看不到")
	for id in c.items.ids(true):
		var d := c.items.get_def(StringName(id))
		if d != null and d.has_tag(Nursery.PLANTABLE):
			t.check(Nursery.crop_for_seed(d) != &"", "%s 苗圃里种得出" % d.id)
		if d != null and d.has_tag(Nursery.SEED_TAG):
			t.check(seeds.has(d.id), "%s 有作物用它" % d.id)
	var finds := {}
	var hits := 0
	for k in 3000:
		for id in SeedDrops.in_search(k, 0, c.items):
			finds[id] = true
			hits += 1
	t.check(absf(hits / 3000.0 - SeedDrops.SEARCH_CHANCE) < 0.02 and finds.size() == seeds.size(), "搜 3000 次翻到 %d 颗，%d 种都有" % [hits, finds.size()])
	t.eq([Nursery.crop_for_seed(c.items.get_def(&"stone_coil")), Nursery.crop_for_seed(c.items.get_def(&"oak_log"))], [&"", &""], "没有【可播种】的，局里不当作物")


static func run_sow(t: TestCase) -> void:
	t.begin("作者 12-25 · 白色的手上一件没有也能一直种；蓝色的一株扣一颗种子，没种子种不了；锁着的种子不动")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	Support.pass_tutorials(f)
	G342._open(f)
	f.meta.funds = 1000
	t.eq(f.sow_crop(0, &"black_bean"), Nursery.WHY_CANTEEN, "食堂没开：食材作物种不了")
	C355._open(f)
	var bean := _new(f, &"black_bean")
	f.meta.warehouse.try_add(bean, true)
	t.eq([f.sow_crop(0, &"black_bean"), f.sow_crop(0, &"black_bean"), f.meta.warehouse.has_item(bean.uid)], ["", "", true], "连种两株，仓库里那件没动")
	t.eq(f.sow_crop(0, &"datura_flower"), Nursery.WHY_SEED, "曼陀罗花：没种子")
	f.meta.warehouse.try_add(_new(f, &"datura_flower"), true)
	t.eq(f.sow_crop(0, &"datura_flower"), Nursery.WHY_SEED, "有花也不行，要种子")
	var kept := _new(f, &"datura_seed")
	kept.set_locked(true)
	for it: ItemInstance in [kept, _new(f, &"datura_seed"), _new(f, &"datura_seed")]:
		f.meta.warehouse.try_add(it, true)
	var had := f.meta.funds
	t.eq([f.sow_fill(0, &"datura_flower"), f.meta.funds, f.meta.warehouse.has_item(kept.uid)], [2, had, true], "【种满】种到种子用完，不另收钱，锁着的留着")
	for k in 4:
		Nursery.advance(f.meta, "r%d" % k)
	t.eq(Nursery.replant_quote(f.meta, 0, c.items)["why"], Nursery.WHY_SEED, "没种子不能复种")
	for k in 2:
		f.meta.warehouse.try_add(_new(f, &"datura_seed"), true)
	var quote := Nursery.replant_quote(f.meta, 0, c.items)
	t.eq([quote["why"], quote["seeds"], quote["net"], quote["fee"]], ["", 2, 8, Nursery.fee(&"black_bean") * 2], "复种：两颗种子、收八件")
	t.eq(f.harvest_replant(0, quote)["why"], "", "复种")
	t.eq([Nursery.seed_picks(f.meta, &"datura_flower").size(), f.meta.nursery.plants(0).size()], [0, 4], "种子用掉，四株都种回去")
	Support.cleanup(PREFIX)


static func run_drop(t: TestCase) -> void:
	t.begin("作者 11-28 · 拖一株进地里：落在哪种在哪、付同样的钱；种不成的那一株直接消失，别的东西退回仓库")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	Support.pass_tutorials(f)
	G342._open(f)
	f.meta.funds = 100
	var had := f.meta.funds
	var log := Nursery.ghost(f.meta, &"oak_log", c.items)
	t.check(_drop(f, log, Vector2i(3, 3)), "拖进地里")
	t.eq([f.plant_dropped(), had - f.meta.funds], [1, Nursery.fee(&"oak_log")], "种下一株，付种苗钱")
	t.eq([f.meta.nursery.crop_of(log.uid), f.meta.nursery.left_of(log.uid), log.origin, Nursery.is_ghost(log)], [&"oak_log", 4, Vector2i(3, 3), false], "就在放手的那格")
	t.check(f.meta.nursery.field(0).is_locked(log.uid), "种下的拿不出来")
	t.eq(f.plant_dropped(), 0, "再查一遍：没有新的")
	var none := Nursery.ghost(f.meta, &"datura_flower", c.items)
	var stone := _new(f, &"flint")
	t.check(_drop(f, none, Vector2i(0, 0)) and _drop(f, stone, Vector2i(1, 0)), "硬塞进去（拖拽层本该拦住）")
	t.eq(f.plant_dropped(), 0, "不算种下")
	t.eq([f.meta.warehouse.has_item(none.uid), f.meta.nursery.field(0).has_item(none.uid)], [false, false], "没种子的花：消失，不白送")
	t.eq([f.meta.warehouse.has_item(stone.uid), f.meta.nursery.field(0).has_item(stone.uid)], [true, false], "燧石退回仓库")
	var back := Nursery.from_dict(f.meta.nursery.to_dict(), c.items)
	t.check(back.field(0).lock_all, "读回来的地也锁着")
	Support.cleanup(PREFIX)


## 苗圃页：地登记进拖拽层；拖拽层只许能种的落进地里
static func frame_drag(t: TestCase, root: Window) -> void:
	t.begin("作者 11-28 · 苗圃页：地能接拖拽；能种的放得进、燧石放不进；只有要种子的纸条才写缺种子")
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
	t.check(not bool(drag.drop_filter.call(_new(f, &"flint"), field)), "燧石放不进")
	t.check(bool(drag.drop_filter.call(_new(f, &"flint"), f.meta.warehouse)), "别处照旧")
	t.check(not bool(drag.drop_filter.call(Nursery.ghost(f.meta, &"turnip", f.items), f.meta.warehouse)), "手上这一株进不了仓库")
	for crop in Nursery.ORDER:
		t.check(not String(p.crop_name(crop)).begins_with("nursery."), "%s 有名字（不是字表键）" % crop)
	t.check(p.find_child("Why_datura_flower", true, false) != null and not p.grab_seed(&"datura_flower"), "曼陀罗花：写着缺种子，拿不起来")
	p.show_group(&"veg")
	t.check(p.find_child("Why_turnip", true, false) == null, "大头菜：不缺")
	t.check(not s._right.visible, "仓库不露，从表里拖")
	var had := [f.meta.funds, f.meta.warehouse.items().size()]
	t.check(p.grab_seed(&"turnip") and drag.is_dragging(), "从表里拿起来")
	drag.cancel()
	t.eq([f.meta.funds, f.meta.warehouse.items().size(), p._hand.items().size()], had + [0], "放弃：没花钱，也没多东西")
	t.check(p.grab_seed(&"turnip"), "再拿起来")
	drag.drop_at(p.field_view.global_position + p.field_view.cell_origin_px(Vector2i(2, 1)) + Vector2.ONE * 10.0)
	var grown := f.meta.nursery.plants(0)
	t.eq([grown.size(), grown[0].origin if not grown.is_empty() else Vector2i.ZERO, had[0] - f.meta.funds], [1, Vector2i(2, 1), Nursery.fee(&"turnip")], "落在哪就种在哪，付种苗钱")
	s.queue_free()
	W178._cleanup()
