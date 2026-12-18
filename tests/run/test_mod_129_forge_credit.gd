## MOD-129：锻造成功与配方委托记账（真 GameFlow、真配方 smith_shortsword、真委托 society_copy_recipe「照抄也要做得出」）。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const HB := preload("res://core/run/mod_129/mod129_forge_host.gd")
const C := preload("res://core/run/mod_129/mod129_forge_credit.gd")
const Q104 := preload("res://core/run/mod_104/mod104_forge_quote.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod129_"
const SWORD := &"smith_shortsword"
const HAMMER := &"smith_warhammer"
const CID := "society_copy_recipe"


static func _flow(c: TestSupport.Content, tag: String, pick: StringName = SWORD) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 1000
	f.meta.facility_levels[Smithy.ID] = 1
	# 照 Commissions.take 写下的样子接下这单（选定配方 = pick）
	f.meta.commissions.entries[CID] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": [], "pick": String(pick),
		"times": 0, "seq": 1}
	return f


static func _mats(f: GameFlow, sets: int = 1) -> void:
	for i in sets:
		for id in [&"iron_ore", &"iron_ore", &"hardwood_plank", &"oak_log"]:
			var inst := ItemInstance.create(f.items.get_def(id), 0)
			inst.uid = f.meta.allocate_uid()
			f.meta.warehouse.try_add(inst, true)


static func _c(f: GameFlow, cfg: Dictionary = {}) -> Mod129ForgeCredit:
	return C.new(HB.new(f, K.snapshot(cfg)))


static func _entry(f: GameFlow) -> Dictionary:
	return f.meta.commissions.entry(StringName(CID))


static func run_same_as_original(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var raw := _flow(c, "raw")
	_mats(raw)
	t.eq(raw.forge(SWORD), "", "original forge")
	var a := _entry(raw).duplicate(true)
	ItemInstance.reset_uid_counter()
	var f := _flow(c, "same")
	_mats(f)
	var g := _c(f)
	var p := g.preview(SWORD)
	t.eq(C.due(f.meta, SWORD, 999).size(), 1, "due: the taken forge commission matches this recipe")
	t.eq(C.due(f.meta, HAMMER, 999).size(), 0, "due: another recipe does not match")
	var r := g.confirm(p["ticket"], "s1")
	t.check(bool(r["ok"]) and bool(r["saved"]) and bool(r["credit_on"]), "forged and credited")
	t.eq(r["credit_rows"], [{"id": CID, "stage": 0, "times": 0, "key": "forge:%d" % int(r["made"])}], "one row: same source key as original")
	t.eq(_entry(f), a, "commission entry = original GameFlow.forge result")
	t.eq(String(_entry(f)["state"]), CommissionBook.READY, "ready, waits for the player to claim")
	t.eq(f.meta.funds, 960, "only the forge fee (no auto reward)")
	Support.cleanup(PREFIX + "raw")
	Support.cleanup(PREFIX + "same")


static func run_other_recipe_and_two(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "other")
	_mats(f, 3)
	var g := _c(f)
	var rh := g.confirm(g.preview(HAMMER)["ticket"], "h1")
	t.check(bool(rh["ok"]) and (rh["credit_rows"] as Array).is_empty(), "non-target recipe: forged, nothing credited")
	t.eq(int(_entry(f)["progress"]), 0, "progress untouched")
	var r1 := g.confirm(g.preview(SWORD)["ticket"], "s1")
	t.check(bool(r1["ok"]) and bool(r1["credit"][0]["ok"]), "target recipe: credited")
	var r2 := g.confirm(g.preview(SWORD)["ticket"], "s2")
	t.check(bool(r2["ok"]) and (r2["credit_rows"] as Array).is_empty(), "second sword: commission already ready, not credited again")
	t.eq((_entry(f)["keys"] as Array).size(), 1, "one source key")
	var swords := f.meta.warehouse.items().filter(func(i) -> bool: return (i as ItemInstance).def.id == &"shortsword").size()
	t.eq(swords, 2, "two swords made")
	Support.cleanup(PREFIX + "other")


static func run_commissions_off(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "off")
	_mats(f, 2)
	var off := _c(f, {K.COMMISSIONS: false})
	var before := _entry(f).duplicate(true)
	var r := off.confirm(off.preview(SWORD)["ticket"], "o1")
	t.check(bool(r["ok"]) and not bool(r["credit_on"]), "commissions off: forge still succeeds")
	t.eq(_entry(f), before, "progress kept, nothing credited")
	var on := _c(f)
	var r2 := on.confirm(on.preview(SWORD)["ticket"], "o2")
	t.check(bool(r2["ok"]) and bool(r2["credit"][0]["ok"]), "reopened: the next forge credits")
	t.check(not (_entry(f)["keys"] as Array).any(func(k) -> bool: return String(k).ends_with("forge:%d" % int(r["made"]))),
		"the sword made while off is never back-filled")
	Support.cleanup(PREFIX + "off")


static func run_fail_retry_and_unsaved(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "retry")
	var g := _c(f)
	t.eq(String(g.preview(SWORD)["why"]), UiText.t("smithy.missing"), "no materials: original refusal")
	t.eq(int(_entry(f)["progress"]), 0, "refusal: no credit")
	_mats(f)
	var p := g.preview(SWORD)
	f.newer_slot = 1     # 已造未写
	var r := g.confirm(p["ticket"], "u1")
	t.check(bool(r["ok"]) and not bool(r["saved"]), "forged and credited in memory, save failed reported")
	t.eq(String(_entry(f)["state"]), CommissionBook.READY, "credited once in memory")
	f.newer_slot = 0
	var again := g.confirm(p["ticket"], "u1")
	t.check(bool(again["replay"]) and bool(again["saved"]) and int(again["made"]) == int(r["made"]), "retry: same product, saved now")
	t.eq((_entry(f)["keys"] as Array).size(), 1, "no second credit")
	t.eq(f.meta.warehouse.items().filter(func(i) -> bool: return (i as ItemInstance).def.id == &"shortsword").size(), 1, "no second sword")
	var back := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	t.check(back != null and String(back.commissions.entry(StringName(CID))["state"]) == CommissionBook.READY, "saved file has the credit")
	Support.cleanup(PREFIX + "retry")


static func run_restore_replay(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "restore")
	_mats(f)
	var g := _c(f)
	var p := g.preview(SWORD)
	var tick: Dictionary = JSON.parse_string(JSON.stringify(p["ticket"]))
	var r := g.confirm(tick, "v1")
	t.check(bool(r["ok"]), "forged")
	var g2 := _c(f)
	g2.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	f.meta = MetaSave.read(c.items, f.meta_path, f.meta_rules)
	g2.host.flow.meta = f.meta
	var funds := f.meta.funds
	var again := g2.confirm(tick, "v1")
	t.check(bool(again["replay"]) and int(again["made"]) == int(r["made"]), "restored: replay")
	t.eq(f.meta.funds, funds, "no second fee")
	t.eq((f.meta.commissions.entry(StringName(CID))["keys"] as Array).size(), 1, "no second credit after restore")
	t.eq(String(g2.confirm({"recipe": "x"}, "v1")["why"]), Q104.X_REQ, "same req, other ticket: refused")
	Support.cleanup(PREFIX + "restore")
