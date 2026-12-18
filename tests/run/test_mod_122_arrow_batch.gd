## MOD-122：全部补箭的整单报价与实付清单（真 GameFlow 仓库、真集市价、原 Fletching.refill_all）。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Q := preload("res://core/run/mod_122/mod122_arrow_batch.gd")
const Q97 := preload("res://core/run/mod_97/mod97_arrow_quote.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod122_"


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.meta.funds = 1000
	f.meta.facility_levels[Market.ID] = 1
	f.meta.facility_levels[Smithy.ID] = 1
	return f


static func _bundle(f: GameFlow, left: int, page: int = -1) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(&"arrows"), 0)
	inst.uid = f.meta.allocate_uid()
	inst.state[WearProfile.CHARGES_KEY] = left
	if page < 0:
		f.meta.warehouse.try_add(inst, true)
	else:
		f.meta.warehouse.place(inst, Vector2i.ZERO, 0, page)
	return inst


static func _g(f: GameFlow, cfg: Dictionary = {}) -> Mod122ArrowBatch:
	return Q.new(H.new(f, K.snapshot(cfg)))


static func _cost(f: GameFlow, inst: ItemInstance) -> int:
	return Fletching.cost_of(f.market(), inst)


## 三捆：剩 0 / 10 / 25（原顺序 = 剩得少的在前 = 贵的在前）
static func _three(f: GameFlow) -> Array:
	return [_bundle(f, 25), _bundle(f, 0), _bundle(f, 10)]


static func run_exact_and_order(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "exact")
	var b := _three(f)
	var total := Fletching.total_cost(f.meta, f.market())
	f.meta.funds = total
	var g := _g(f)
	var q := g.quote()
	var rows: Array = q["ticket"]["rows"]
	t.eq(rows.map(func(row) -> int: return int(row["uid"])), [b[1].uid, b[2].uid, b[0].uid], "original order: fewest left first")
	t.check(bool(q["ok"]) and int(q["ticket"]["count"]) == 3 and int(q["ticket"]["spent"]) == total, "funds just enough: all three")
	t.eq(f.meta.funds, total, "quote spends nothing")
	var r := g.confirm(q["ticket"], "e1")
	t.check(bool(r["ok"]) and int(r["count"]) == 3 and int(r["spent"]) == total and int(r["left"]) == 0, "count / spent / left")
	t.eq(f.meta.funds, 0, "paid exactly")
	for x in b:
		t.eq((x as ItemInstance).charges(), 30, "bundle full")
	var again := g.confirm(q["ticket"], "e1")
	t.check(bool(again["replay"]) and f.meta.funds == 0, "same req: replay, no pay")
	t.eq(String(g.quote()["why"]), Q.X_NONE, "nothing left to fill")
	Support.cleanup(PREFIX + "exact")


static func run_first_short_and_mid_stop(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "stop")
	var b := _three(f)
	var c0 := _cost(f, b[1])
	var c1 := _cost(f, b[2])
	var c2 := _cost(f, b[0])
	t.check(c0 > c1 and c1 > c2, "costs fall along the order (%d > %d > %d)" % [c0, c1, c2])
	var g := _g(f)
	f.meta.funds = c0 - 1
	var q0 := g.quote()
	t.check(not bool(q0["ok"]) and String(q0["why"]) == Q.X_NONE and int(q0["ticket"]["count"]) == 0, "first bundle unaffordable: empty range")
	t.eq(String(g.confirm(q0["ticket"], "z")["why"]), Q.X_NONE, "empty range: confirm refused")
	t.eq(f.meta.funds, c0 - 1, "no pay")
	f.meta.funds = c0 + c2     # 够第一捆和最便宜的第三捆，但第二捆付不起：停在第二捆
	var q := g.quote()
	t.check(int(q["ticket"]["count"]) == 1 and int(q["ticket"]["spent"]) == c0 and int(q["ticket"]["left"]) == 2, "stops at the first unaffordable bundle")
	var r := g.confirm(q["ticket"], "m1")
	t.check(bool(r["ok"]) and r["filled"] == [b[1].uid], "only the first filled")
	t.eq(b[0].charges(), 25, "cheap later bundle not skipped-to")
	t.eq(b[2].charges(), 10, "unaffordable bundle untouched")
	t.eq(f.meta.funds, c2, "paid c0 only")
	t.check(bool(g.confirm(q0["ticket"], "z")["ok"]) == false, "old empty ticket still refused")
	Support.cleanup(PREFIX + "stop")


static func run_stale(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "stale")
	var b := _three(f)
	var g := _g(f)
	var q := g.quote()
	var one := Q97.new(H.new(f, K.snapshot()))
	t.check(bool(one.confirm(b[2].uid, one.quote(b[2].uid)["ticket"], "single")["ok"]), "one bundle refilled after quote")
	var funds := f.meta.funds
	var r := g.confirm(q["ticket"], "s1")
	t.eq(String(r["why"]), Q.X_STALE, "list changed: stale")
	t.eq(f.meta.funds, funds, "stale: no pay")
	t.eq(int(r["fresh"]["ticket"]["rows"].size()), 2, "fresh quote has two bundles")
	var q2: Dictionary = r["fresh"]
	b[0].state[WearProfile.CHARGES_KEY] = 0     # 换序：剩 25 的那捆变成剩 0
	t.eq(String(g.confirm(q2["ticket"], "s2")["why"]), Q.X_STALE, "order changed: stale")
	var q3 := g.quote()
	var rules := f.market().duplicate() as MarketRules
	rules.price_mult = f.market().price_mult * 2.0
	f.market_rules = rules
	t.eq(String(g.confirm(q3["ticket"], "s3")["why"]), Q.X_STALE, "unit price changed: stale")
	t.eq(f.meta.funds, funds, "still no pay")
	var q4 := g.quote()
	t.check(bool(g.confirm(q4["ticket"], "s1")["ok"]), "re-quote then pay (refusals keep req free)")
	Support.cleanup(PREFIX + "stale")


static func run_pages_and_keys(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "pages")
	f.meta.warehouse.set_page_count(3)
	var a := _bundle(f, 5, 0)
	var b := _bundle(f, 6, 2)
	var hits := [0, 0, 0]
	for i in 3:
		var box := hits
		var idx := i
		f.meta.warehouse.pages[i].changed.connect(func() -> void: box[idx] += 1)
	var off := _g(f, {K.FLETCHING: false})
	t.eq(String(off.quote()["why"]), H.PREFIX + K.WHY_OFF, "fletching off: no quote")
	var g := _g(f, {K.SMITHY: false})
	var q := g.quote()
	t.eq(q["ticket"]["pages"], [0, 2], "affected pages listed")
	var funds := f.meta.funds
	t.eq(String(off.confirm(q["ticket"], "p1")["why"]), H.PREFIX + K.WHY_OFF, "fletching off: refused")
	t.eq(f.meta.funds, funds, "off: no pay")
	hits[0] = 0
	hits[2] = 0
	var r := g.confirm(q["ticket"], "p1")
	t.check(bool(r["ok"]) and int(r["count"]) == 2, "smithy key off: batch refill still works")
	t.check(hits[0] > 0 and hits[2] > 0 and hits[1] == 0, "pages 0 and 2 notified, page 1 not")
	t.check(a.charges() == 30 and b.charges() == 30, "both pages filled")
	Support.cleanup(PREFIX + "pages")


static func run_save_round_trip(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "save")
	var b := _three(f)
	var g := _g(f)
	var q := g.quote()
	var tick: Dictionary = JSON.parse_string(JSON.stringify(q["ticket"]))
	t.check(f.save_meta(), "saved")
	f.meta = MetaSave.read(c.items, f.meta_path, f.meta_rules)
	var r := g.confirm(tick, "v1")
	t.check(bool(r["ok"]) and int(r["count"]) == 3, "round 1: reloaded save + JSON ticket")
	t.check(f.save_meta(), "saved again")
	var g2 := _g(f)
	g2.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	f.meta = MetaSave.read(c.items, f.meta_path, f.meta_rules)
	var funds := f.meta.funds
	var again := g2.confirm(tick, "v1")
	t.check(bool(again["replay"]) and int(again["spent"]) == int(r["spent"]), "round 2: receipt replays")
	t.eq(f.meta.funds, funds, "round 2: no second pay")
	t.eq(f.meta.warehouse.get_item(b[0].uid).charges(), 30, "round 2: still full")
	t.eq(String(g2.confirm({"rows": []}, "v1")["why"]), Q.X_REQ, "same req, other ticket: refused")
	var none := Q.new(H.new(null, K.snapshot()))
	t.eq(String(none.quote()["why"]), H.PREFIX + H.WHY_NO_SERVICE, "no service")
	Support.cleanup(PREFIX + "save")
