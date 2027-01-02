## JOINT-05（docs/plans/2026-12-15-joint-rewards.md 第一节）的规则：晶货鉴样、腺体分离各三档，刻印试样只剩带着的缺件；服务已取消，守的是旧存档那一趟。
## 都在固定地图「两家店、两处休息点、两种野兽」上直接站到那个点，不走整局
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const E1 := preload("res://tests/meta/test_envoy_01.gd")
const J := preload("res://core/meta/joint_services.gd")
const Old := preload("res://tests/run/joint_old.gd")
const MAP := "two_shops_two_beasts"
const SHOPS := [2, 3]
const RESTS := [4, 5]
const REPS := [35, 55, 75]


static func _begin(c: TestSupport.Content, rep: int, service: StringName) -> Array:
	var f := E1._flow(c)
	var s := f.begin(TestSupport.on_map(c.chapter, MAP), null, 7, [] as Array[int], null, [], null, &"", 0, 1)
	if s != null:
		s.board.requires_bag = false
		s.wallet.earn(2000, &"test")
		Old.ride(s, service, Old.tier_of(rep))
	return [f, s]


static func _again(f: GameFlow, s: RunState) -> RunState:
	return RunSave.from_text(RunSave.to_text(s), f.items, f.enemies, f.sets)


static func run_assay(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	for rep: int in REPS:
		t.begin("JOINT-05 · 晶货鉴样走一趟（%d）" % rep)
		var got := _begin(c, rep, J.ASSAY)
		var f: GameFlow = got[0]
		var s: RunState = got[1]
		var mod := JointModule.of(s)
		t.eq(mod.why_not(), UiText.t("joint.at_shop"), "不在店里")
		E1._open(s, SHOPS[1])
		var shop := E1._open(s, SHOPS[0])
		t.eq(mod.why_not(), UiText.t("joint.need_crystal"), "没有晶石")
		var mine := E1._give(s, &"fire_crystal_low")
		t.eq(mod.why_not(), "", "能用")
		var rows := JointTrade.offers(s, mine, mod.tier)
		t.eq(rows.map(func(r: Dictionary) -> StringName: return r["id"]), [&"ice_crystal_low"] if rep < 75 else [&"ice_crystal_low", &"lightning_crystal_low"], "货架上有的；三档还能订没有的")
		if rep == 75:
			var full := ShopSession.price_for(c.items.get_def(&"lightning_crystal_low"), shop.rules)
			t.eq([rows[1]["uid"], rows[1]["extra"], rows[1]["pay"] >= rows[1]["extra"]], [0, ceili(full * 0.2), true], "加价两成，向上取整，写在总价里")
		t.eq(mod.other_shop().get("node", -1), -1 if rep == 35 else SHOPS[1], "二档起能对照另一家")
		if rep >= 55:
			t.eq(JointTrade.compare(s, mine, mod.other_shop()["quotes"]).keys(), [&"lightning_crystal_low"], "另一家有闪电的")
			var mid := _again(f, s)
			t.eq(JSON.stringify(JointModule.of(mid).to_dict()), JSON.stringify(mod.to_dict()), "读档还记得")
			mid.dispose()
		t.eq(mod.assay(mine.uid, &"fire_crystal_low"), "", "不能换同一种")
		var want: StringName = rows[-1]["id"]
		var pay := int(rows[-1]["pay"])
		var had := s.wallet.balance
		var purse := shop.purse
		var worth := ItemValue.of_instance(mine)
		var at := mine.origin
		if pay > 0:
			s.wallet.spend(had, &"test")
			t.eq(mod.assay(mine.uid, want), "", "钱不够不换")
			t.check(s.board.has_item(mine.uid) and not mod.used, "晶石还在，次数还在")
			s.wallet.earn(had, &"test")
		t.check(mod.assay(mine.uid, want) != "", "换")
		var fresh: ItemInstance = s.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == want)[0]
		t.eq([had - s.wallet.balance, shop.purse - purse, fresh.origin], [pay, pay, at], "补了差价，待在原位")
		t.check(not s.board.has_item(mine.uid) and shop.board.has_item(mine.uid), "原来那枚归店里")
		t.check(ItemValue.of_instance(fresh) - worth <= pay and shop.sell_price_of(fresh.def, fresh) - shop.sell_price_of(mine.def, mine) <= pay, "不赚钱")
		t.check(mod.used and mod.why_not() == UiText.t("joint.used"), "一局一次")
		var back := _again(f, s)
		E1._open(back, SHOPS[1])
		t.eq(JointModule.of(back).assay(fresh.uid, &"fire_crystal_low"), "", "读档到别家也不能再换")
		back.dispose()
		s.dispose()
		Support.cleanup(E1.PREFIX)


static func run_assay_gap(t: TestCase) -> void:
	t.begin("JOINT-05 · 晶货鉴样：讨过价的店、碎了的晶石，来回换都不赚；店里桌上有东西先别换；只补不找")
	var c := TestSupport.load_content("free_mode")
	var s: RunState = _begin(c, 100, J.ASSAY)[1]
	var shop := E1._open(s, SHOPS[0])
	var mine := E1._give(s, &"fire_crystal_low")
	for mult: float in [1.0, 0.5, 0.1]:
		shop.price_mult = mult
		for broken: bool in [false, true]:
			if broken:
				mine.state["charges"] = 0
			for row in JointTrade.offers(s, mine, 3):
				var def := c.items.get_def(row["id"])
				var got: ItemInstance = shop.board.get_item(int(row["uid"])) if int(row["uid"]) > 0 else ItemInstance.create(def)
				t.check(int(row["pay"]) >= int(row["extra"]) and ItemValue.of_instance(got) - ItemValue.of_instance(mine) <= int(row["pay"]), "%.1f 倍价、碎=%s、%s" % [mult, broken, def.id])
			mine.state.erase("charges")
	shop.price_mult = 1.0
	var sword: ItemInstance = shop.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"shortsword")[0]
	InventoryService.transfer_auto(shop.board, sword.uid, s.board)
	shop.sync()
	t.eq(JointModule.of(s).why_not(), UiText.t("shop.refresh_table"), "桌上有东西")
	s.dispose()
	Support.cleanup(E1.PREFIX)


static func run_gland(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	for rep: int in REPS:
		t.begin("JOINT-05 · 腺体分离走一趟（%d）" % rep)
		var got := _begin(c, rep, J.GLAND)
		var f: GameFlow = got[0]
		var s: RunState = got[1]
		var mod := JointModule.of(s)
		t.eq(mod.why_not(), UiText.t("joint.at_rest"), "不在休息点")
		s.travel.current_id = RESTS[0]
		E1._give(s, &"viper_gland", "warehouse")
		t.eq(mod.why_not(), UiText.t("joint.need_gland"), "带进来的不算")
		var mine := E1._give(s, &"fire_gland", "loot")
		t.eq(mod.why_not(), "", "能用")
		var two := JointTrade.splits(s, mine, mod.tier)
		t.eq(two.size(), 1 if rep == 35 else 2, "一档一种，二档两种")
		t.check(two.all(func(id: StringName) -> bool: return JointTrade.GLANDS.has(id) and id != &"fire_gland" and c.items.get_def(id).rarity == mine.def.rarity and ItemValue.of(c.items.get_def(id)) <= ItemValue.of(mine.def)), "同档的另一种腺体，不比原来贵")
		var back := _again(f, s)
		t.eq(JointTrade.splits(back, back.board.get_item(mine.uid), mod.tier), two, "读档再看还是这几种")
		back.dispose()
		s.travel.current_id = RESTS[1]
		t.eq(JointTrade.splits(s, mine, mod.tier), two, "换个休息点也一样")
		if rep == 35:
			t.eq(mod.split(mine.uid, JointTrade.others(s, mine)[1]), "", "没抽中的不给换")
		if rep < 75:
			t.eq(mod.track(mine.uid, two[0]), "", "三档才能留着")
			var at := mine.origin
			t.check(mod.split(mine.uid, two[-1]) != "", "换")
			var fresh: ItemInstance = JointTrade.glands(s)[0]
			t.eq([fresh.def.id, fresh.origin, s.board.has_item(mine.uid)], [two[-1], at, false], "原位换成那一种，还算本局得来的")
		else:
			t.check(mod.track(mine.uid, &"frost_gland") != "", "留着，标出来")
			t.eq([s.board.has_item(mine.uid), mod.tags()], [true, {7: UiText.t("joint.maybe") % Names.of(c.items.get_def(&"frost_gland"))}], "霜蟾那个点")
			t.eq(_again(f, s).module(JointModule.ID).tags(), mod.tags(), "读档还标着")
		t.check(mod.used and mod.split(mine.uid, two[0]) == "", "一局一次")
		s.dispose()
		Support.cleanup(E1.PREFIX)


static func run_no_lair(t: TestCase) -> void:
	t.begin("JOINT-05 · 腺体分离三档：打过的点不标；没有带着它的野兽就标不了，次数还在")
	var c := TestSupport.load_content("free_mode")
	var s: RunState = _begin(c, 100, J.GLAND)[1]
	s.travel.current_id = RESTS[0]
	var mine := E1._give(s, &"viper_gland", "loot")
	t.eq(JointTrade.lair(s, &"frost_gland"), 7, "霜蟾")
	s.map.get_node(7).state = MapNode.State.VISITED
	t.eq(JointTrade.lair(s, &"frost_gland"), -1, "去过了")
	t.eq(JointModule.of(s).track(mine.uid, &"fire_gland"), "", "没有焰狼")
	t.check(not JointModule.of(s).used, "次数还在")
	s.dispose()
	Support.cleanup(E1.PREFIX)


#region 刻印试样
static func run_want(t: TestCase) -> void:
	t.begin("JOINT-05 · 旧存档带着的缺件：头一回见到提一句，以后不提")
	var c := TestSupport.load_content("free_mode")
	var id := &"flame_fang"
	var f := E1._flow(c)
	var s := f.begin(TestSupport.on_map(c.chapter, MAP), null, 7, [] as Array[int], null, [], null, &"", 0, 1)
	var mod := Old.ride(s, J.IMPRINT, 3, id)
	t.eq([mod.want, mod.rows().size(), mod.alive()], [id, 1, false], "状态里一行，地图上没有键")
	var heard: Array[String] = []
	var back := _again(f, s)
	for run: RunState in [s, back]:
		heard.clear()
		JointModule.of(run).noticed.connect(func(x: String): heard.append(x))
		run.storage.admit(ItemInstance.create(c.items.get_def(&"shortsword")))
		t.eq(heard.size(), 0, "别的不提")
		run.storage.admit(ItemInstance.create(Blessings.variant_of(c.items, id, &"brute") if run == s else c.items.get_def(id)))
		run.storage.admit(ItemInstance.create(c.items.get_def(id)))
		t.eq(heard.size(), 1, "只提一次，赐福过的也算")
		t.eq(JointModule.of(run).rows().size(), 0, "那一行收起")
	back.dispose()
	s.dispose()
	Support.cleanup(E1.PREFIX)
#endregion
