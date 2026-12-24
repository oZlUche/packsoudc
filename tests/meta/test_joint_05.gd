## JOINT-05（docs/plans/2026-12-15-joint-rewards.md 第一节）的规则：晶货鉴样、腺体分离、刻印试样各三档。
## 都在固定地图「两家店、两处休息点、两种野兽」上直接站到那个点，不走整局
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const E1 := preload("res://tests/meta/test_envoy_01.gd")
const Bench := preload("res://core/run/array_bench.gd")
const J := preload("res://core/meta/joint_services.gd")
const MAP := "two_shops_two_beasts"
const SHOPS := [2, 3]
const RESTS := [4, 5]
const REPS := [50, 75, 100]


static func _begin(c: TestSupport.Content, rep: int, service: StringName) -> Array:
	var f := E1._flow(c)
	for id: StringName in J.PAIRS.get(service, []):
		f.meta.commissions.rep[String(id)] = rep
	f.joint = service
	var s := f.begin(TestSupport.on_map(c.chapter, MAP), null, 7, [] as Array[int], null, [], null, &"", 0, 1)
	if s != null:
		s.board.requires_bag = false
		s.wallet.earn(2000, &"test")
	return [f, s]


static func _again(f: GameFlow, s: RunState) -> RunState:
	return RunSave.from_text(RunSave.to_text(s), f.items, f.enemies, f.sets)


static func run_open(t: TestCase) -> void:
	t.begin("JOINT-05 · 三种都看两方：猎盟或使团没登场就不出现；没有店的图不列晶货鉴样")
	var book := CommissionBook.new()
	for id in ["society", "envoy", "hunters", "legion", "pantheon"]:
		book.rep[id] = 100
	for s: StringName in [J.ASSAY, J.GLAND, J.IMPRINT]:
		t.eq(J.tier(book, s), 3, "%s 三档" % s)
	for row in [[&"envoy", J.ASSAY], [&"hunters", J.GLAND]]:
		var f := Commissions.faction(row[0])
		var was := f.listed
		f.listed = false
		t.eq(J.tier(book, row[1]), 0, "%s 没登场" % row[0])
		f.listed = was
	var g := MapGraph.new()
	for row in [[0, &"spawn"], [1, &"rest"], [2, &"extract"]]:
		var n := MapNode.new()
		n.id = row[0]
		n.type = row[1]
		g.add_node(n)
	t.check(J.hidden(J.ASSAY, g) and not J.hidden(J.GLAND, g) and not J.hidden(J.IMPRINT, g), "没有店：只收起晶货鉴样")
	t.eq(J.why(J.ASSAY, g), "", "图全看得见也能选")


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
		t.eq(rows.map(func(r: Dictionary) -> StringName: return r["id"]), [&"ice_crystal_low"] if rep < 100 else [&"ice_crystal_low", &"lightning_crystal_low"], "货架上有的；三档还能订没有的")
		if rep == 100:
			var full := ShopSession.price_for(c.items.get_def(&"lightning_crystal_low"), shop.rules)
			t.eq([rows[1]["uid"], rows[1]["extra"], rows[1]["pay"] >= rows[1]["extra"]], [0, ceili(full * 0.2), true], "加价两成，向上取整，写在总价里")
		t.eq(mod.other_shop().get("node", -1), -1 if rep == 50 else SHOPS[1], "二档起能对照另一家")
		if rep >= 75:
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
		t.eq(two.size(), 1 if rep == 50 else 2, "一档一种，二档两种")
		t.check(two.all(func(id: StringName) -> bool: return JointTrade.GLANDS.has(id) and id != &"fire_gland" and c.items.get_def(id).rarity == mine.def.rarity and ItemValue.of(c.items.get_def(id)) <= ItemValue.of(mine.def)), "同档的另一种腺体，不比原来贵")
		var back := _again(f, s)
		t.eq(JointTrade.splits(back, back.board.get_item(mine.uid), mod.tier), two, "读档再看还是这几种")
		back.dispose()
		s.travel.current_id = RESTS[1]
		t.eq(JointTrade.splits(s, mine, mod.tier), two, "换个休息点也一样")
		if rep == 50:
			t.eq(mod.split(mine.uid, JointTrade.others(s, mine)[1]), "", "没抽中的不给换")
		if rep < 100:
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


static func run_none(t: TestCase) -> void:
	t.begin("JOINT-05 · 没选：局的存档逐字一样，没有这个模块")
	var c := TestSupport.load_content("free_mode")
	var texts: Array[String] = []
	for rep: int in [0, 100]:
		var f := E1._flow(c)
		var s := f.begin(TestSupport.on_map(c.chapter, MAP), null, 7, [] as Array[int], null, [], null, &"", 0, 1)
		if rep > 0:
			f.meta.commissions.rep.merge({"society": rep, "hunters": rep}, true)
		t.check(JointModule.of(s) == null, "没有模块")
		var d: Dictionary = JSON.parse_string(RunSave.to_text(s))
		d.erase("run_id")     # 每局现编的编号
		(d["battle_receipt"] as Dictionary).erase("run_key")     # 每局现编的编号
		texts.append(JSON.stringify(d))
		s.dispose()
		Support.cleanup(E1.PREFIX)
	t.eq(texts[0] == texts[1], true, "一样")


#region 刻印试样
static func _bench(c: TestSupport.Content, rep: int) -> Bench:
	var f := E1._flow(c)
	for id in ["legion", "pantheon", "society"]:
		f.meta.commissions.rep[id] = rep
	f.meta.commissions.arrived["pantheon"] = 1
	f.meta.gods_worshipped.append_array([&"brute", &"sun"])
	var b := Bench.open(f, f.character_of(&"brutus"))
	b.foe = &"butcher"
	return b


## 两位见过的神都能赐福的一件
static func _both(b: Bench) -> StringName:
	for id in ImprintSample.pool(b.flow.meta, b.flow.items, b.flow.faith_defs):
		if GridTidy.kind_of(b.flow.items.get_def(id)) == 0 and Blessings.faiths_with_variant(b.flow.items, id, [&"brute", &"sun"]).size() == 2:
			return id
	return &""


static func _lay(b: Bench, side: int) -> bool:
	return b.boards[side].try_add(b.stocks[side].remove(Bench.SAMPLE_UID), true)


static func run_imprint(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode", ["buffs", "events", "faiths", "recipes", "loadouts", "characters", "hunter_defs", "difficulties"])
	for rep: int in REPS:
		t.begin("JOINT-05 · 刻印试样走一趟（%d）" % rep)
		var b := _bench(c, rep)
		var meta := b.flow.meta
		var id := _both(b)
		t.check(id != &"" and b.flow.items.get_def(id).rarity == ImprintSample.RARE, "有一件两位神都能赐福的蓝装：%s" % id)
		t.eq(ImprintSample.gods(meta, b.flow.faith_defs), [&"brute", &"sun"] as Array[StringName], "只列见过的神")
		t.check(not b.lend(0, id, &"nature") and not b.lend(0, &"shortsword", &"brute"), "没见过的神、不在单子上的借不了")
		var before := JSON.stringify(meta.to_dict())
		t.check(b.lend(0, id, &"brute") and b.lend(1, id, &"sun"), "两套各带一位")
		t.eq(b.gods, [&"", &"sun"] if rep == 50 else [&"brute", &"sun"], "一档只留一位，二档并排")
		if rep == 50:
			t.check(b.lend(0, id, &"sun"), "同一位两套都能带")
		t.check(_lay(b, 0) and _lay(b, 1), "摆上")
		t.eq(JSON.stringify(meta.to_dict()), before, "借和摆：局外存档一个字没动")
		t.check(not b.fight(0).is_empty() and not b.fight(1).is_empty(), "打成了")
		t.check(ImprintSample.used(meta), "这一趟用掉了")
		var after: Dictionary = meta.to_dict()
		(after["commissions"]["perks"] as Dictionary).erase(ImprintSample.KEY)
		if (after["commissions"]["perks"] as Dictionary).is_empty():
			(after["commissions"] as Dictionary).erase("perks")
		t.eq(JSON.stringify(after), before, "别的一个字没动：不进仓库、图鉴、委托")
		t.check(b.save_preset(0) and (meta.bench_carry["rows"] as Array).all(func(r: Dictionary) -> bool: return r["id"] != String(Blessings.variant_id(id, b.gods[0]))), "存成预设不带它")
		t.eq(ImprintSample.set_want(meta, id), rep == 100, "三档才能记缺件")
		b.take_back()
		t.check(b.boards.all(func(g: GridInventory) -> bool: return not g.has_item(Bench.SAMPLE_UID)) and b.stocks.all(func(w: Warehouse) -> bool: return not w.has_item(Bench.SAMPLE_UID)), "还回去就没了")
		b.resync()
		t.check(not b.boards[0].has_item(Bench.SAMPLE_UID), "再翻开也没有")
		Support.cleanup(E1.PREFIX)


static func run_imprint_faith(t: TestCase) -> void:
	t.begin("JOINT-05 · 刻印试样：奉着那位神打；试样没摆上就不算；照抄、换神时留在原位")
	var c := TestSupport.load_content("free_mode", ["buffs", "events", "faiths", "recipes", "loadouts", "characters", "hunter_defs", "difficulties"])
	var b := _bench(c, 100)
	var id := _both(b)
	b.lend(0, id, &"brute")
	t.eq(b.god_of(0), &"", "还在旁边")
	_lay(b, 0)
	t.eq(b.god_of(0), &"brute", "摆上了")
	var at: Vector2i = b.boards[0].get_item(Bench.SAMPLE_UID).origin
	b.lend(0, id, &"sun")
	t.eq([b.boards[0].get_item(Bench.SAMPLE_UID).def.id, b.boards[0].get_item(Bench.SAMPLE_UID).origin], [Blessings.variant_id(id, &"sun"), at], "换神：原位")
	b.copy_from(0)
	t.eq([b.gods[1], b.boards[1].get_item(Bench.SAMPLE_UID).origin], [&"sun", at], "照抄")
	b.lend(1, id, &"brute")
	var one := b.fight(0)
	var two := b.fight(1)
	t.eq([(one["player"] as CombatantSpec).faith, (two["player"] as CombatantSpec).faith], [FaithTags.tag_of(&"sun"), FaithTags.tag_of(&"brute")], "各奉各的")
	t.check(JSON.stringify(one["result"].to_dict()) != JSON.stringify(two["result"].to_dict()), "两位神打出来不一样")
	t.eq(Pantheon.choice(b.flow.meta), &"", "真的那份没有改信")
	Support.cleanup(E1.PREFIX)


static func run_want(t: TestCase) -> void:
	t.begin("JOINT-05 · 缺件：出发时带进局、局外清掉；头一回见到提一句，以后不提；用过试样就不能再带别的联合服务")
	var c := TestSupport.load_content("free_mode")
	var id := &"flame_fang"
	for service: StringName in [J.IMPRINT, J.ASSAY]:
		var f := E1._flow(c)
		for who in ["legion", "pantheon", "society", "envoy"]:
			f.meta.commissions.rep[who] = 100
		ImprintSample.spend(f.meta)
		t.check(ImprintSample.set_want(f.meta, id), "记下")
		f.joint = service
		var s := f.begin(TestSupport.on_map(c.chapter, MAP), null, 7, [] as Array[int], null, [], null, &"", 0, 1)
		t.check(not ImprintSample.used(f.meta), "出发就清掉")
		var mod := JointModule.of(s)
		if service == J.ASSAY:
			t.check(mod == null, "带不了别的")
			s.dispose()
			Support.cleanup(E1.PREFIX)
			continue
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
