## GATE-01 营地门口有人（docs/plans/2026-12-24-camp-callers.md）：九位的每个选项各走一遍；三成机会、隔 8 趟、再出征就走；
## 读档不换人、不重抽；写给下一趟的只生效一次；一辈子一次的不再来；平均每趟多得不超过 20 金；没理他们逐点不变
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const N2 := preload("res://tests/run/test_note_02.gd")
const Comm := preload("res://tests/run/test_comm_01.gd")
const G := preload("res://core/meta/gate_callers.gd")
const RUINS := &"free_mode"


static func _camp(id: StringName = &"", p_seed: int = 5) -> GameFlow:
	var f := N2._camp("legion")
	f.meta.funds = 5000
	f.meta.callers["n"] = 1
	f.meta.grant_unlock(&"main:sunken_mine")
	if id != &"":
		G.come(f.meta, id, p_seed, [RUINS] as Array[StringName], f.items)
	return f


static func _reload(f: GameFlow) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules)


static func _count(m: MetaState, id: StringName) -> int:
	return m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()


static func _hold(f: GameFlow, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id), 0)
	it.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(it, true)
	return it


static func run_come(t: TestCase) -> void:
	t.begin("来：三成机会；同一位隔 8 趟；长得像你的人一辈子一次；图没开、那一方没来就不来；再出征一趟就换；读档不换")
	var f := _camp()
	var m := f.meta
	m.callers.clear()
	t.check(not m.to_dict().has("callers"), "没出征过：没有存档键")
	var maps: Array[StringName] = [RUINS]
	t.check(not G.able(m, maps).has(G.WIDOW), "矿井没开：找东西的人不来")
	t.check(G.able(m, [RUINS, G.MINE] as Array[StringName]).has(G.WIDOW), "开了就来")
	t.check(not G.able(m, [] as Array[StringName]).has(G.HUNTER), "没有图：老猎人不来")
	var here: Variant = m.commissions.arrived.get("legion")
	var corps := Commissions.here(m.commissions).has(G.CORPS)
	t.eq(G.able(m, maps).has(G.CLERK), corps, "抄账的跟着后勤部队：%s" % here)
	maps = [RUINS, G.MINE]
	var came := 0
	var last := {}
	var selves := 0
	for i in 600:
		G.after_run(m, "run%d" % i, maps, f.items)
		var id := G.who(m)
		if id == &"":
			continue
		came += 1
		t.check(not last.has(id) or i - int(last[id]) >= G.REST, "%s 隔够了 8 趟" % id)
		last[id] = i
		selves += int(id == G.SELF)
		if i % 40 == 0:
			t.eq(G.now(_reload(f)), G.now(m), "读档还是这位、同一批")
	t.check(came > 145 and came < 215, "600 趟来了 %d 次" % came)
	t.eq(selves, 1, "长得像你的人只来一次")
	t.check(last.size() >= 8, "别的都轮得到：%d" % last.size())
	S.cleanup(N2.SLOT)


static func _pick(f: GameFlow, key: String, uid: int = ItemInstance.NONE) -> Dictionary:
	return G.answer(f.meta, f.items, key, uid)


static func run_plain(t: TestCase) -> void:
	t.begin("当场结清的：行商、学徒、抄账的、唱曲的、长得像你的人；钱不够点不了；同一个种子结果一样")
	var f := _camp(G.LOST)
	var lot: Array = G.now(f.meta)["lot"]
	var price := G.lot_price(f.meta, f.items)
	var value := 0
	for id: String in lot:
		var d := f.items.get_def(StringName(id))
		t.eq(d.rarity, 2, "%s 稀有" % id)
		value += ItemValue.of(d)
	t.eq([lot.size(), price], [4, ceili(value * 0.8)], "4 件，八折")
	f.meta.funds = price - 1
	t.check(not _pick(f, "lot")["ok"] and G.who(f.meta) == G.LOST, "差一金：买不了，人还在")
	f.meta.funds = price
	var got := _pick(f, "lot")
	t.eq([(got["got"] as Array).size(), f.meta.funds, G.who(f.meta)], [4, 0, &""], "买下：四件入库、付钱、走了")
	t.check(lot.all(func(id: String) -> bool: return _count(f.meta, StringName(id)) >= 1), "都在仓库")

	f = _camp(G.CLERK)
	t.eq([_pick(f, "keep")["funds"], f.meta.funds], [40, 5040], "收下 40 金")
	f = _camp(G.CLERK)
	var rep := f.meta.commissions.rep_of(G.CORPS)
	t.check(_pick(f, "redo")["ok"], "重算")
	t.eq([f.meta.commissions.rep_of(G.CORPS) - rep, f.meta.funds], [3, 5000], "声望 +3")

	f = _camp(G.SINGER)
	for i in 4:
		G.come(f.meta, G.SINGER, i, [] as Array[StringName], f.items)
		t.eq(_pick(f, "hear")["say"], UiText.pick(G.SONGS[i]), "第 %d 段" % (i + 1))
	t.eq([G.songs(_reload(f)), f.meta.funds], [4, 4960], "四段都记着，付了 40 金")
	G.come(f.meta, G.SINGER, 9, [] as Array[StringName], f.items)
	t.eq(G.choices(f.meta, f.items).map(func(c: Dictionary) -> String: return c["key"]), ["stay"], "唱完了只剩请他住")

	for key in ["sit", "ask"]:
		f = _camp(G.SELF)
		var before := f.meta.to_dict()
		t.check(_pick(f, key)["ok"] and G.who(f.meta) == &"", key)
		(before["callers"] as Dictionary).erase("now")
		t.eq(JSON.stringify(f.meta.to_dict()), JSON.stringify(before), "什么都没变")
	for row in [[G.WIDOW, "no"], [G.SMITH, "no"], [G.HUNTER, "no"], [G.CAT, "pet"]]:
		f = _camp(row[0])
		t.check(_pick(f, row[1])["ok"] and G.who(f.meta) == &"" and not f.meta.callers.has("next") and not f.meta.callers.has("cat"), "%s：不要就走了" % row[0])
	S.cleanup(N2.SLOT)


static func run_smith(t: TestCase) -> void:
	t.begin("学徒：优良以下、还能加词条的才收；八成多一条，两成原样；读档再选结果一样")
	var f := _camp(G.SMITH)
	t.check(not _pick(f, "give")["ok"], "没说给哪件：不成")
	var gear: ItemInstance = null
	for id: StringName in f.items.ids():
		var it := ItemInstance.create(f.items.get_def(id), 0)
		if it.def.rarity <= 1 and AffixFill.can_gift(it, f.items):
			gear = _hold(f, id)
			break
	t.not_null(gear, "有能加的")
	if gear == null:
		return
	t.check(G.givable(f.meta, G.GEAR, f.items).all(func(i: ItemInstance) -> bool: return i.def.rarity <= 1), "只列优良以下")
	var base := f.meta.to_dict()
	var lucky := 0
	for s in 200:
		var m := MetaState.from_dict(JSON.parse_string(JSON.stringify(base)), f.items, f.meta_rules)
		G.come(m, G.SMITH, s * 977 + 3, [] as Array[StringName], f.items)
		var twin := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), f.items, f.meta_rules)
		t.check(G.answer(m, f.items, "give", gear.uid)["ok"], "收下")
		var rolls: Array = ItemAffixes.of(m.warehouse.get_item(gear.uid)).get("rolls", [])
		lucky += rolls.size()
		if s < 20:
			G.answer(twin, f.items, "give", gear.uid)
			t.eq(ItemAffixes.of(twin.warehouse.get_item(gear.uid)).get("rolls", []), rolls, "读档再选一样")
		if not rolls.is_empty():
			t.eq(ItemAffixes.sanitize(m.warehouse.get_item(gear.uid)), "", "词条合规")
			t.eq([m.process_ops, m.fill_ops, m.funds], [f.meta.process_ops, f.meta.fill_ops, f.meta.funds], "不收钱、不走计数")
	t.check(lucky > 140 and lucky < 180, "200 次成了 %d 次" % lucky)
	S.cleanup(N2.SLOT)


static func run_twins(t: TestCase) -> void:
	t.begin("两个孩子：付 20，三次里对两次拿 40，读档接着猜、结果不变；给食物换种子")
	var won := 0
	var f := _camp()
	for s in 200:
		G.come(f.meta, G.TWINS, s * 31 + 7, [] as Array[StringName], f.items)
		var funds := f.meta.funds
		t.check(_pick(f, "bet")["bet"], "开赌")
		t.eq(f.meta.funds, funds - 20, "先付")
		t.eq(G.choices(f.meta, f.items).size(), 0, "赌上了就没有别的选项")
		var out := {}
		var n := 0
		while G.who(f.meta) == G.TWINS and n < 5:
			if s < 10:
				t.eq(G.guess(_reload(f), 0), G.guess(_reload(f), 0), "读档不变")
			out = G.guess(f.meta, 0)
			n += 1
		t.check(n >= 2 and n <= 3 and out["over"], "两三次就完")
		t.eq(f.meta.funds - funds, 20 if out["won"] else -20, "输赢")
		won += int(out["won"])
	t.check(won > 75 and won < 125, "200 次赢 %d 次" % won)
	f = _camp(G.TWINS)
	var had := G.givable(f.meta, G.FOOD, f.items).size()
	var food := _hold(f, &"ration")
	t.eq(G.givable(f.meta, G.FOOD, f.items).size(), had + 1, "干粮算食物")
	var got := _pick(f, "feed", food.uid)
	t.eq([(got["got"] as Array).size(), f.meta.warehouse.get_item(food.uid)], [1, null], "换一颗")
	t.check(Nursery.crop_for_seed(got["got"][0]) != &"", "能种")
	S.cleanup(N2.SLOT)


static func run_cat(t: TestCase) -> void:
	t.begin("猫：收一件肉，下次回来放下一件优良饰物，只一次")
	var f := _camp(G.CAT)
	var meat := _hold(f, &"meat_scrap")
	t.check(_pick(f, "meat", meat.uid)["ok"], "给了")
	t.check(f.meta.warehouse.get_item(meat.uid) == null, "肉没了")
	f.meta = _reload(f)
	var left := G.after_run(f.meta, "a", [RUINS] as Array[StringName], f.items)
	t.check(left != null and left.rarity == 1 and left.has_tag(&"trinket") and _count(f.meta, left.id) == 1, "放下一件")
	t.check(G.after_run(f.meta, "b", [RUINS] as Array[StringName], f.items) == null, "只一次")
	S.cleanup(N2.SLOT)


static func _next_run(f: GameFlow, chapter: StringName = RUINS) -> RunState:
	return Comm._run(f, chapter, 3)


static func run_next(t: TestCase) -> void:
	t.begin("写给下一趟的：商店多一件、第一场耐力 +20、工具包、精英，都只生效一次；去错了图留着")
	var plain := _next_run(_camp())
	var stock := plain.buff_context().fair_stock
	var stamina := plain.battle_board() != null
	t.check(stamina, "有棋盘")
	var base := _stamina(plain)

	var f := _camp(G.LOST)
	_pick(f, "way")
	f.meta = _reload(f)
	var r := _next_run(f)
	t.eq([r.buff_context().fair_stock, f.meta.callers.has("next")], [stock + 1, false], "店里多一件")
	t.eq(_next_run(f).buff_context().fair_stock, stock, "再下一趟没有了")

	f = _camp(G.SINGER)
	_pick(f, "stay")
	r = _next_run(f)
	t.eq(_stamina(r) - base, 20.0, "耐力上限 +20")
	r.tally["battles_won"] = 1
	t.eq(_stamina(r), base, "打过一场就没了")

	f = _camp(G.HUNTER)
	t.eq(G.now(f.meta)["map"], String(RUINS), "说的是这张图")
	_pick(f, "tip")
	t.eq(f.meta.funds, 4970, "30 金")
	r = _big_run(f)
	var more := r.map.node_ids().filter(func(id: int) -> bool: return r.map.get_node(id).content.has(G.MORE_KEY))
	t.eq(more.size(), 1, "一处")
	t.check(not f.meta.callers.has("next"), "划掉了")
	if more.size() == 1:
		var n := r.map.get_node(more[0])
		t.eq(n.type, &"elite", "是精英")
		t.check(EnemyKit.has_enemy(n.content), "有人")
		t.eq(G.labels(r)[more[0]], UiText.t("gate.big"), "图上写着")
		var with_it: Dictionary = r.events.won_rolled(n, &"elite", n.content)
		n.content.erase(G.MORE_KEY)
		var without: Dictionary = r.events.won_rolled(n, &"elite", n.content)
		t.eq((with_it["treasure"] as Array).size() - (without["treasure"] as Array).size(), 1, "多掉一件")
	t.eq(_big_run(f).map.node_ids().filter(func(id: int) -> bool: return f.run.map.get_node(id).content.has(G.MORE_KEY)).size(), 0, "只一次")

	f = _camp(G.WIDOW)
	_pick(f, "yes")
	r = _big_run(f)
	t.eq([_kits(r).size(), f.meta.callers["next"]], [0, {"kit": 1}], "去别的图：留着")
	r = _big_run(f, G.MINE)
	t.eq([_kits(r).size(), f.meta.callers.has("next")], [1, false], "矿井：一处")
	if _kits(r).size() == 1:
		var n := r.map.get_node(_kits(r)[0])
		t.eq(n.type, &"search", "搜索点")
		t.eq(G.labels(r)[n.id], UiText.t("gate.glow"), "发着光")
		n.content["search_curve"] = [0.0]
		var ses := r.events._search_session(n)
		ses.search()
		t.check(G.KIT.all(func(id: StringName) -> bool: return ses.found.has(id)), "工具包：%s" % [ses.found])
		t.check(not n.content.has(G.KIT_KEY), "拿走就没了")
	S.cleanup(N2.SLOT)


static func _kits(r: RunState) -> Array:
	return r.map.node_ids().filter(func(id: int) -> bool: return r.map.get_node(id).content.has(G.KIT_KEY))


static func _stamina(r: RunState) -> float:
	return StatMath.to_float(r._compile_player(true, false).baseline.total_of(BattleStats.MAX_STAMINA))


## 正常的图（不是固定小图）
static func _big_run(f: GameFlow, chapter: StringName = RUINS) -> RunState:
	var all := GameFlow.load_chapters()
	for c in all:
		if c.id == chapter:
			return f.begin(c, null, 3)
	return null


static func run_same(t: TestCase) -> void:
	t.begin("没理他们：图逐点不变；一趟结算才换人；平均每趟多得不超过 20 金")
	var f := _camp()
	var a := JSON.stringify(_big_run(f).to_dict()["map"])
	G.come(f.meta, G.TWINS, 3, [] as Array[StringName], f.items)
	t.eq(JSON.stringify(_big_run(f).to_dict()["map"]), a, "一样")
	t.eq(G.who(f.meta), G.TWINS, "出发的时候还没换")

	var avg := func(ids: Array) -> float:
		var sum := 0.0
		for id in ids:
			sum += ItemValue.of(f.items.get_def(id))
		return sum / maxi(1, ids.size())
	var kit := 0.0
	for id in G.KIT:
		kit += ItemValue.of(f.items.get_def(id))
	var fill: Dictionary = AffixFill.fee(1)
	var bounty := 0.0
	var rule := f.run.events.drop_rule
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 400:
		var id := DropResolver.bounty_pick(rule, f.items, &"elite", rng)
		bounty += ItemValue.of(f.items.get_def(id)) / 400.0 if id != &"" else 0.0
	var best := {
		G.LOST: avg.call(G.goods(f.items)) * 4 * 0.2, G.TWINS: maxf(0.0, avg.call(G.seeds(f.items)) - 5.0), G.WIDOW: kit,
		G.SMITH: int(fill.get("funds", 0)) * 0.8, G.HUNTER: maxf(0.0, bounty - 30.0), G.CLERK: 40.0, G.SINGER: 0.0, G.CAT: avg.call(G.trinkets(f.items)), G.SELF: 0.0}
	var total := 0.0
	for id in best:
		total += best[id]
	var per := total / best.size() * G.CHANCE
	t.check(per <= 20.0, "每位都挑最值钱的，平均每趟 %.1f 金：%s" % [per, best])
	print("GATE-01 平均每趟 %.1f 金 %s" % [per, best])
	S.cleanup(N2.SLOT)
