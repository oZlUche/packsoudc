## NPC-01 三位老相识（docs/plans/2026-12-24-three-regulars.md）：
## 九段各走一遍；隔 3 次出征才有下一段；借出的剑和钱袋丢了会再给、不能卖；三样便利各测一次，读档不重复给；
## 几句话各只说一次；有事不点开时买卖照常；老存档从第一段开始
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const TF := preload("res://tests/ui/test_faction_specialty.gd")
const SMITH := NpcDef.BLACKSMITH
const SHOP := NpcDef.SHOPKEEPER
const STALL := NpcDef.STALL_KEEPER


static func _flow() -> GameFlow:
	var f := NodeTrial.new_flow("user://test_npc_01")
	Support.pass_tutorials(f)
	return f


## 停在第 [param n] 段（0 起），[param told] = 听他说过了
static func _at(f: GameFlow, npc: StringName, n: int, told := true) -> void:
	f.meta.regulars[String(npc)] = {"done": n, "at": f.meta.runs - Regulars.GAP}
	if told:
		Regulars.hear(f.meta, npc, f.run if f.in_run() else null)


static func _enter(t: TestCase, f: GameFlow, chapter: String, kind: String, more: Dictionary = {}) -> bool:
	var spec := {"kind": kind, "chapter": chapter, "items": "shortsword", "vitality": 3}
	spec.merge(more, true)
	var why := NodeTrial.enter(f, spec)
	t.eq(why, "", "%s 的 %s 站得上去" % [chapter, kind])
	return why == ""


static func _lend(f: GameFlow, id: StringName) -> ItemInstance:
	var it := LoanCase.make(f.items.get_def(id), f.meta.allocate_uid())
	f.run.board.try_add(it, true)
	f.run.record_source(it, "loan")
	return it


## 这一局到此为止
static func _end(t: TestCase, f: GameFlow, out: bool) -> void:
	var r := f.run
	r.travel.clock.total = maxi(1, r.travel.clock.total)
	if out:
		r.phase = RunState.Phase.EXTRACTED
		r.end_reason = &"extract"
	else:
		r.fail(&"time_out")
	f._settle_run()
	t.check(f.result != null and f.result.is_extracted() == out, "结算了：%s" % ("撤离" if out else "战败"))


static func _trip(t: TestCase, f: GameFlow, chapter: String, out: bool, setup := Callable(), more: Dictionary = {}) -> void:
	if _enter(t, f, chapter, "rest", more):
		if setup.is_valid():
			setup.call()
		_end(t, f, out)


static func _store(f: GameFlow, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id))
	f.meta.warehouse.admit(it)
	return it


static func _valuables(f: GameFlow, rarity: int, n: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in f.items.all_ids():
		var d := f.items.get_def(id)
		if d.has_tag(ItemDef.VALUABLE) and d.rarity >= rarity and not d.is_unique() and not d.is_sealed() and out.size() < n:
			out.append(id)
	return out


static func run_smith(t: TestCase) -> void:
	t.begin("NPC-01 · 铁匠三段：两块钢锭；借来的剑带出去再带回来；看一眼")
	var f := _flow()
	t.check(f.regulars_on() and Regulars.calling(f.meta, SMITH) and not Regulars.heard(f.meta, SMITH), "一开始就有事")
	_store(f, &"steel_ingot")
	_store(f, &"steel_ingot")
	t.check(not bool(f.finish_regular(SMITH)["ok"]), "没听他说过：办不了")
	t.check(f.hear_regular(SMITH), "听他说")
	var locked := _store(f, &"steel_ingot")
	locked.set_locked(true)
	t.eq(Regulars.choices(f.meta, SMITH).size(), 2, "锁着的不拿")
	t.eq(f.finish_regular(SMITH)["text"], "行。那就没有借口了。", "办完他说的话")
	t.eq(f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"steel_ingot").size(), 1, "收走两块，锁着的还在")
	t.eq(Regulars.stage(f.meta, SMITH), {}, "下一段还没有")
	for i in 3:
		t.eq(Regulars.stage(f.meta, SMITH), {}, "隔了 %d 次：没有" % i)
		_trip(t, f, "free_mode", i != 1)
	t.check(Regulars.calling(f.meta, SMITH), "隔了 3 次：有事")
	t.eq(Regulars.loans(f.meta, &"free_mode"), [] as Array[StringName], "没点开：不借")
	f.hear_regular(SMITH)
	t.eq(Regulars.loans(f.meta, &"free_mode"), [Regulars.BLADE] as Array[StringName], "听过：去哪都借")
	_trip(t, f, "free_mode", true)
	t.check(not Regulars.ready(f.meta, SMITH), "没带着：不算")
	_trip(t, f, "free_mode", false, func() -> void: _lend(f, Regulars.BLADE))
	t.check(not Regulars.ready(f.meta, SMITH), "战败、剑丢了：不算")
	t.eq(Regulars.loans(f.meta, &"thunder_ridge"), [Regulars.BLADE] as Array[StringName], "丢了再借")
	_trip(t, f, "free_mode", true, func() -> void: _lend(f, Regulars.BLADE))
	t.check(Regulars.ready(f.meta, SMITH), "带着撤离：成了")
	t.eq(Regulars.loans(f.meta, &"free_mode"), [] as Array[StringName], "不用再借")
	f.meta.store_all()
	t.check(not f.meta.warehouse.items().any(func(i: ItemInstance) -> bool: return Regulars.is_loan(i)), "剑不进仓库")
	t.eq(f.finish_regular(SMITH)["text"], "刃口卷了。好，卷在该卷的地方。", "办完")
	f.meta.runs += Regulars.GAP
	f.hear_regular(SMITH)
	t.check(Regulars.ready(f.meta, SMITH) and not Regulars.has_perk(f.meta, SMITH), "第三段看一眼就行")
	t.check(bool(f.finish_regular(SMITH)["ok"]) and Regulars.has_perk(f.meta, SMITH), "便利到手")
	f.meta.runs += 9
	t.eq(Regulars.stage(f.meta, SMITH), {}, "没有第四段")
	NodeTrial.leave(f)


static func run_blade(t: TestCase) -> void:
	t.begin("NPC-01 · 借的剑和钱袋：伤害和制式短剑一样，重 6；店里不收、不能押、不能合；不进随机来源")
	var f := _flow()
	var d := f.items.get_def(Regulars.BLADE)
	var issue := f.items.get_def(&"shortsword")
	t.eq([d.cell_count(), d.weight, d.combat.base_stats, d.description], [3, 6, issue.combat.base_stats, ""], "1×3，重 6")
	t.check(not f.items.ids().has(Regulars.BLADE) and not f.items.ids().has(Regulars.PURSE), "不进随机来源")
	if _enter(t, f, "free_mode", "shop", {"coins": 100}):
		var shop := f.run.events.current_shop
		for id in Regulars.LOANS:
			var it := _lend(f, id)
			t.check(shop.refuse_reason(it) != "" and PawnBoard.refuse(shop, it) != "", "%s 不收" % id)
			Regulars.on_refused(f.run, it)
		t.check(f.run.tally.has(Regulars.REFUSED), "记一笔")
		var blade: ItemInstance = f.run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == Regulars.BLADE)[0]
		var other := ItemInstance.create(issue)
		t.check(not (f.run.modules[CraftingModule.ID] as CraftingModule).partner_ok(blade, other), "不拿去合")
	NodeTrial.leave(f)


static func run_shopkeeper(t: TestCase) -> void:
	t.begin("NPC-01 · 店主三段：雷鸣山径两个箱子；带钱袋从矿井回来；三件里挑一件")
	var f := _flow()
	if _enter(t, f, "free_mode", "shop"):
		t.check(f.hear_regular(SHOP), "店里听他说")
	_trip(t, f, "thunder_ridge", false, func() -> void: f.run.events.counted.emit(Regulars.CHESTS, 1))
	t.check(not Regulars.ready(f.meta, SHOP), "一个还不够（战败也记着）")
	_trip(t, f, "free_mode", true, func() -> void: f.run.events.counted.emit(Regulars.CHESTS, 5))
	t.check(not Regulars.ready(f.meta, SHOP), "别的图不算")
	if _enter(t, f, "thunder_ridge", "chest"):
		NodeTrial.play(f)
		t.eq(int(f.run.tally.get(Regulars.CHESTS, 0)), 1, "真开了一个")
		_end(t, f, true)
	t.check(Regulars.ready(f.meta, SHOP), "两个了")
	if _enter(t, f, "free_mode", "shop"):
		t.eq(f.finish_regular(SHOP)["text"], "没人动过。那他是换了条路。", "办完")
		var runs := f.meta.runs
		for i in 3:
			_end(t, f, true)
			t.eq(Regulars.stage(f.meta, SHOP), {}, "隔 %d 次：没有" % i)
			_enter(t, f, "free_mode", "shop")
		_end(t, f, true)
		t.eq(f.meta.runs, runs + 4, "办的那一趟不算，再过三趟")
	t.check(Regulars.calling(f.meta, SHOP), "第二段")
	Regulars.hear(f.meta, SHOP)
	t.eq([Regulars.loans(f.meta, &"free_mode"), Regulars.loans(f.meta, Regulars.MINE)], [[] as Array[StringName], [Regulars.PURSE] as Array[StringName]], "只有去矿井才带")
	_trip(t, f, "free_mode", true, func() -> void: _lend(f, Regulars.PURSE))
	t.check(not Regulars.ready(f.meta, SHOP), "别的图带回来不算")
	_trip(t, f, "sunken_mine", true, func() -> void: _lend(f, Regulars.PURSE))
	t.check(Regulars.ready(f.meta, SHOP), "矿井带回来了")
	t.eq(Regulars.finish(f.meta, SHOP)["text"], "袋子轻了。你没打开看过吧？……那就好。", "办完")
	f.meta.runs += Regulars.GAP
	if _enter(t, f, "free_mode", "shop"):
		f.hear_regular(SHOP)
		var three := Regulars.offers(f.meta, SHOP)
		t.eq(three.size(), 3, "三件：%s" % [three])
		t.check(three.all(func(id: StringName) -> bool: return f.items.get_def(id).rarity == 2), "都是稀有")
		t.check(not bool(f.finish_regular(SHOP, &"shortsword")["ok"]), "没摆出来的不给")
		var before := f.run.storage.item_count()
		var got: Dictionary = f.finish_regular(SHOP, three[1])
		t.check(bool(got["ok"]) and got["got"].def.id == three[1] and f.run.storage.item_count() == before + 1, "挑的那件落在地上")
		var m := MetaSave.read(f.items, f.meta_path)
		t.check(Regulars.has_perk(m, SHOP) and Regulars.stage(m, SHOP).is_empty(), "读档：已经给过")
		var back := RunSave.read(f.items, f.enemies, null, f.save_path)
		t.check(back != null and back.storage.items().any(func(i: ItemInstance) -> bool: return i.def.id == three[1]), "读档：东西还在地上")
		if back != null:
			back.dispose()
	NodeTrial.leave(f)


## LINK-01：第一张图上办成的先算，第二张图结算时不再算一遍
static func run_two_maps(t: TestCase) -> void:
	t.begin("NPC-01 · 接着走下一张图：第一张图开的箱子算数")
	var f := _flow()
	_at(f, SHOP, 0)
	if _enter(t, f, "free_mode", "shop"):
		var first := {"chapter": String(Regulars.RIDGE), Regulars.CHESTS: 1, "sent": []}
		Regulars.on_leg(f.meta, f.run, first)
		t.check(not Regulars.ready(f.meta, SHOP), "一个还不够")
		first["chapter"] = "free_mode"
		Regulars.on_leg(f.meta, f.run, first)
		t.check(not Regulars.ready(f.meta, SHOP), "别的图不算")
		first["chapter"] = String(Regulars.RIDGE)
		Regulars.on_leg(f.meta, f.run, first)
		t.check(Regulars.ready(f.meta, SHOP), "两个了")
		_at(f, SHOP, 1)
		Regulars.on_leg(f.meta, f.run, {"chapter": String(Regulars.MINE), "sent": [{"def": String(Regulars.PURSE)}]})
		t.check(Regulars.ready(f.meta, SHOP), "送回营的钱袋算带回来了")


static func run_stall(t: TestCase) -> void:
	t.begin("NPC-01 · 摊主三段：交一件史诗贵重物；仓库里五种；看一眼")
	var f := _flow()
	f.hear_regular(STALL)
	var low := f.items.all_ids().filter(func(id: StringName) -> bool: return f.items.get_def(id).has_tag(ItemDef.VALUABLE) and f.items.get_def(id).rarity < 3)
	_store(f, low[0])
	t.check(not Regulars.ready(f.meta, STALL), "不到史诗：不要")
	var ids := _valuables(f, 3, 6)
	var give := _store(f, ids[0])
	var keep := _store(f, ids[1])
	f.meta.toggle_favorite(ids[1])
	t.eq(Regulars.choices(f.meta, STALL).map(func(i: ItemInstance) -> int: return i.uid), [give.uid], "收藏的不拿")
	t.check(not bool(f.finish_regular(STALL, keep.uid)["ok"]), "点名也不拿")
	t.eq(f.finish_regular(STALL, give.uid)["text"], "……没差多少嘛。", "办完")
	t.check(f.meta.warehouse.get_item(give.uid) == null, "那件给他了")
	f.meta.runs += Regulars.GAP
	f.hear_regular(STALL)
	for id in [ids[1], ids[2], ids[3]]:
		_store(f, id)
	t.eq([Regulars.kinds_owned(f.meta, ItemDef.VALUABLE).size(), Regulars.ready(f.meta, STALL)], [4, false], "同种的算一种：四种不够")
	_store(f, ids[4])
	t.check(Regulars.ready(f.meta, STALL), "五种")
	t.eq(f.finish_regular(STALL)["text"], "你现在也看得出来了。", "办完，东西还在")
	t.eq(Regulars.kinds_owned(f.meta, ItemDef.VALUABLE).size(), 5, "一件没少")
	f.meta.runs += Regulars.GAP
	f.hear_regular(STALL)
	t.eq(Regulars.resale(f.meta, f.items.get_def(ids[0]), f.sell_ratio()), -1, "没办完：不写")
	f.finish_regular(STALL)
	var treasure: Array = f.items.all_ids().filter(func(id: StringName) -> bool: return f.items.get_def(id).has_tag(&"treasure"))
	var d := f.items.get_def(treasure[0])
	t.eq(Regulars.resale(f.meta, d, f.sell_ratio()), MetaState.sell_price_of(ItemInstance.create(d), f.sell_ratio()), "写的就是真卖的价")
	t.eq(Regulars.resale(f.meta, f.items.get_def(&"shortsword"), f.sell_ratio()), -1, "别的货不写")
	NodeTrial.leave(f)


static func run_arrows(t: TestCase) -> void:
	t.begin("NPC-01 · 铁匠的便利：每次回来头一捆箭不收钱，第二捆照价；读档不重来；再回来又有一次")
	var f := _flow()
	var pair: Array[ItemInstance] = []
	for i in 3:
		var it := _store(f, &"arrows")
		it.state[WearProfile.CHARGES_KEY] = 1
		pair.append(it)
	f.meta.funds = 1000
	var cost := Fletching.cost_of(f.market(), pair[0])
	t.eq([Fletching.price_of(f.meta, f.market(), pair[0]), Fletching.total_cost(f.meta, f.market())], [cost, cost * 3], "没办完：照价")
	_at(f, SMITH, 3, false)
	t.eq([Fletching.price_of(f.meta, f.market(), pair[0]), Fletching.total_cost(f.meta, f.market())], [0, cost * 2], "头一捆不收")
	t.eq([f.refill_arrows(pair[0].uid), f.meta.funds], ["", 1000], "补了，没花钱")
	var m := MetaState.from_dict(f.meta.to_dict(), f.items)
	t.check(not Regulars.free_arrows(m), "读档：用过了")
	t.eq([f.refill_arrows(pair[1].uid), f.meta.funds], ["", 1000 - cost], "第二捆照价")
	f.meta.runs += 1
	f.meta.funds = 0
	t.eq(f.refill_all_arrows(), {"count": 1, "spent": 0, "left": 0}, "又回来一次：没钱也能补一捆")
	NodeTrial.leave(f)


static func run_extra(t: TestCase) -> void:
	t.begin("NPC-01 · 店主的便利：散货摊多摆一件自己选的品类，原来几格不变；锁着留、不锁换；没办完选不了")
	var f := _flow()
	f.meta.facility_levels[&"market"] = 3
	t.check(not f.choose_extra_kind(&"armor"), "没办完：选不了")
	var plain := MetaState.from_dict(f.meta.to_dict(), f.items)
	plain.facility_levels[&"market"] = 3
	_at(f, SHOP, 3, false)
	t.check(f.choose_extra_kind(&"armor") and not f.choose_extra_kind(&"nothing"), "选护甲")
	for i in 6:
		Market.restock(plain, f.market(), f.items)
		Market.restock(f.meta, f.market(), f.items)
		var got := f.meta.market_stock
		t.eq(got.size(), plain.market_stock.size() + 1, "多一件")
		t.eq(got.slice(0, -1), plain.market_stock, "别的格逐种子不变")
		t.check(f.items.get_def(StringName(String(got[-1]["id"]))).has_tag(&"armor"), "是护甲：%s" % got[-1]["id"])
	var at := f.meta.market_stock.size() - 1
	var id: String = f.meta.market_stock[at]["id"]
	Market.toggle_lock(f.meta, at)
	Market.restock(f.meta, f.market(), f.items)
	t.eq([f.meta.market_stock.size() - 1, f.meta.market_stock[-1]["id"]], [at, id], "锁着的留下，不会越来越多")
	var again := MetaState.from_dict(f.meta.to_dict(), f.items)
	again.facility_levels[&"market"] = 3
	Market.restock(again, f.market(), f.items)
	t.eq([again.market_stock.size() - 1, again.market_stock[-1]["id"]], [at, id], "读档再换货，锁着的还在")
	f.meta.funds = 100000
	t.eq(f.buy_market(at), "", "买得到")
	var m := MetaState.from_dict(f.meta.to_dict(), f.items)
	t.eq([Regulars.extra_kind(m), m.market_stock.size(), Regulars.is_extra(m.market_stock[-1])], [&"armor", at + 1, true], "读档照旧，不多给")
	NodeTrial.leave(f)


static func run_lines(t: TestCase) -> void:
	t.begin("NPC-01 · 几句话：做过才说，各只说一次；没有人的集市那句先不登记")
	var f := _flow()
	var all := Regulars.LINES
	t.eq([all[SMITH].size(), all[SHOP].size(), all[STALL].size()], [4, 3, 4], "十一句")
	var deeds := {
		"lost_epic": func() -> void: f.run.storage.insert(ItemInstance.create(f.items.get_def(&"antler_pike"))),
		"stone_armor": func() -> void: f.run.board.try_add(ItemInstance.create(f.items.get_def(&"glazed_scale")), true),
		"empty_handed": func() -> void:
			for i: ItemInstance in f.run.board.items().duplicate():
				if not i.def.is_bag:
					f.run.board.remove(i.uid),
		"first_core": func() -> void: f.run.boss_cleared = true,
		"big_haul": func() -> void: f.run.wallet.earn(500, &"test"),
		"left_pawn": func() -> void: PawnBoard.of(f.run).board.try_add(ItemInstance.create(f.items.get_def(&"shortsword")), true),
		"tried_loan": func() -> void: f.run.tally[Regulars.REFUSED] = 1,
		"merchant_out": func() -> void: f.run.character_id = &"merchant",
		"collector_run": func() -> void: f.run.character_id = &"collector",
	}
	var who := {}
	for npc: StringName in all:
		t.eq(f.recall_regular(npc), "", "%s 一开始没话" % npc)
		for id in all[npc]:
			who[id] = npc
	for id: String in deeds:
		f.meta.regulars = {}
		_trip(t, f, "free_mode", id != "collector_run", deeds[id])
		t.check((f.meta.regulars.get("due", []) as Array).has(id), "%s 记下了：%s" % [id, f.meta.regulars])
		f.meta.regulars["due"] = [id]
		f.meta.regulars = Regulars.read(JSON.parse_string(JSON.stringify(f.meta.regulars)))
		t.eq(f.recall_regular(who[id]), String(all[who[id]][id]["zh"]), "%s 说一次" % id)
		_trip(t, f, "free_mode", id != "collector_run", deeds[id])
		t.check(not (f.meta.regulars.get("due", []) as Array).has(id), "%s 再做一次也不说了" % id)
	f.meta.regulars = {}
	_trip(t, f, "free_mode", true)
	t.eq((f.meta.regulars.get("due", []) as Array), [], "平平常常回来：没话")
	for i in 3:
		t.eq(f.recall_regular(SHOP), "", "输 %d 趟：没话" % i)
		_trip(t, f, "free_mode", false)
	t.eq(f.recall_regular(SHOP), "先赊着，不记名字。", "连输三趟")
	for id in _valuables(f, 0, 29):
		f.meta.extracted_defs[String(id)] = true
	t.eq(f.recall_regular(STALL), "", "带出过 29 种：没话")
	for id in _valuables(f, 0, 30):
		f.meta.extracted_defs[String(id)] = true
	t.eq([f.recall_regular(STALL), f.recall_regular(STALL)], ["你那儿比我这儿像样。", ""], "30 种，说一次")
	NodeTrial.leave(f)


static func run_old_save(t: TestCase) -> void:
	t.begin("NPC-01 · 老存档从第一段开始；没碰过不写键；坏数据当没有")
	var m := MetaState.new()
	t.check(not m.to_dict().has("regulars"), "没碰过不写键")
	m.runs = 40
	var old := MetaState.from_dict(m.to_dict(), ItemDatabase.new())
	for npc in NpcDef.IDS:
		t.eq([Regulars.done(old, npc), Regulars.stage(old, npc)], [0, Regulars.STAGES[npc][0]], "%s 第一段" % npc)
	t.eq(Regulars.read("x"), {}, "坏的当没有")
	t.eq(Regulars.read({"nobody": {"done": 2}, "blacksmith": {"done": 9}, "due": 3}), {"blacksmith": {"done": 3}}, "不认识的不收")
	for npc: StringName in Regulars.STAGES:
		for st: Dictionary in Regulars.STAGES[npc]:
			for k in ["say", "goal", "end"]:
				t.check(not st.has(k) or (String(st[k]["zh"]) != "" and String(st[k]["en"]) != ""), "%s 中英都有" % npc)


static func frame_badge(t: TestCase, root: Window) -> void:
	t.begin("NPC-01 · 出征页摆上借来的剑，双击这趟不带；铁匠头像的小点、纸条、【完成】；不点开照样能用")
	var game = TF._game(root, {})
	var flow: GameFlow = game.flow
	_at(flow, SMITH, 1)
	var setup = TF._setup(game)
	var mine := func() -> Array: return setup.board.items().filter(func(i: ItemInstance) -> bool: return Regulars.is_loan(i))
	t.eq(mine.call().size(), 1, "剑在棋盘上")
	t.check(setup._loan_box() == null, "不算阵营专精的借件")
	if mine.call().size() == 1:
		t.check(setup.leave_loan(mine.call()[0].uid), "这趟不带")
		setup._refresh()
		t.eq(mine.call().size(), 0, "拿下来就不再摆")
	var badge := NpcBadge.make(SMITH, flow.meta, flow.items)
	root.add_child(badge)
	flow.meta.regulars = {}
	badge.flow = flow
	t.check(badge.dot.visible and not badge.is_open(), "有事：小点亮着，自己不弹")
	badge.talk()
	t.eq(badge.line_label.text, Regulars.say(Regulars.STAGES[SMITH][0]), "点开才说")
	t.check(not badge.dot.visible and Regulars.heard(flow.meta, SMITH), "听过、还没办到：点灭了")
	t.eq(badge._matter.find_children("*", "Button", true, false).size(), 0, "办不到没有【完成】")
	badge.more_btn.pressed.emit()
	t.check(not badge.last.has("matter") and not badge._matter.visible, "「……」接着说闲话")
	badge.close()
	_store(flow, &"steel_ingot")
	_store(flow, &"steel_ingot")
	badge.sync_dot()
	t.check(badge.dot.visible, "钢锭够了：又亮")
	badge.talk()
	var keys := badge._matter.find_children("*", "Button", true, false)
	t.eq(keys.map(func(b: Button) -> String: return b.text), ["完成"], "【完成】")
	if keys.size() == 1:
		(keys[0] as Button).pressed.emit()
	t.eq([badge.line_label.text, Regulars.done(flow.meta, SMITH), badge.dot.visible], ["行。那就没有借口了。", 1, false], "办完")
	badge.queue_free()
	TF._close(game)
