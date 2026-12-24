## ENVOY-01 · 诸族元老院边境使团登场（docs/collaboration/推进/发布/2026-12-23-内容第十八批.md）：打赢机关沙漏的首领才来，旧存档回营补一次；
## 五张剧情委托从接到交各走一遍，取实物和拓印、两种裁决都走；行商执照走不到两家店不能选、封好的货不能用不能换；沿途报价和真店对得上
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const G := preload("res://tests/meta/test_guild_01.gd")
const Licence := preload("res://core/run/specialties/envoy.gd")
const PREFIX := "guild_01"     # 和借来的 _flow 用同一份存档名
const ENVOY := &"envoy"
const SEALS := &"envoy_two_seals"
const PASTE := &"envoy_seal_paste"
const SITE := &"envoy_on_site"
const WITNESS := &"envoy_third_witness"
const NAME := &"envoy_name_beneath"
const EARLY := [SEALS, PASTE]


static func _flow(c: TestSupport.Content, cleared: bool = true) -> GameFlow:
	var f := G._flow(c, false)
	if cleared:
		f.meta.core_clears.append(&"clockwork_hourglass")
		f.sync_commissions()
	return f


static func _done(f: GameFlow, ids: Array, rep: int) -> void:
	for id: StringName in ids:
		f.meta.commissions.entries[String(id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}
	f.meta.commissions.rep[String(ENVOY)] = rep
	f.sync_commissions()


static func run_content(t: TestCase) -> void:
	t.begin("ENVOY-01 · 五张委托、三种纸条、节点；内容自洽")
	var fac := Commissions.faction(ENVOY)
	t.eq([fac.listed, fac.arrives, fac.arrive_chapter, fac.permit], [true, Commissions.ARRIVES_CORE, &"clockwork_hourglass", SITE], "登场条件、许可单")
	var all := Commissions.of_faction(ENVOY)
	t.eq(all.map(func(d: CommissionDef) -> StringName: return d.id), [SEALS, PASTE, SITE, WITNESS, NAME], "先后")
	t.eq(all.map(func(d: CommissionDef) -> int: return Commissions.reputation_of(d)), [10, 10, 5, 5, 5], "声望")
	t.eq(all.map(func(d: CommissionDef) -> int: return Commissions.required_rep(d)), [0, 0, 10, 10, 25], "要多少声望")
	t.eq(fac.regular.map(func(r: Dictionary) -> String: return String(r["goal"])), ["visit_nodes", "sell_found", "hand_in"], "三种纸条")
	t.eq(int(fac.regular[0]["bands"][0][0]), 2, "到访店至少两家")
	t.eq(Commissions.validate_all(Commissions.defs(), Commissions.factions()), [] as Array[String], "前置都对得上")
	for d in all:
		var p := d.stages[0].params
		var rows: Array = p.get("options", []) + p.get("evidence", []) + (p.get("left", {}) as Dictionary).get("lines", []) + (p.get("right", {}) as Dictionary).get("lines", [])
		for o: Dictionary in rows:
			t.check(String(o["text"]).length() <= 40 and String(o["texts"]["en"]) != "", "%s：不超过 40 字、有英文" % d.id)
		for pick: String in d.replies:
			t.check(String(d.replies[pick]["zh"]).length() <= 40, "%s：回话不超过 40 字" % d.id)
	var c := TestSupport.load_content()
	for id: StringName in [&"envoy_shield", &"envoy_rubbing", &"envoy_crate"]:
		var def := c.items.get_def(id)
		t.check(def.description == "" and def.is_commission() and not c.items.ids().has(id), "%s：说明留空，不会随机掉" % id)
	t.eq([c.items.get_def(&"envoy_shield").shape.cell_count(), c.items.get_def(&"envoy_rubbing").shape.cell_count(), c.items.get_def(&"envoy_crate").shape.cell_count()], [4, 1, 2], "占格")
	var best := 0
	for id in fac.regular[2]["params"]["ids"]:
		best = maxi(best, ShopSession.sell_price_for(c.items.get_def(StringName(String(id))), null, null))
	t.check(int(fac.regular[2]["u"]) > best, "交一件比卖掉多")


static func run_arrival(t: TestCase) -> void:
	t.begin("ENVOY-01 · 登场：没打赢沙漏不来；打赢后结算时来；旧存档回营补一次。没来前告示、赠礼里没有使团")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, false)
	var book := f.meta.commissions
	t.check(not book.arrived.has("envoy") and book.state_of(SEALS) == "", "没打赢：没来")
	t.check(not NoticeBoard.open_factions(book).has(Commissions.faction(ENVOY)) and not Commissions.listed_factions().has(Commissions.faction(ENVOY)), "告示栏、委托簿都不列")
	t.eq(Commissions.arrive(book, 6, [&"thunder_ridge"]).has(ENVOY), false, "打赢别的图不算")
	t.check(Commissions.arrive(book, 6, [&"clockwork_hourglass"]).has(ENVOY), "打赢沙漏：结算时来")
	f = _flow(c)
	book = f.meta.commissions
	t.check(book.arrived.has("envoy") and EARLY.all(func(id: StringName) -> bool: return book.state_of(id) == CommissionBook.TAKEN), "旧存档：回营就来，头两张自动接上")
	t.eq(Commissions.arrive_late(book, 9, f.meta.core_clears), [] as Array[StringName], "只补一次")
	t.check(not NoticeBoard.open_factions(book).has(Commissions.faction(ENVOY)), "许可单没办完：还不出纸条")
	Support.cleanup(PREFIX)


static func run_compare(t: TestCase) -> void:
	t.begin("ENVOY-01 · 《一柄盾，两枚印》《印泥》：点错不记、能再点；点对当场结案；印样每份存档固定、只差一格")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	var book := f.meta.commissions
	t.eq(bool(f.compare_commission(SEALS, 0)["ok"]), false, "点错")
	t.eq(book.state_of(SEALS), CommissionBook.TAKEN, "还在手上")
	t.check(bool(f.compare_commission(SEALS, 2)["done"]), "点对了：结案")
	t.eq(book.rep_of(ENVOY), 10, "声望")
	t.eq(book.state_of(SITE), CommissionBook.TAKEN, "下一张接上")
	for i in 40:
		var pair := CaseFile.stamp(i)
		var diff := range(CaseFile.SIDE * CaseFile.SIDE).filter(func(k: int) -> bool: return pair["left"][k] != pair["right"][k])
		t.eq(diff, [pair["odd"]], "只差一格 %d" % i)
	var at := CaseFile.odd(Commissions.def(PASTE).stages[0].params, CaseFile.seed_of(f.meta, PASTE))
	var back := MetaState.from_dict(f.meta.to_dict(), c.items, f.meta_rules)
	t.eq(CaseFile.seed_of(back, PASTE), CaseFile.seed_of(f.meta, PASTE), "存读后是同一枚")
	t.eq(bool(f.compare_commission(PASTE, (at + 1) % 49)["ok"]), false, "点错格")
	t.check(bool(f.compare_commission(PASTE, at)["done"]), "点对了")
	t.eq(book.rep_of(ENVOY), 20, "声望")
	Support.cleanup(PREFIX)


static func run_testify(t: TestCase) -> void:
	t.begin("ENVOY-01 · 《原处作证》：标一处，走开还在；实物、拓印只取一样，落在脚边；带出去才算；败退重来；裁决时拓印少一句")
	var c := TestSupport.load_content("free_mode")
	for what: StringName in [&"relic", &"rubbing"]:
		var f := _flow(c)
		_done(f, EARLY, 20)
		var book := f.meta.commissions
		var s := G._begin(f, c, 11)
		var mod := CommissionModule.of(s)
		var marks := G._kinds(s, CommissionTracks.RELIC)
		t.eq(marks.size(), 1, "标一处")
		var at := int(marks[0]["node"])
		t.check(mod.testify(s.current_node(), what) == null, "不在那里取不了")
		G._enter(s, at)
		s.travel.moved.emit(MoveIntent.new(), false)
		t.eq(G._kinds(s, CommissionTracks.RELIC), marks, "站上去、走完一步标还在")
		s.map.get_node(at).state = MapNode.State.VISITED
		var away := int(s.map.entry_ids[0])
		G._enter(s, away)
		s.travel.moved.emit(MoveIntent.new(), false)
		if MapNavigator.distance_map(s.map, away).has(at):
			t.eq(G._kinds(s, CommissionTracks.RELIC), marks, "走开了还能回来")
		G._enter(s, int(G._kinds(s, CommissionTracks.RELIC)[0]["node"]))
		var inst := f.testify_here(what)
		t.check(inst != null and s.storage.has_item(inst.uid) and not s.board.has_item(inst.uid), "落在脚边")
		t.check(f.testify_here(&"relic") == null and f.testify_here(&"rubbing") == null, "只取一样")
		t.eq(G._kinds(s, CommissionTracks.RELIC), [], "标收了")
		var back := CommissionModule.new()
		back.restore(JSON.parse_string(JSON.stringify(mod.to_dict())))
		t.eq(back.taken_here, mod.taken_here, "存读后记得取过")
		s.fail(&"time_out")
		f._settle_run()
		t.eq(book.state_of(SITE), CommissionBook.TAKEN, "败退：下一局重来")
		s = G._begin(f, c, 12)
		G._enter(s, int(G._kinds(s, CommissionTracks.RELIC)[0]["node"]))
		inst = f.testify_here(what)
		s.storage.remove(inst.uid)
		s.board.requires_bag = false
		t.check(s.board.try_add(inst, true), "放进背包")
		s.force_extract()
		f._settle_run()
		t.eq(book.state_of(SITE), CommissionBook.READY, "带出去了")
		t.eq(f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.is_commission()).size(), 0, "物证不进仓库")
		f.claim_commission(SITE)
		t.eq(String(book.entry(SITE)["pick"]), String(what), "记着带回哪一样")
		t.check(Commissions.def(SITE).reply(String(what)) != "", "有回话")
		t.eq(CaseFile.evidence(book, Commissions.def(NAME).stages[0].params).size(), 4 if what == &"relic" else 3, "证据几句")
		Support.cleanup(PREFIX)


static func run_witness_and_ruling(t: TestCase) -> void:
	t.begin("ENVOY-01 · 《第三位证人》现场点出不实的一句；《谁的名字刻在下面》两种裁决声望一样、回话不同")
	var c := TestSupport.load_content("free_mode")
	var said: Array = []
	for pick: String in ["clan", "joint"]:
		var f := _flow(c)
		_done(f, EARLY, 20)
		var book := f.meta.commissions
		var s := G._begin(f, c, 11)
		var mod := CommissionModule.of(s)
		t.check(mod.compare(s.current_node(), 1).is_empty(), "不在那里核对不了")
		G._enter(s, int(G._kinds(s, CommissionTracks.SITE)[0]["node"]))
		t.check(f.compare_here(0).is_empty() and not f.compare_here(1).is_empty(), "点错能再点，点对了记下")
		t.eq(G._kinds(s, CommissionTracks.SITE), [], "标收了")
		s.fail(&"time_out")
		f._settle_run()
		t.eq(book.state_of(WITNESS), CommissionBook.READY, "败退也算")
		f.claim_commission(WITNESS)
		t.eq(book.state_of(NAME), "", "另一张没办完：还不能裁决")
		_done(f, EARLY + [SITE, WITNESS], 30)
		t.eq(book.state_of(NAME), CommissionBook.TAKEN, "裁决接上")
		t.check(bool(f.choose_commission(NAME, pick)["done"]), "裁决：%s" % pick)
		t.eq(book.rep_of(ENVOY), 35, "声望一样")
		said.append(Commissions.def(NAME).reply(String(book.entry(NAME)["pick"])))
		Support.cleanup(PREFIX)
	t.check(said[0] != "" and said[1] != "" and said[0] != said[1], "后续来信不同")


## 走得到两家店的一局，带着执照。返回 [流程, 局, 两家店的点号]
static func _trade(c: TestSupport.Content, rep: int = 50) -> Array:
	var f := _flow(c)
	f.meta.commissions.rep["envoy"] = rep
	for ch in f.chapters:
		if ch.requires_unlock != &"":
			f.meta.grant_unlock(ch.requires_unlock)
	for seed_ in range(1, 60):
		f.specialty = {"faction": "envoy", "pick": ""}
		var probe := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets)
		var from := int(probe.map.entry_ids[0])
		if not Licence.two_shops(probe.map, from):
			continue
		f.result = null
		var s := f.begin(c.chapter, null, seed_, [] as Array[int], null, [], null, &"", 0, from)
		if s != null:
			s.board.requires_bag = false
			return [f, s, Licence._shops(s.map, from)]
	return []


static func _open(s: RunState, id: int) -> ShopSession:
	if s.events.current_shop != null:
		s.events.current_shop.leave()
	s.travel.current_id = id
	s.events._open_shop(s.map.get_node(id))
	return s.events.current_shop


static func _give(s: RunState, id: StringName, source: String = "search") -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id))
	s.board.try_add(inst, true)
	s.item_sources[str(inst.uid)] = {"source": source}
	return inst


static func _edge(a: int, b: int) -> MapEdge:
	var e := MapEdge.new()
	e.from_id = a
	e.to_id = b
	return e


static func run_licence(t: TestCase) -> void:
	t.begin("ENVOY-01 · 行商执照：没有两家店写原因；店里封、别家交；加价封顶；封好不能用；没交掉原样归还；告示也算卖出")
	var eff: SpecialtyEffect = Specialties.effect_of(ENVOY)
	var line := MapGraph.new()
	for i in 3:
		var n := MapNode.new()
		n.id = i
		n.type = &"shop" if i > 0 else &"battle"
		line.add_node(n)
	line.entry_ids = [0] as Array[int]
	t.eq(eff.why({"graph": line, "from": 0}, &""), UiText.t("spec.two_shops"), "走不到店：写原因")
	line.add_edge(_edge(0, 1))
	t.eq(eff.why({"graph": line, "from": -1}, &""), UiText.t("spec.two_shops"), "只有一家")
	line.add_edge(_edge(1, 2))
	t.eq(eff.why({"graph": line, "from": 0}, &""), "", "两家了")
	t.eq([Licence.bonus_of(50), Licence.bonus_of(149), Licence.bonus_of(1000)], [10, 29, 30], "两成，最多 30")
	var c := TestSupport.load_content("free_mode")
	var got := _trade(c)
	t.check(not got.is_empty(), "找得到带两家店的图")
	if got.is_empty():
		return
	var f: GameFlow = got[0]
	var s: RunState = got[1]
	var shops: Array = got[2]
	var m := SpecialtyModule.of(s)
	s.board.try_add(LoanCase.make(s.items.get_def(Licence.CRATE)), true)     # 出征页摆的那一只
	var box := Licence.crate_of(s)
	t.check(box != null, "借来的箱子在棋盘上")
	var goods := _give(s, &"wooden_idol")
	var carried := _give(s, &"clay_figure", "departure")
	t.eq(m.actions(goods), [] as Array[Dictionary], "不在店里不能封")
	var shop := _open(s, int(shops[0]))
	t.eq(m.actions(carried), [] as Array[Dictionary], "带来的不收")
	t.eq(m.actions(goods).size(), 1, "捡到的能封")
	var kits := KitModule.of(s)
	if kits != null:
		kits.seals[str(goods.uid)] = {"node": 0, "price": 1}
		t.eq(m.actions(goods), [] as Array[Dictionary], "封蜡记过价的不收")
		kits.seals.erase(str(goods.uid))
	var price := shop.sell_price_of(goods.def, goods)
	t.check(String((m.actions(goods)[0]["run"] as Callable).call()) != "", "封")
	t.check(not s.board.has_item(goods.uid) and LoanCase.is_filled(box) and m.actions(carried).is_empty(), "进了箱子，不能再封第二件")
	t.check(shop.refuse_reason(box) != "", "箱子不能卖")
	t.check(String(m.actions(box)[0]["why"]) != "" and m.effect().deliver(m) == "", "同一家不能交")
	var back := RunSave.from_text(RunSave.to_text(s), f.items, f.enemies, f.sets)
	t.eq([SpecialtyModule.of(back).data, LoanCase.members(Licence.crate_of(back), f.items)[0].uid], [m.data, goods.uid], "存读后一样")
	back.dispose()
	t.eq(m.effect().redeem(s, box)[0].uid, goods.uid, "带出去原样归还")
	_open(s, int(shops[1]))
	var had := s.wallet.balance
	t.check(String(m.actions(box)[0]["why"]) == "" and String((m.actions(box)[0]["run"] as Callable).call()) != "", "另一家：交货")
	t.eq(s.wallet.balance - had, price + Licence.bonus_of(price), "正常卖价加两成")
	t.check(Licence.crate_of(s) == null and m.actions(_give(s, &"stone_figurine")).is_empty(), "一局一次")
	t.eq(m.rows()[0]["side"], UiText.t("spec.crate_done"), "状态写已交货")
	Support.cleanup(PREFIX)


static func run_quote(t: TestCase) -> void:
	t.begin("ENVOY-01 · 沿途报价：头一家店问一次；报的那类真是那家摆得最多的；不动别的；不到 50 声望没有")
	var c := TestSupport.load_content("free_mode")
	var low := _trade(c, 49)
	t.check(RouteQuoteModule.of(low[1]) == null, "49 声望没有")
	Support.cleanup(PREFIX)
	var got := _trade(c)
	var f: GameFlow = got[0]
	var s: RunState = got[1]
	var q := RouteQuoteModule.of(s)
	t.check(q != null and not q.can_ask() and q.ask() == "", "没进店问不了")
	_open(s, int(got[2][0]))
	s.map.get_node(int(got[2][0])).state = MapNode.State.VISITED
	t.check(q.can_ask(), "头一家能问")
	var target := q.next_shop()
	var before := JSON.stringify(target.to_dict())
	var uid := ItemInstance._next_uid
	var said := q.ask()
	t.check(said != "" and not q.can_ask(), "问到了：%s" % said)
	t.eq([JSON.stringify(target.to_dict()), ItemInstance._next_uid], [before, uid], "那家店、道具编号都没动")
	t.eq(q.marks(), {target.id: RouteQuoteModule.kind_name(q.kind)}, "标在图上")
	var real := _open(s, target.id)
	var count := {}
	for it: ItemInstance in real.board.items():
		count[GridTidy.kind_of(it.def)] = int(count.get(GridTidy.kind_of(it.def), 0)) + 1
	t.eq(int(count.get(q.kind, 0)), int(count.values().max()), "真店里这一类最多")
	# 放在比货之后：读档、丢掉那一份会动共用道具表里这一局隐藏的那几件
	var back := RunSave.from_text(RunSave.to_text(s), f.items, f.enemies, f.sets)
	t.eq(RouteQuoteModule.of(back).to_dict(), q.to_dict(), "存读后一样")
	back.dispose()
	q.node = -1
	t.check(not q.can_ask(), "第二家店问不了")
	Support.cleanup(PREFIX)


static func run_sell_note(t: TestCase) -> void:
	t.begin("ENVOY-01 · 《路上所得》：卖出本局捡到的才记，同一件不重复；带来的不算")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	_done(f, EARLY + [SITE, WITNESS, NAME], 30)
	var book := f.meta.commissions
	var note := {"faction": "envoy", "goal": "sell_found", "params": {}, "count": 2, "band": 0, "left": 3, "name": "路上所得", "text": "{n}", "funds": 24}     # 【构造】
	book.notes["note_900"] = note
	book.pins[0] = "note_900"
	t.eq(f.take_commission(&"note_900"), "", "接下")
	var s := G._begin(f, c, 11)
	s.board.requires_bag = false
	var mod := CommissionModule.of(s)
	mod.on_sold(_give(s, &"clay_figure", "departure"))
	t.eq(mod.progress(&"note_900", 0), 0, "带来的不算")
	var one := _give(s, &"clay_figure")
	mod.on_sold(one)
	mod.on_sold(one)
	t.eq(mod.progress(&"note_900", 0), 1, "同一件只记一次")
	var shop := ShopSession.new(s.current_node(), s.events.economy, s.items, s.wallet)
	s.events.shop_opened.emit(s.current_node(), shop)
	shop.dealt.emit([], [_give(s, &"wooden_idol")], 0, 0)
	t.eq(mod.progress(&"note_900", 0), 2, "在店里成交的记上")
	Support.cleanup(PREFIX)
