## MOD-104：锻造用料与粉尘报价核对（真 GameFlow 仓库、真配方、真 Smithy / Alchemy）。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Q := preload("res://core/run/mod_104/mod104_forge_quote.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod104_"
const SWORD := &"smith_shortsword"     # 铁矿石 ×2、硬木板 ×1、工钱 40


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 1000
	f.meta.facility_levels[Smithy.ID] = 1
	return f


static func _add(f: GameFlow, id: StringName, q: int = 0) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	if q > 0:
		inst.set_quality(q)
	f.meta.warehouse.try_add(inst, true)
	return inst


static func _g(f: GameFlow, cfg: Dictionary = {}) -> Mod104ForgeQuote:
	return Q.new(H.new(f, K.snapshot(cfg)))


static func _count(f: GameFlow, id: StringName) -> int:
	return f.meta.warehouse.items().filter(func(i) -> bool: return (i as ItemInstance).def.id == id).size()


static func run_auto_and_manual(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "auto")
	var o1 := _add(f, &"iron_ore")
	var o2 := _add(f, &"iron_ore")
	var o3 := _add(f, &"iron_ore", 2)
	_add(f, &"hardwood_plank")
	var g := _g(f)
	var before: Dictionary = f.meta.to_dict()
	var p := g.preview(SWORD)
	t.check(bool(p["ok"]) and bool(p["auto"]), "auto preview ok")
	t.eq(f.meta.to_dict(), before, "preview is read-only")
	var want: Dictionary = Smithy.fill_picks(f.meta, SmithRecipeDef.find(f.smith_recipes, SWORD), {})
	t.eq(p["ticket"]["picks"], Q._picks(want), "auto = original fill_picks")
	t.eq(int(p["ticket"]["fee"]), 40, "fee 40")
	var r := g.confirm(p["ticket"], "a1")
	t.check(bool(r["ok"]) and bool(r["saved"]), "forged and saved")
	t.eq(r["removed"], Q._uids(p["ticket"]["picks"]), "exactly the quoted pieces left")
	t.eq(int(r["spent"]), 40, "paid fee once")
	t.eq(f.meta.funds, 960, "funds 960")
	var made := f.meta.warehouse.get_item(int(r["made"]))
	t.check(made != null and made.def.id == &"shortsword", "product in warehouse by uid")
	var again := g.confirm(p["ticket"], "a1")
	t.check(bool(again["ok"]) and bool(again["replay"]) and int(again["made"]) == int(r["made"]), "replay returns same product")
	t.eq(_count(f, &"shortsword"), 1, "replay made nothing new")
	t.eq(f.meta.funds, 960, "replay paid nothing")
	# 手选：点名用品质 2 的那块矿与剩下那块
	t.check(f.meta.warehouse.get_item(o1.uid) == null and f.meta.warehouse.get_item(o2.uid) == null, "auto took the two plain ores")
	t.check(f.meta.warehouse.get_item(o3.uid) != null, "auto skipped the pricier ore")
	_add(f, &"hardwood_plank")
	var left_ore := _add(f, &"iron_ore")
	_add(f, &"iron_ore")
	var pick := {"iron_ore": [o3.uid, left_ore.uid], "hardwood_plank": [f.meta.warehouse.items().filter(
		func(i) -> bool: return (i as ItemInstance).def.id == &"hardwood_plank")[0].uid]}
	var pm := g.preview(SWORD, {}, pick)
	t.check(bool(pm["ok"]) and not bool(pm["auto"]), "manual preview ok")
	var rm := g.confirm(pm["ticket"], "m1")
	t.check(bool(rm["ok"]), "manual forged")
	t.check(f.meta.warehouse.get_item(o3.uid) == null and f.meta.warehouse.get_item(left_ore.uid) == null, "picked ores gone")
	t.eq(_count(f, &"iron_ore"), 1, "unpicked ore kept")
	t.eq(f.meta.warehouse.get_item(int(rm["made"])).quality(), 2, "quality from the picked ore (original rule)")
	Support.cleanup(PREFIX + "auto")


static func run_replace_and_duplicate(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "swap")
	var o1 := _add(f, &"iron_ore")
	var o2 := _add(f, &"iron_ore")
	var pl := _add(f, &"hardwood_plank")
	var g := _g(f)
	t.eq(String(g.preview(SWORD, {}, {"iron_ore": [o1.uid, o1.uid], "hardwood_plank": [pl.uid]})["why"]), Q.X_PICKS, "same uid twice refused")
	t.eq(String(g.preview(SWORD, {}, {"iron_ore": [o1.uid, pl.uid], "hardwood_plank": [pl.uid]})["why"]), Q.X_PICKS, "one piece two lines refused")
	t.eq(String(g.preview(SWORD, {}, {"iron_ore": [o1.uid]})["why"]), Q.X_PICKS, "incomplete manual refused")
	var p := g.preview(SWORD)
	f.meta.warehouse.remove(o1.uid)
	var o3 := _add(f, &"iron_ore")     # 同名替换
	var before: Dictionary = f.meta.to_dict()
	t.eq(String(g.confirm(p["ticket"], "s1")["why"]), Q.X_GONE, "same-name replacement: refused, not swapped")
	t.eq(f.meta.to_dict(), before, "refused: save untouched")
	var p2 := g.preview(SWORD)
	o2.set_quality(1)
	t.eq(String(g.confirm(p2["ticket"], "s1")["why"]), Q.X_STALE, "picked piece changed quality: stale")
	var p3 := g.preview(SWORD)
	t.check(bool(g.confirm(p3["ticket"], "s1")["ok"]), "refusals did not burn req id")
	t.check(f.meta.warehouse.get_item(o3.uid) == null, "new ore used after re-quote")
	Support.cleanup(PREFIX + "swap")


static func run_dust(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "dust")
	_add(f, &"iron_ore")
	_add(f, &"hardwood_plank")
	f.meta.mark_forged(SWORD)
	f.meta.dust = 30
	var g := _g(f, {K.ALCHEMY: false})
	var p := g.preview(SWORD, {"iron_ore": 1})
	t.check(bool(p["ok"]), "alchemy off: dust still usable in forge")
	t.eq(int(p["ticket"]["dust_cost"]), 24, "one ore = 24 dust")
	f.meta.dust = 23
	var before: Dictionary = f.meta.to_dict()
	t.eq(String(g.confirm(p["ticket"], "d1")["why"]), UiText.t("smithy.no_dust"), "dust spent after quote: original refusal")
	t.eq(f.meta.to_dict(), before, "no dust: nothing moved")
	f.meta.dust = 30
	var r := g.confirm(p["ticket"], "d1")
	t.check(bool(r["ok"]) and int(r["dust_spent"]) == 24 and int(r["spent"]) == 40, "dust + fee paid together")
	t.eq(f.meta.dust, 6, "dust 6 left")
	t.eq(String(g.preview(SWORD, {"iron_ore": 3})["why"]), UiText.t("smithy.dust_no"), "over-fill dust refused by original rule")
	var p2 := g.preview(SWORD, {"iron_ore": 2, "hardwood_plank": 1})
	t.eq(String(p2["why"]), UiText.t("smithy.no_dust"), "not enough dust at preview")
	Support.cleanup(PREFIX + "dust")


static func run_full_and_write_fail(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "full")
	_add(f, &"iron_ore")
	_add(f, &"iron_ore")
	_add(f, &"hardwood_plank")
	var g := _g(f)
	var p := g.preview(SWORD)
	var fill: Array[ItemInstance] = []
	for i in 4000:
		var x := ItemInstance.create(f.items.get_def(&"shortsword"), 0)
		x.uid = f.meta.allocate_uid()
		if not f.meta.warehouse.try_add(x, true):
			break
		fill.append(x)
	var before: Dictionary = f.meta.to_dict()
	t.eq(String(g.confirm(p["ticket"], "w1")["why"]), UiText.t("smithy.full"), "warehouse full: original refusal")
	t.eq(f.meta.to_dict(), before, "full: nothing moved")
	for x in fill:
		f.meta.warehouse.remove(x.uid)
	f.newer_slot = 1     # 写盘失败（更新版本的存档只读）
	var r := g.confirm(p["ticket"], "w1")
	t.check(bool(r["ok"]) and not bool(r["saved"]), "forged in memory, save failed reported")
	f.newer_slot = 0
	var again := g.confirm(p["ticket"], "w1")
	t.check(bool(again["replay"]) and bool(again["saved"]) and int(again["made"]) == int(r["made"]), "retry only re-saves")
	t.eq(_count(f, &"shortsword"), 1, "still one sword")
	t.eq(f.meta.funds, 960, "paid once")
	var back := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	t.check(back != null and back.warehouse.get_item(int(r["made"])) != null, "saved file has the product")
	Support.cleanup(PREFIX + "full")


static func run_keys_and_facility(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "keys")
	_add(f, &"iron_ore")
	_add(f, &"iron_ore")
	_add(f, &"hardwood_plank")
	var on := _g(f)
	var p := on.preview(SWORD)
	var off := _g(f, {K.SMITHY: false})
	t.eq(String(off.preview(SWORD)["why"]), H.PREFIX + K.WHY_OFF, "smithy off: no preview")
	var before: Dictionary = f.meta.to_dict()
	t.eq(String(off.confirm(p["ticket"], "k1")["why"]), H.PREFIX + K.WHY_OFF, "smithy off: confirm refused")
	t.eq(f.meta.to_dict(), before, "off: untouched")
	var bundle := ItemInstance.create(f.items.get_def(&"arrows"), 0)
	bundle.uid = f.meta.allocate_uid()
	bundle.state[WearProfile.CHARGES_KEY] = 3
	f.meta.warehouse.try_add(bundle, true)
	t.eq(H.new(f, K.snapshot({K.SMITHY: false})).refill_arrows(bundle.uid), "", "smithy off: fletching still works")
	var funds := f.meta.funds
	var r := on.confirm(p["ticket"], "k1")
	t.check(bool(r["ok"]) and f.meta.funds == funds - 40, "reopened: forged once")
	_add(f, &"iron_ore")
	_add(f, &"iron_ore")
	_add(f, &"hardwood_plank")
	var p2 := on.preview(SWORD)
	f.meta.commissions.gated = true     # 原资格：铁匠铺没办成 = 设施没开
	f.meta.commissions.grants.erase("smithy")
	t.check(String(on.confirm(p2["ticket"], "k2")["why"]).begins_with(H.PREFIX), "facility closed: refused by original rule")
	t.eq(String(on.preview(&"nope")["why"]).begins_with(H.PREFIX), true, "facility closed: preview refused too")
	Support.cleanup(PREFIX + "keys")


static func run_funds_and_save_round_trip(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "save")
	_add(f, &"iron_ore")
	_add(f, &"iron_ore")
	_add(f, &"hardwood_plank")
	var g := _g(f)
	var p := g.preview(SWORD)
	f.meta.funds = 39
	t.eq(String(g.confirm(p["ticket"], "v1")["why"]), UiText.t("smithy.no_funds"), "spent after quote: original refusal")
	f.meta.funds = 100
	t.check(f.save_meta(), "saved")
	var tick: Dictionary = JSON.parse_string(JSON.stringify(p["ticket"]))
	f.meta = MetaSave.read(c.items, f.meta_path, f.meta_rules)
	var r := g.confirm(tick, "v1")
	t.check(bool(r["ok"]) and int(r["spent"]) == 40, "round 1: reloaded save + JSON ticket forges once")
	var g2 := _g(f)
	g2.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	f.meta = MetaSave.read(c.items, f.meta_path, f.meta_rules)
	var again := g2.confirm(tick, "v1")
	t.check(bool(again["ok"]) and bool(again["replay"]) and int(again["made"]) == int(r["made"]), "round 2: receipt replays")
	t.eq(_count(f, &"shortsword"), 1, "round 2: no second sword")
	t.eq(f.meta.funds, 60, "round 2: no second fee")
	t.eq(String(g2.confirm({"recipe": "x"}, "v1")["why"]), Q.X_REQ, "same req, other ticket: refused")
	Support.cleanup(PREFIX + "save")


static func run_no_service(t: TestCase) -> void:
	var g := Q.new(H.new(null, K.snapshot()))
	t.eq(String(g.preview(SWORD)["why"]), H.PREFIX + H.WHY_NO_SERVICE, "no service: no preview")
	t.eq(String(g.confirm({"recipe": "smith_shortsword"}, "n")["why"]), H.PREFIX + H.WHY_NO_SERVICE, "no service: refused")
