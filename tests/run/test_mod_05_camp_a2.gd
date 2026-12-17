## MOD-05 A2：候选宿主接真实服务（GameFlow / Market / Fletching / Nursery / Canteen / Commissions / TechService）与替身对照。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const R := preload("res://core/meta/mod_05/mod05_camp_rules.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Support := preload("res://tests/run/flow_support.gd")
const G342 := preload("res://tests/meta/test_growers_342b3.gd")
const C355 := preload("res://tests/meta/test_canteen_355.gd")
const PREFIX := "mod05_a2"


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.meta.funds = 100000
	f.meta.facility_levels[Market.ID] = 1
	return f


static func _new(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	return inst


static func run_market_off(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var a := _flow(c, "a")
	var b := _flow(c, "b")
	var host := H.new(b, K.snapshot({K.MARKET: false}))
	t.check(b.facility_open(&"market"), "market facility open by original rules")
	var st := Market.stall(&"remedy")
	var id := Market.catalogue(a.market(), a.items, st, 1)[0]
	var before: Dictionary = b.meta.to_dict()
	t.eq(a.buy_listed(&"remedy", id), "", "raw flow buys")
	t.eq(host.buy_listed(&"remedy", id), H.PREFIX + K.WHY_OFF, "host refuses buy")
	t.eq(b.meta.to_dict(), before, "refused buy: save untouched")
	t.eq(host.sell_item(12345), -1, "sell refused")
	var def := a.items.get_def(id)
	t.eq(host.price_of(def), Market.price_of(a.market(), def), "read-only estimate with market off")
	var paid := LoadoutDef.new()     # 收费预设替身：清单里放这件货
	paid.tier = LoadoutDef.TIER_PAID
	paid.items = [id] as Array[StringName]
	t.eq(host.preset_price(paid), a.preset_price(paid), "preset price with market off")
	t.eq(host.preset_price(paid), Market.price_of(a.market(), def), "preset = listed price")
	t.check(host.preset_price(paid) > 0, "preset price > 0")
	var bundle := _new(b, &"arrows")
	bundle.state[WearProfile.CHARGES_KEY] = 10
	b.meta.warehouse.try_add(bundle, true)
	var q: Dictionary = host.arrow_quote(bundle.uid)
	t.check(q["ok"] and int(q["cost"]) == Fletching.cost_of(a.market(), bundle) and int(q["cost"]) > 0, "arrow quote with market off")
	t.eq(host.refill_arrows(bundle.uid), "", "refill not tied to market")
	t.eq(bundle.charges(), bundle.def.wear.max_charges, "bundle full")
	var seed_b := b.meta.market_seed
	var seed_a := a.meta.market_seed
	a.after_run_market()
	t.check(not host.after_run_market(), "free restock skipped")
	t.eq(b.meta.market_seed, seed_b, "no draw on market stream")
	t.eq(a.meta.market_seed, seed_a + 1, "raw restock draws once")
	t.eq(host.refresh_market(), H.PREFIX + K.WHY_NEEDS + K.MARKET, "paid barter refused via dep")
	Support.cleanup(PREFIX + "a")
	Support.cleanup(PREFIX + "b")


static func run_default_matches_raw(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var a := _flow(c, "a")
	ItemInstance.reset_uid_counter()
	var b := _flow(c, "b")
	var host := H.new(b, K.snapshot())
	var st := Market.stall(&"remedy")
	var id := Market.catalogue(a.market(), a.items, st, 1)[0]
	t.eq(host.buy_listed(&"remedy", id), a.buy_listed(&"remedy", id), "same buy result")
	a.after_run_market()
	t.check(host.after_run_market(), "default restock runs")
	var da: Dictionary = a.meta.to_dict()
	var db: Dictionary = b.meta.to_dict()
	t.eq(db["funds"], da["funds"], "same funds")
	t.eq(db["market_stock"], da["market_stock"], "same stock after restock")
	t.eq(db["market_seed"], da["market_seed"], "same market seed")
	Support.cleanup(PREFIX + "a")
	Support.cleanup(PREFIX + "b")


static func run_eat_off(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "eat")
	C355._open(f)
	t.check(f.canteen_open(), "canteen open")
	var bean := _new(f, &"black_bean")
	t.check(f.meta.canteen.pot.try_add(bean, true), "something in the pot")
	f.meta.canteen.last = {"probe": 1}
	var pot_before := f.meta.canteen.pot.item_count()
	var off := H.new(f, K.snapshot({K.CANTEEN_EAT: false}))
	var o: Dictionary = off.depart_meal(true)
	t.check(not o["meal"], "eat off: no meal into run")
	t.eq(f.meta.canteen.pot.item_count(), pot_before, "eat off: pot kept")
	t.eq(f.meta.canteen.last, {"probe": 1}, "eat off: last plan kept")
	var on := H.new(f, K.snapshot())
	var h: Dictionary = on.depart_meal(false)
	t.eq(h["ops"], ["clear_last"], "chose hungry: original behaviour")
	t.eq(f.meta.canteen.last, {}, "hungry clears last (original)")
	t.eq(f.meta.canteen.pot.item_count(), pot_before, "hungry keeps pot (original)")
	var e: Dictionary = on.depart_meal(true)
	t.check(e["meal"], "ate")
	t.eq(f.meta.canteen.pot.item_count(), 0, "ate: pot cleared")
	t.check(not f.meta.canteen.eaten, "ate: eaten flag reset")
	Support.cleanup(PREFIX + "eat")


static func run_nursery_off(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "nur")
	G342._open(f)
	C355._open(f)
	var on := H.new(f, K.snapshot())
	var off := H.new(f, K.snapshot({K.NURSERY: false}))
	var bean := _new(f, &"black_bean")
	f.meta.warehouse.try_add(bean, true)
	t.eq(off.sow_crop(0, &"black_bean"), H.PREFIX + K.WHY_OFF, "sow refused when off")
	t.check(f.meta.warehouse.has_item(bean.uid), "seed kept")
	t.eq(on.sow_crop(0, &"black_bean"), "", "sow when on")
	var before: Dictionary = f.meta.nursery.to_dict()
	t.check(not off.nursery_advance("r1"), "advance skipped")
	t.eq(f.meta.nursery.to_dict(), before, "crop age not advanced")
	t.check(on.nursery_advance("r1"), "advance when on")
	t.check(f.meta.nursery.to_dict() != before, "crop grew one step")
	t.check(not on.nursery_advance("r1"), "same run never advances twice")
	t.eq(off.harvest_crop(0)["why"], H.PREFIX + K.WHY_OFF, "harvest refused when off")
	Support.cleanup(PREFIX + "nur")


static func run_commissions_off(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "com")
	G342._open(f)
	var grants: Dictionary = f.meta.commissions.grants.duplicate(true)
	var off := H.new(f, K.snapshot({K.COMMISSIONS: false}))
	var before: Dictionary = f.meta.to_dict()
	t.check(not off.sync_commissions(), "no auto take / first fill")
	t.check(not off.board_refresh(), "no deadline refresh")
	t.eq(off.take_commission(&"growers_first_bed"), H.PREFIX + K.WHY_OFF, "no new take")
	t.eq(f.meta.to_dict(), before, "nothing written")
	t.eq(f.meta.commissions.grants, grants, "grants kept")
	t.check(off.ask("nursery.sow")["ok"], "granted nursery still usable")
	var nope: Dictionary = off.claim_commission(&"not_a_taken_one")
	t.eq(nope["why"], H.PREFIX + R.WHY_NOT_TAKEN, "only taken vouchers settle")
	var taken: Array = f.meta.commissions.taken()
	if not taken.is_empty():
		off.claim_commission(taken[0])
		t.check(off.log_rows[-1]["ok"], "taken voucher passes the rule")
	else:
		t.skip("no taken commission after opening growers")
	Support.cleanup(PREFIX + "com")


## #1797 同源：营地键全关时结算一局正式探索，到来照常发生，和规则表 after_run 一致；空跑只因宿主前提不到来
static func run_arrive_all_keys_off(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var cfg := {}
	for key in K.keys():
		cfg[key] = false
	var snap: Dictionary = K.snapshot(cfg)
	var f := _flow(c, "arr")
	t.check(f.meta.commissions.arrived.is_empty(), "nobody arrived yet")
	var idle := f.begin_direct(c.chapter, 41)
	idle.fail(&"time_out")
	f._settle_run()
	var idle_row: Dictionary = R.after_run(snap, {"formal": f.formal_run()}).filter(func(r): return r["action"] == "commission.arrive")[0]
	t.eq(idle_row["why"], "host", "idle run: rules say host")
	t.check(f.meta.commissions.arrived.is_empty(), "idle run: no arrival")
	f.result = null
	f._settled = false
	var s2 := f.begin_direct(c.chapter, 42)
	if s2.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(s2.map.entry_ids[0])
	var moves := s2.travel.available_moves()
	t.check(not moves.is_empty() and s2.travel.step_to(moves[0]), "stepped")
	s2.fail(&"time_out")
	f._settle_run()
	t.check(f.formal_run(), "formal run")
	var row: Dictionary = R.after_run(snap, {"formal": f.formal_run()}).filter(func(r): return r["action"] == "commission.arrive")[0]
	t.check(row["run"], "rules: arrive runs with every key off")
	t.check(not f.last_arrived.is_empty(), "host: someone arrived")
	t.eq(f.last_arrived.size(), f.meta.commissions.arrived.size(), "arrival recorded in the book")
	var book: Dictionary = f.meta.commissions.arrived.duplicate()
	f._settled = false
	f._settle_run()
	t.eq(f.meta.commissions.arrived, book, "duplicate settle: no second arrival")
	Support.cleanup(PREFIX + "arr")


static func run_tech(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "tech")
	f.meta.tech_levels["board_cols"] = 1
	var on := H.new(f, K.snapshot())
	on.derive_effects()
	var cols := f.meta.board_bonus.x
	t.check(cols > 0, "learned effect applies")
	var one := H.new(f, K.snapshot({K.TECH_EFFECTS_OFF: ["board_cols"]}))
	one.derive_effects()
	t.eq(f.meta.board_bonus.x, 0, "single effect off")
	t.eq(int(f.meta.tech_levels["board_cols"]), 1, "level kept")
	on.derive_effects()
	t.eq(f.meta.board_bonus.x, cols, "back on: same effect")
	var stop := H.new(f, K.snapshot({K.TECH_RESEARCH: false}))
	var levels: Dictionary = f.meta.tech_levels.duplicate()
	t.check(not stop.upgrade_tech(&"board_cols"), "research off: no upgrade")
	t.eq(f.meta.tech_levels, levels, "levels untouched")
	t.eq(stop.tech_level(&"board_cols"), 1, "learned kept")
	stop.derive_effects()
	t.eq(f.meta.board_bonus.x, cols, "research off keeps learned effects")
	Support.cleanup(PREFIX + "tech")


static func run_missing_service(t: TestCase) -> void:
	var host := H.new(null, K.snapshot())
	t.eq(host.buy_listed(&"remedy", &"x"), H.PREFIX + H.WHY_NO_SERVICE, "no service: refuse")
	t.eq(host.forge(&"x"), H.PREFIX + H.WHY_NO_SERVICE, "no service: forge refused")
	t.eq(host.price_of(null), 0, "no service: estimate 0")
	t.check(not host.after_run_market(), "no service: settle skipped")
	t.eq(host.depart_meal(true)["ops"], ["clear_pot"], "plan still answers (canteen closed)")


static func run_snapshot_round_trip(t: TestCase) -> void:
	var s: Dictionary = K.snapshot({K.MARKET: false, K.TECH_EFFECTS_OFF: ["a"], "camp.x": 1}, {"meal": false})
	var back: Variant = JSON.parse_string(JSON.stringify(s))
	t.check(back is Dictionary, "json")
	var again: Variant = JSON.parse_string(JSON.stringify(back))
	for action in R.ACTIONS:
		t.eq(R.allow(again, action, {"taken": true}), R.allow(s, action, {"taken": true}), "same after two save/load: " + action)
	t.eq(R.levels_for_effects(again, {"a": 2}), {"a": 0}, "tech off list survives")
