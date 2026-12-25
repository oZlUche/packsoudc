## FACTION-03：后勤部队的拼单、回程车、整车配载；河滩垦户社的留种册、催熟床、轮作
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Note := preload("res://tests/meta/test_notes_note01.gd")
const PREFIX := "faction03"
const D := preload("res://core/meta/logistics_deals.gd")
const P := preload("res://core/meta/nursery_perks.gd")


static func _flow(t: TestCase, notes: Dictionary = {}, legion: int = 100, growers: int = 100) -> GameFlow:
	var c := TestSupport.load_content("free_mode")
	var f := Note._flow_with(t, c, notes)
	f.meta.commissions.grants["canteen"] = true
	f.meta.commissions.rep["legion"] = legion
	f.meta.commissions.rep["growers"] = growers
	f.tech_defs = GameFlow.load_techs()
	f.meta.tech_levels = {"warehouse": 1, "safe_box": 1, "pack": 1, "smithy": 3}
	f.derive_techs()
	f.meta.facility_levels[&"smithy"] = 3
	f.meta.commissions.grants["smithy"] = true
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 5000
	f.meta.nursery.fit(3)
	return f


static func _recipe(f: GameFlow, id: StringName) -> SmithRecipeDef:
	return SmithRecipeDef.find(f.smith_recipes, id)


static func _stock(f: GameFlow, r: SmithRecipeDef, times: int = 1) -> void:
	for _i in times:
		for id in r.inputs:
			for _n in int(r.inputs[id]):
				t_add(f, StringName(String(id)))


static func t_add(f: GameFlow, id: StringName) -> void:
	f.meta.stash_item(_inst(f, id))


static func _inst(f: GameFlow, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id), 0)
	it.uid = f.meta.allocate_uid()
	return it


static func _count(f: GameFlow, id: StringName) -> int:
	var n := 0
	for it in f.meta.warehouse.items() + f.meta.canteen.store.items():
		n += 1 if (it as ItemInstance).def.id == id else 0
	return n


static func run_nodes(t: TestCase) -> void:
	t.begin("FACTION-03 · 节点：两方在 50、75、100 各一项，到线就有，说明有中英文；旧存档够声望直接有")
	for row in [["legion", D.SHARE, 50], ["legion", D.CART, 75], ["legion", D.FULL, 100], ["growers", P.SEED_BOOK, 50], ["growers", P.HASTEN, 75], ["growers", P.ROTATION, 100]]:
		var fac := Commissions.faction(StringName(row[0]))
		var n := Commissions.node_with(fac, row[1])
		t.eq(int(n.get("rep", 0)), row[2], "%s 在 %d" % [row[1], row[2]])
		t.check(not Commissions.node_text(n).begins_with("node."), "%s 有说明" % row[1])
		var book := CommissionBook.from_dict({"rep": {row[0]: int(row[2]) - 1}})
		t.check(not Commissions.has_effect(book, fac, row[1]), "差 1 点没有")
		book = CommissionBook.from_dict({"rep": {row[0]: row[2]}})
		t.check(Commissions.has_effect(book, fac, row[1]), "旧存档 %d 声望：直接有" % row[2])
		t.check(not book.to_dict().has("perks"), "没用过就不写进存档")


static func run_share(t: TestCase) -> void:
	t.begin("FACTION-03 · 拼单、整车配载：开了才用，结算才扣机会，一次回营一次，攒不下来")
	var f := _flow(t, {}, 50)
	var m := f.meta
	var plate := _recipe(f, &"smith_plate_cuirass")
	var short := _recipe(f, &"smith_shortsword")
	t.check(f.items.get_def(plate.output).cell_count() >= 4, "板甲是大件")
	t.check(D.share_ready(m), "到 50 就有一次")
	t.eq(D.cut(m, plate, f.items), 12, "50 声望：120 的一成")
	t.eq(D.fee(m, plate, f.items), 120, "没开：照原价")
	m.commissions.rep["legion"] = 100
	t.eq(D.cut(m, plate, f.items), 24, "100 声望的大件：两成")
	var big := plate.duplicate() as SmithRecipeDef
	big.funds = 1000
	t.eq(D.cut(m, big, f.items), 60, "大件最多 60")
	m.commissions.rep["legion"] = 99
	t.eq(D.cut(m, big, f.items), 30, "没到 100：最多 30")
	m.commissions.rep["legion"] = 100
	t.eq(D.cut(m, _recipe(f, &"smith_mithril_ingot"), f.items), 0, "打材料不能拼单")
	_stock(f, plate, 3)
	D.set_share(m, true)
	t.eq(D.fee(m, plate, f.items), 96, "开了：96")
	t.check(D.share_ready(m), "只看价不扣机会")
	m.funds = 95
	t.check(Smithy.can_forge(m, plate, f.items) != "", "95 不够")
	t.check(D.share_on(m), "没打成：机会还在")
	m.funds = 96
	t.eq(f.forge(plate.id), "", "96 打得成")
	t.eq(m.funds, 0, "扣 96")
	t.check(not D.share_ready(m) and not D.share_on(m), "用掉了")
	D.set_share(m, true)
	m.funds = 500
	t.eq(D.fee(m, plate, f.items), 120, "同一次回营不能再开")
	f.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), f.items, f.meta_rules, f.tech_defs)
	m = f.meta
	t.check(not D.share_ready(m), "读档不刷新")
	D.on_return(m, "a")
	D.on_return(m, "a")
	t.eq(int(m.commissions.perks[D.RETURNS]), 1, "同一局只算一次")
	D.on_return(m, "b")
	D.set_share(m, true)
	t.eq(f.forge(plate.id), "", "再回营又能用")
	t.eq(m.funds, 404, "扣 96")
	t.check(not D.share_ready(m), "回营两次也只有一次")
	# 标准制作走同一份报价
	D.on_return(m, "c")
	t.eq(int(StandardCraft.plan(m, short, StandardCraft.MODE_DUST, f.items)["funds"]), short.funds, "标准制作：没开原价")
	var before := StandardCraft.quote_key(StandardCraft.plan(m, short, StandardCraft.MODE_DUST, f.items))
	D.set_share(m, true)
	var plan := StandardCraft.plan(m, short, StandardCraft.MODE_DUST, f.items)
	t.eq(int(plan["funds"]), short.funds - D.cut(m, short, f.items), "开了：报价跟着少")
	t.check(D.cut(m, short, f.items) == 0 or StandardCraft.quote_key(plan) != before, "报价变了，旧确认不作数")
	Support.cleanup(PREFIX)


static func run_cart(t: TestCase) -> void:
	t.begin("FACTION-03 · 回程车：原地改成带出 2 件，不上交，声望和期限照原条，每轮一次")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(t, {"note_1": Note._note("legion", "hand_in", {"material": "metal", "min": 2}, 6, 200), "note_2": Note._note("legion", "defeat_enemies", {"kind": "normal"}, 3, 30),
		"note_3": Note._note("society", "hand_in", {"material": "gem"}, 1, 10)}, 74)
	var m := f.meta
	var book := m.commissions
	t.check(not f.cart_commission(&"note_1"), "74 声望没有")
	book.rep["legion"] = 75
	t.check(not D.can_cart(m, &"note_3"), "别家的不能改")
	book.entries["note_1"]["progress"] = 1
	t.check(not D.can_cart(m, &"note_1"), "交过货的不能改")
	book.entries["note_1"]["progress"] = 0
	var left := int(book.notes["note_1"]["left"])
	t.check(f.cart_commission(&"note_1"), "改了")
	var d := Commissions.def(&"note_1")
	t.eq([d.stages[0].goal, d.stages[0].count, d.funds, int(book.notes["note_1"]["left"])], [&"carry_kinds", 2, LogisticsDeals.CART_COUNT * LogisticsDeals.CART_UNIT, left], "带出 2 件、酬金按 2 件、期限不变")
	t.eq(Commissions.reputation_of(d), 3, "声望照原条")
	t.check(d.stages[0].text.contains("2") and d.stages[0].text.contains("金属"), "写明带什么")
	t.check(not f.cart_commission(&"note_2") and not f.cart_commission(&"note_1"), "这一轮用过了")
	var iron := c.items.get_def(&"iron_ore")
	var p: Dictionary = d.stages[0].params
	t.check(CommissionModule.carry_match(p, iron) and not CommissionModule.carry_match(p, c.items.get_def(&"hardwood_plank")), "只认金属材料")
	var s := Note._begin(f, c, 41)
	Note._give(s, c, &"iron_ore", 2)
	s.fail(&"time_out")
	f._settle_run()
	t.eq(int(book.entry(&"note_1").get("progress", 0)), 0, "战败不算")
	s = Note._begin(f, c, 42)
	Note._give(s, c, &"iron_ore", 2)
	s.force_extract()
	f._settle_run()
	t.eq(book.state_of(&"note_1"), CommissionBook.READY, "带出 2 件：办成")
	var rep0 := book.rep_of(&"legion")
	f.claim_commission(&"note_1")
	t.eq(book.rep_of(&"legion") - rep0, 3, "声望 3，只一次")
	t.check(D.can_cart(m, &"note_2"), "下一轮又能改")
	t.eq(int(book.perks[D.RETURNS]), 2, "两次有效回营")
	Support.cleanup(PREFIX)


static func run_keep(t: TestCase) -> void:
	t.begin("FACTION-03 · 留种册：要种子的作物从实收里扣 1 件，单独放着；先用它播种、不扣种子；放回仓库；读档还在；不要种子的不留")
	var f := _flow(t, {}, 0, 50)
	var m := f.meta
	var n := m.nursery
	t_add(f, &"datura_seed")
	t.eq(f.sow_crop(0, &"datura_flower"), "", "种曼陀罗花")
	t.check(f.nursery_perk(&"keep", 1) and f.nursery_perk(&"keep", 0), "记号能挪")
	t.eq(P.keep_plot(n), 0, "只有一块地有记号")
	for i in 4:
		Nursery.advance(m, "k%d" % i)
	var got := f.harvest_crop(0)
	t.eq([got.get("kept", ""), _count(f, &"datura_flower"), P.seed_id(n)], ["datura_flower", 1, &"datura_flower"], "收 2 件：1 件进仓库、1 件作种")
	t.check(not f.nursery_perk(&"keep", 0), "留着种时不能再做记号")
	var back := Nursery.from_dict(JSON.parse_string(JSON.stringify(n.to_dict())), f.items)
	t.eq(P.seed_id(back), &"datura_flower", "读档还在")
	for it in m.canteen.store.items() + m.warehouse.items():
		Nursery._take(m, (it as ItemInstance).uid)
	t.eq(f.sow_crop(1, &"datura_flower"), "", "一颗种子没有，用留着的种")
	t.eq(P.seed_id(n), &"", "用掉了")
	n.perks[P.SEED] = "datura_flower"
	t.check(f.nursery_perk(&"release"), "放回仓库")
	t.eq([_count(f, &"datura_flower"), P.seed_id(n)], [1, &""], "原件回来")
	t.check(not f.nursery_perk(&"release"), "不能再放一次")
	n.perks.erase(P.SEED)
	f.sow_crop(0, &"wild_scallion")
	f.nursery_perk(&"keep", 0)
	for i in 2:
		Nursery.advance(m, "w%d" % i)
	t.eq([f.harvest_crop(0).has("kept"), P.keep_plot(n)], [false, 0], "野葱不要种子：不留，记号还在")
	Support.cleanup(PREFIX)


static func run_hasten(t: TestCase) -> void:
	t.begin("FACTION-03 · 催熟床：只管一块地，少等 1 局、至少 1 局，同一批只一次，收完再指定；进出营地刷不出成熟")
	var f := _flow(t, {}, 0, 75)
	var m := f.meta
	var n := m.nursery
	for id in [&"turnip", &"honeydew"]:
		t_add(f, id)
	f.sow_crop(0, &"turnip")     # 4 局
	f.sow_crop(0, &"wild_scallion")     # 1 局
	f.sow_crop(1, &"honeydew")
	t.check(f.nursery_perk(&"hasten", 0), "催熟第 1 块")
	var lefts := n.plants(0).map(func(it: ItemInstance) -> int: return n.left_of(it.uid))
	lefts.sort()
	t.eq(lefts, [1, 3], "4 变 3，1 还是 1")
	t.check(not f.nursery_perk(&"hasten", 0) and not f.nursery_perk(&"hasten", 1), "同一批只一次，别的地也不行")
	m.nursery = Nursery.from_dict(JSON.parse_string(JSON.stringify(n.to_dict())), f.items)
	n = m.nursery
	t.eq(P.hasten_plot(n), 0, "读档还记得")
	Nursery.advance(m, "h1")
	t.eq(String(f.harvest_crop(0)["why"]), "", "先收野葱")
	t.check(not f.nursery_perk(&"hasten", 1), "催熟过的还没收，不能换地")
	Nursery.advance(m, "h2")
	Nursery.advance(m, "h3")
	t.eq(String(f.harvest_crop(0)["why"]), "", "第 3 局就收大头菜")
	t.check(f.nursery_perk(&"hasten", 1), "收完才能指定别的地")
	Support.cleanup(PREFIX)


static func run_rotation(t: TestCase) -> void:
	t.begin("FACTION-03 · 轮作：空地上选；换种同档作物，收获换回 1 件；不同档、同种不换；和催熟只能选一样")
	var f := _flow(t)
	var m := f.meta
	var n := m.nursery
	t.check(not f.nursery_perk(&"rotate", 0), "没有上一批：不能选")
	n.perks[P.LAST] = {"0": "turnip", "1": "honeydew"}
	t.check(f.nursery_perk(&"rotate", 0), "空地上选轮作")
	t_add(f, &"mint_bundle")
	t_add(f, &"mint_bundle")
	f.sow_crop(1, &"mint_bundle")
	t.check(not f.nursery_perk(&"hasten", 1), "床已经用在轮作上")
	f.sow_crop(0, &"mint_bundle")
	t.check(not f.nursery_perk(&"rotate", 0), "播种以后不能改")
	t.eq(P.swap_preview(m, 0, f.items), &"turnip", "写明换回大头菜")
	for i in 3:
		Nursery.advance(m, "r%d" % i)
	var got := f.harvest_crop(0)
	t.eq([got.get("swapped", ""), _count(f, &"turnip"), _count(f, &"mint_bundle"), int(got["items"])], ["turnip", 1, 3, 2], "2 束薄荷里 1 束换成大头菜，总数不变")
	t.eq([P.rotate_plot(n), P.last_crop(n, 0)], [-1, &"mint_bundle"], "收完：床空出来，记下这一批")
	t.check(not P.swappable(&"mint_bundle", &"honeydew", f.items), "不同档不换")
	t.check(not P.swappable(&"turnip", &"turnip", f.items), "同种不换")
	# 不想换
	t.check(f.nursery_perk(&"rotate", 0), "再选轮作")
	n.perks[P.LAST]["0"] = "turnip"
	f.sow_crop(0, &"mint_bundle")
	t.check(f.nursery_perk(&"swap", 0), "点掉换回")
	for i in 3:
		Nursery.advance(m, "q%d" % i)
	got = f.harvest_crop(0)
	t.check(not got.has("swapped") and P.rotate_plot(n) == -1, "不换")
	Support.cleanup(PREFIX)


static func run_replant(t: TestCase) -> void:
	t.begin("FACTION-03 · 收获并复种：净数和报价一样，记号留着，记下这一批；没用过福利的存档一个字不多")
	var f := _flow(t)
	var m := f.meta
	t.check(not m.nursery.to_dict().has("perks"), "没用过：不写进存档")
	t_add(f, &"turnip")
	f.sow_crop(0, &"turnip")
	f.nursery_perk(&"keep", 0)
	for i in 4:
		Nursery.advance(m, "p%d" % i)
	var quote := Nursery.replant_quote(m, 0, f.items)
	var got := f.harvest_replant(0, quote)
	t.eq([String(got["why"]), int(got["items"]), _count(f, &"turnip")], ["", int(quote["net"]), 3], "入库和报价一样，手上那件没动")
	t.eq([P.keep_plot(m.nursery), P.seed_id(m.nursery), P.last_crop(m.nursery, 0)], [0, &"", &"turnip"], "记号留到下次单独收获")
	Support.cleanup(PREFIX)


static func run_economy(t: TestCase) -> void:
	t.begin("FACTION-03 · 经济：哪怕每一笔打造都按拼单的最低价算，买料、打造、转卖也赚不回来")
	var f := _flow(t)
	var inp := EconomyCheck.from_disk(f.items)
	inp.loose = false
	var normal := EconomyCheck.run(inp)
	var cheap: Array[SmithRecipeDef] = []
	for r in inp.recipes:
		var c := (r as SmithRecipeDef).duplicate() as SmithRecipeDef
		c.funds -= D.cut(f.meta, r, f.items)
		cheap.append(c)
	inp.recipes = cheap
	var got := EconomyCheck.run(inp)
	print("FACTION-03 回收率 %.4f → %.4f %s" % [normal["max"], got["max"], got["path"]])
	t.check(bool(got["ok"]), "最高回收率 %.3f（原价 %.3f）" % [got["max"], normal["max"]])
	Support.cleanup(PREFIX)
