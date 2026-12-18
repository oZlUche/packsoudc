## MOD-97：营地补箭报价凭据与实付核对（真 GameFlow 仓库、真集市价、真 Fletching）。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Q := preload("res://core/run/mod_97/mod97_arrow_quote.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod97_"


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 1000
	f.meta.facility_levels[Market.ID] = 1
	f.meta.facility_levels[Smithy.ID] = 1
	return f


static func _bundle(f: GameFlow, id: StringName, left: int) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	inst.state[WearProfile.CHARGES_KEY] = left
	f.meta.warehouse.try_add(inst, true)
	return inst


static func _host(f: GameFlow, cfg: Dictionary = {}) -> Mod05CampHost:
	return H.new(f, K.snapshot(cfg))


static func run_quote_and_pay_once(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "once")
	var a := _bundle(f, &"arrows", 10)
	var g := Q.new(_host(f))
	var q := g.quote(a.uid)
	var want := Fletching.cost_of(f.market(), a)
	t.check(bool(q["ok"]) and int(q["cost"]) == want and want > 0, "quote = Fletching.cost_of")
	t.eq(int(q["ticket"]["left"]), 10, "ticket keeps charges left")
	t.eq(int(q["ticket"]["unit"]), Market.price_of(f.market(), a.def), "ticket keeps unit price")
	t.eq(f.meta.funds, 1000, "quote spends nothing")
	var r := g.confirm(a.uid, q["ticket"], "r1")
	t.check(bool(r["ok"]) and int(r["paid"]) == want, "confirm pays exactly the quote")
	t.eq(f.meta.funds, 1000 - want, "funds down once")
	t.eq(a.charges(), a.def.wear.max_charges, "bundle full")
	var again := g.confirm(a.uid, q["ticket"], "r1")
	t.check(bool(again["ok"]) and bool(again["replay"]), "same req replays")
	t.eq(f.meta.funds, 1000 - want, "replay pays nothing")
	var other := g.confirm(a.uid, q["ticket"], "r2")
	t.eq(String(other["why"]), Q.X_FULL, "new req on old ticket: bundle now full")
	t.eq(f.meta.funds, 1000 - want, "refused: no pay")
	var q2 := g.quote(a.uid)
	t.eq(String(q2["why"]), Q.X_FULL, "full bundle: no quote")
	Support.cleanup(PREFIX + "once")


static func run_swap_and_gone(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "swap")
	var a := _bundle(f, &"arrows", 5)
	var b := _bundle(f, &"arrows", 5)
	var g := Q.new(_host(f))
	var qa := g.quote(a.uid)
	t.eq(int(g.quote(b.uid)["cost"]), int(qa["cost"]), "two same bundles quote the same")
	var before: Dictionary = f.meta.to_dict()
	t.eq(String(g.confirm(b.uid, qa["ticket"], "x")["why"]), Q.X_OTHER, "A ticket on B refused")
	t.eq(f.meta.to_dict(), before, "refused: save untouched")
	f.meta.warehouse.remove(a.uid)
	t.eq(String(g.confirm(a.uid, qa["ticket"], "x")["why"]), Q.X_GONE, "bundle gone: refused")
	t.eq(f.meta.funds, 1000, "no pay")
	var qb := g.quote(b.uid)
	t.check(bool(g.confirm(b.uid, qb["ticket"], "x")["ok"]), "refusal did not burn req id")
	t.eq(int(g.quote(12345)["cost"]), 0, "unknown uid: no quote")
	Support.cleanup(PREFIX + "swap")


static func run_stale_left_and_price(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "stale")
	var a := _bundle(f, &"arrows", 10)
	var g := Q.new(_host(f))
	var q := g.quote(a.uid)
	a.state[WearProfile.CHARGES_KEY] = 4
	var r := g.confirm(a.uid, q["ticket"], "s1")
	t.eq(String(r["why"]), Q.X_STALE, "charges changed after quote: stale")
	t.eq(f.meta.funds, 1000, "stale: no pay")
	t.eq(a.charges(), 4, "stale: arrows untouched")
	t.check(bool(r["fresh"]["ok"]) and int(r["fresh"]["cost"]) == Fletching.cost_of(f.market(), a), "fresh quote given")
	var rules := f.market().duplicate() as MarketRules
	rules.price_mult = f.market().price_mult * 2.0
	var q2: Dictionary = r["fresh"]
	f.market_rules = rules
	var r2 := g.confirm(a.uid, q2["ticket"], "s2")
	t.eq(String(r2["why"]), Q.X_STALE, "unit price changed: stale")
	t.eq(f.meta.funds, 1000, "price change: no pay")
	var q3: Dictionary = r2["fresh"]
	t.check(int(q3["ticket"]["unit"]) > int(q2["ticket"]["unit"]), "fresh quote has new unit price")
	var r3 := g.confirm(a.uid, q3["ticket"], "s3")
	t.check(bool(r3["ok"]) and int(r3["paid"]) == int(q3["cost"]), "pay at new price once")
	Support.cleanup(PREFIX + "stale")


static func run_funds_after_quote(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "funds")
	var a := _bundle(f, &"arrows", 0)
	var g := Q.new(_host(f))
	var q := g.quote(a.uid)
	var cost := int(q["cost"])
	f.meta.funds = cost - 1
	var r := g.confirm(a.uid, q["ticket"], "f1")
	t.eq(String(r["why"]), Q.X_FUNDS, "spent after quote: short of funds")
	t.eq(f.meta.funds, cost - 1, "no pay")
	t.eq(a.charges(), 0, "no arrows")
	f.meta.funds = cost + 7
	var r2 := g.confirm(a.uid, q["ticket"], "f1")
	t.check(bool(r2["ok"]) and int(r2["paid"]) == cost, "earned again: same ticket + req goes through")
	t.eq(f.meta.funds, 7, "paid once")
	var low := _bundle(f, &"arrows", 0)
	f.meta.funds = 0
	var ql := g.quote(low.uid)
	t.check(bool(ql["ok"]) and not bool(ql["enough"]), "quote still shown when short, marked not enough")
	Support.cleanup(PREFIX + "funds")


static func run_keys_off_and_reopen(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "keys")
	var a := _bundle(f, &"arrows", 3)
	var on := _host(f)
	var g := Q.new(on)
	var q := g.quote(a.uid)
	var off := Q.new(_host(f, {K.FLETCHING: false}))
	t.eq(String(off.quote(a.uid)["why"]), H.PREFIX + K.WHY_OFF, "fletching off: no quote")
	var before: Dictionary = f.meta.to_dict()
	t.eq(String(off.confirm(a.uid, q["ticket"], "k1")["why"]), H.PREFIX + K.WHY_OFF, "fletching off: confirm refused")
	t.eq(f.meta.to_dict(), before, "off: save untouched")
	var r := g.confirm(a.uid, q["ticket"], "k1")
	t.check(bool(r["ok"]), "reopened: old ticket still matches, pays once")
	var smithy_off := Q.new(_host(f, {K.SMITHY: false}))
	var b := _bundle(f, &"arrows", 3)
	var qb := smithy_off.quote(b.uid)
	t.check(bool(smithy_off.confirm(b.uid, qb["ticket"], "k2")["ok"]), "smithy key off: fletching still works")
	for id in [&"iron_ore", &"iron_ore", &"hardwood_plank"]:
		var m := ItemInstance.create(f.items.get_def(id), 0)
		m.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(m, true)
	var fl := _host(f, {K.FLETCHING: false})
	t.eq(fl.forge(&"smith_shortsword"), "", "fletching off: forge still works")
	t.check(f.meta.warehouse.items().any(func(i) -> bool: return (i as ItemInstance).def.id == &"shortsword"), "sword made")
	f.meta.commissions.gated = true     # 原资格：门槛开着、没办成铁匠铺 = 设施没开
	f.meta.commissions.grants.erase("smithy")
	var c2 := _bundle(f, &"arrows", 3)
	var q0 := g.quote(c2.uid)
	t.check(not bool(q0["ok"]) and String(q0["why"]).begins_with(H.PREFIX), "smithy facility closed: refused by original rule")
	Support.cleanup(PREFIX + "keys")


static func run_save_round_trip(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "save")
	var a := _bundle(f, &"arrows", 2)
	var g := Q.new(_host(f))
	var q := g.quote(a.uid)
	t.check(f.save_meta(), "saved")
	var tick: Dictionary = JSON.parse_string(JSON.stringify(q["ticket"]))
	f.meta = MetaSave.read(c.items, f.meta_path, f.meta_rules)
	var r := g.confirm(a.uid, tick, "v1")
	t.check(bool(r["ok"]) and int(r["paid"]) == int(q["cost"]), "round 1: reloaded save + JSON ticket pays once")
	t.check(f.save_meta(), "saved again")
	var g2 := Q.new(_host(f))
	g2.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	f.meta = MetaSave.read(c.items, f.meta_path, f.meta_rules)
	var funds := f.meta.funds
	var again := g2.confirm(a.uid, tick, "v1")
	t.check(bool(again["ok"]) and bool(again["replay"]) and int(again["paid"]) == int(q["cost"]), "round 2: receipt replays")
	t.eq(f.meta.funds, funds, "round 2: no second pay")
	t.eq(f.meta.warehouse.get_item(a.uid).charges(), a.def.wear.max_charges, "round 2: bundle still full")
	t.eq(String(g2.confirm(a.uid, {"uid": a.uid}, "v1")["why"]), Q.X_REQ, "same req, other ticket: refused")
	Support.cleanup(PREFIX + "save")


static func run_no_service(t: TestCase) -> void:
	var g := Q.new(H.new(null, K.snapshot()))
	t.eq(String(g.quote(1)["why"]), H.PREFIX + H.WHY_NO_SERVICE, "no service: no quote")
	t.eq(String(g.confirm(1, {"uid": 1}, "n")["why"]), H.PREFIX + H.WHY_NO_SERVICE, "no service: refused")
