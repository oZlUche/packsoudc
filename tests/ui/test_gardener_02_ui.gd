## GARDENER-02 的界面：地图上的移栽、收获、林海读数，野炊窗，种子角标，【复种】选方式
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Core := preload("res://tests/run/test_gardener_02.gd")
const PREFIX := "gardener_02_ui"


## 开好一局，站在一个空白点上，手里有 [param cards]，包里清空
static func open(root: Window, cards: Dictionary) -> Node:
	var game: Variant = Setup._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	var c: ChapterDef = f.chapters.filter(func(x: ChapterDef) -> bool: return x.id == &"free_mode")[0]
	for k in [&"map", &"battle", &"bag"]:
		f.meta.coach_seen.append(String(c.coach_for(k)))
	var layout := [{"id": "bag_leather", "x": 0, "y": 0, "rot": 0}, {"id": "bag_leather", "x": 3, "y": 0, "rot": 0}]
	var r := f.begin(c, null, 2, [] as Array[int], f.character_of(&"gardener"), layout, null, &"small", 0, -1, 200)
	if r.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(r.map.entry_ids[0])
	var m: Variant = game.base()
	if m.revealing():
		m.finish_reveal()
	S.skip_opening_pick(m, r)
	if m.rules_open():
		m.close_rules()
	m.cancel_extract()
	Core._take(r, cards)
	Core._clear(r)
	Core._stand(r)
	m._after_move()
	return game


static func _done(game: Node) -> void:
	game.free()
	S.cleanup(PREFIX)


static func _key(m: Variant, id: String) -> Button:
	return m._role_box.get_node_or_null(NodePath(id)) as Button


static func frame_field(t: TestCase, root: Window) -> void:
	t.begin("移栽：地图上点【移栽】挑一件种下，小芽和步数标在点上；走开再回来能收")
	var game: Variant = open(root, {"transplant": 1, "saveseed": 1, "woods": 1})
	var m: Variant = game.base()
	var r: RunState = game.flow.run
	var here := r.travel.current_id
	var pear := Core._put(r, &"mountain_pear")
	Core._put(r, &"copper_ingot")
	t.check(_key(m, "GardenPlant") != null and not _key(m, "GardenPlant").disabled, "空白点上能移栽")
	t.check(_key(m, "GardenHarvest") == null and _key(m, "GardenCook") == null, "没熟没有收获键，没拿野炊没有野炊键")
	m._plant_menu()
	t.eq(m._confirm.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.contains(Names.of(pear.def))).size(), 1, "只列能种的那一件")
	m.cancel_extract()
	t.check(r.board.has_item(pear.uid) and GardenerField.planted(r).is_empty(), "取消不扣东西")
	m._plant_menu()
	m._plant_pick(pear.uid)
	t.check(not r.board.has_item(pear.uid) and GardenerField.planted(r) == ([here] as Array[int]), "点了就种下")
	t.eq(String(m._view.store_labels.get(here, "")), "%s · 还差 3 步" % Names.of(pear.def), "点下面写着种了什么、还差几步")
	t.check(m._view.fields.has(here) and not m._view.fields[here]["ripe"], "点上有小芽")
	t.check(_key(m, "GardenPlant").disabled, "这个点种过了")
	m.close_gifts()
	t.check(_key(m, "GardenWoods") != null, "林海读数常驻")
	r.wait_in_place(3, &"test")
	t.check(m._view.fields[here]["ripe"] and _key(m, "GardenHarvest") != null, "熟了：图标换亮，出收获键")
	t.check(_key(m, "GardenHarvest").tooltip_text.contains("遇敌") and _key(m, "GardenHarvest").tooltip_text.contains("林海"), "收获前写明风险和林海变化")
	_key(m, "GardenHarvest").pressed.emit()
	t.check(GardenerField.planted(r).is_empty() or game.flow.screen != GameFlow.Screen.MAP, "收获走搜索那一套")
	_done(game)


static func frame_pot(t: TestCase, root: Window) -> void:
	t.begin("野炊窗：放进去只做引用，当场写出成品；按下才扣料")
	var game: Variant = open(root, {"campfire": 1, "saveseed": 1})
	var m: Variant = game.base()
	var r: RunState = game.flow.run
	var bean := Core._put(r, &"black_bean")
	var sword := Core._put(r, &"copper_ingot")
	var onion := Core._put(r, &"long_scallion")
	var onion_2 := Core._put(r, &"long_scallion")
	_key(m, "GardenCook").pressed.emit()
	var pot: CampPotPanel = m._confirm.find_children("*", "CampPotPanel", true, false)[0]
	t.check(pot._ok.disabled, "空锅不能烹调")
	pot.toggle(sword.uid)
	t.check(pot.picks.is_empty(), "铜锭放不进锅")
	pot.toggle(bean.uid)
	t.check(pot._body.text.contains("再放" + Names.of(onion.def)) and pot._body.text.contains("葱香豆饭"), "缺什么写出来")
	pot.toggle(onion.uid)
	t.eq([pot._name.text, pot._keep.text, pot._ok.text], ["葱香豆饭", "仅本趟", "烹调（花 2 步）"], "放够了当场换成菜名")
	t.eq(pot._pot.inventory.items().size(), 2, "锅里摆着两件")
	t.check(r.board.has_item(bean.uid) and r.board.has_item(onion.uid), "包里的还在")
	pot._take_out(pot._pot.inventory.items()[0].uid)
	t.eq(pot.picks.size(), 1, "点锅里的就拿出来")
	pot.picks.clear()
	pot.toggle(onion.uid)
	pot.toggle(onion_2.uid)
	t.eq([pot._name.text, pot._keep.text], [Names.of(r.items.get_def(&"vegetable_soup")), "可带出"], "两根大葱是蔬菜汤")
	pot.confirm()
	t.check(m._confirm == null and not r.board.has_item(onion.uid) and r.board.has_item(bean.uid), "按下才扣，只扣锅里的")
	t.check(r.storage.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"vegetable_soup"), "成品在脚下")
	t.check(m._gift_popup != null or not m._gift_queue.is_empty(), "弹「获得」")
	m.close_gifts()
	_done(game)


static func frame_bag(t: TestCase, root: Window) -> void:
	t.begin("背包：种子的悬浮窗、吃料理、服用药材、收起背包时熟了的种子再试一次")
	var game: Variant = open(root, {"campfire": 1, "herbalist": 1, "saveseed": 1})
	var m: Variant = game.base()
	var r: RunState = game.flow.run
	var seed_ := GardenerSeeds.make(r, &"mountain_pear")
	r.board.try_add(seed_, true)
	t.check(String(ItemTooltip.kit_probe.call(seed_)).contains(Names.of(r.items.get_def(&"mountain_pear"))), "种子写着长回什么、还差几步")
	var herb := Core._put(r, &"dried_herbs")
	var dish := GardenerCook._serve(r, GardenerCook.plan(r, [r.items.get_def(&"black_bean"), r.items.get_def(&"long_scallion")] as Array[ItemDef]))
	r.board.try_add(dish, true)
	m.toggle_bag()
	var p: Variant = m.bag_panel()
	var ids := func(uid: int) -> Array: return p.board_actions(uid).map(func(a: ItemActions.Action) -> StringName: return a.id)
	t.check(&"eat_dish" in ids.call(dish.uid) and &"take" in ids.call(herb.uid) and not &"take" in ids.call(seed_.uid), "料理能吃、药材能服用")
	p.eat_dish(dish)
	p.take(herb)
	t.check(GardenModule.of(r).dishes.size() == 1 and GardenModule.of(r).remedy, "吃下去记上了")
	var slate := preload("res://ui/hud/widgets/status_slate_widget.gd").new()
	slate.run = r
	t.check(slate.status_rows().any(func(x: Dictionary) -> bool: return x["name"] == "葱香豆饭" and String(x["side"]).contains("5")), "状态栏列着料理和剩余步数")
	slate.free()
	seed_.state[GardenerSeeds.LEFT] = 0
	m.toggle_bag()
	t.check(not r.board.has_item(seed_.uid) and r.board.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"mountain_pear"), "收起背包：熟了的种子长回来")
	m.close_gifts()
	_done(game)


static func frame_resow(t: TestCase, root: Window) -> void:
	t.begin("复种：头一次拿先选方式，返回不算；第二次不再问")
	var game: Variant = open(root, {"transplant": 1, "saveseed": 1})
	var r: RunState = game.flow.run
	var lv := LevelModule.of(r)
	lv.gain(5000.0, &"test")
	for step in 2:
		lv.offer_qual = false
		lv.offer_ids = [String(GardenModule.RESOW_CARD)] as Array[String]
		var p := LevelPickPanel.new(lv)
		root.add_child(p)
		p.choose(0)
		if step == 0:
			t.check(p.find_child("Resow_stay", true, false) != null and lv.count_of(GardenModule.RESOW_CARD) == 0, "先问方式，牌还没拿")
			(p.find_child("Back", true, false) as Button).pressed.emit()
			t.eq(lv.count_of(GardenModule.RESOW_CARD), 0, "返回什么也没发生")
			p.choose(0)
			(p.find_child("Resow_carry", true, false) as Button).pressed.emit()
			t.eq([lv.count_of(GardenModule.RESOW_CARD), GardenModule.of(r).resow], [1, GardenerField.CARRY_ON], "选了随行苗圃")
		else:
			t.eq([lv.count_of(GardenModule.RESOW_CARD), GardenModule.of(r).resow], [2, GardenerField.CARRY_ON], "再拿直接加")
		p.free()
	_done(game)
