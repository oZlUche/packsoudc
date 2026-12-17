## MOD-05 A1：营地开关键表、快照与动作规则（纯函数）。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const R := preload("res://core/meta/mod_05/mod05_camp_rules.gd")


static func run_snapshot_defaults(t: TestCase) -> void:
	var s: Dictionary = K.snapshot()
	t.eq(s["version"], 1, "version")
	for key in K.keys():
		t.check(K.on(s, key), "default on: " + key)
		t.eq(s["keys"][key]["source"], K.SRC_DEFAULT, "source default: " + key)
	t.eq(K.keys().size(), 11, "11 keys")
	t.check(K.on(s, "camp.not_mine"), "unregistered key stays baseline")


static func run_snapshot_cfg_and_legacy(t: TestCase) -> void:
	var cfg := {K.MARKET: false, K.NURSERY: "no", "camp.future": true}
	var before := cfg.duplicate(true)
	var s: Dictionary = K.snapshot(cfg, {"meal": false, "commission": false})
	t.eq(cfg, before, "cfg untouched")
	t.check(not K.on(s, K.MARKET), "market off")
	t.eq(K.why(s, K.MARKET), K.WHY_OFF, "market why off")
	t.check(not K.on(s, K.BARTER), "barter needs market")
	t.eq(K.why(s, K.BARTER), K.WHY_NEEDS + K.MARKET, "barter why needs")
	t.check(K.on(s, K.NURSERY), "bad value -> default")
	t.eq(s["keys"][K.NURSERY]["note"], K.WHY_BAD, "bad value noted")
	t.check(not K.on(s, K.CANTEEN_EAT), "legacy meal off -> eat off")
	t.eq(s["keys"][K.CANTEEN_EAT]["source"], K.SRC_LEGACY, "legacy source")
	t.eq(K.why(s, K.COMMISSIONS), K.WHY_LEGACY_OFF, "legacy commission off")
	t.eq(s["unknown"], {"camp.future": true}, "unknown kept")
	var s2: Dictionary = K.snapshot({K.CANTEEN_EAT: true}, {"meal": false})
	t.check(K.on(s2, K.CANTEEN_EAT), "independent key wins over legacy")
	t.eq(s2["keys"][K.CANTEEN_EAT]["source"], K.SRC_CFG, "cfg source")
	var s3: Dictionary = K.snapshot({K.BARTER: true, K.MARKET: false})
	t.check(not K.on(s3, K.BARTER), "dep off never opened by own key")
	var s4: Dictionary = K.snapshot({K.TECH_EFFECTS_OFF: ["b", "a", "a", 3, ""]})
	t.eq(s4["tech_effects_off"], ["a", "b"], "tech off list cleaned")


static func run_market_off(t: TestCase) -> void:
	var s: Dictionary = K.snapshot({K.MARKET: false})
	t.check(R.allow(s, "estimate.price")["ok"], "estimate always")
	t.check(R.allow(s, "preset.price")["ok"], "preset price with market off")
	t.check(R.allow(s, "fletch.quote")["ok"], "arrow quote with market off")
	t.check(R.allow(s, "fletch.refill")["ok"], "arrow refill not tied to market")
	var buy: Dictionary = R.allow(s, "market.buy")
	t.check(not buy["ok"], "buy refused")
	t.eq(buy["effect"], R.OFF_REFUSE, "buy refuse")
	t.eq(buy["why"], K.WHY_OFF, "buy why")
	t.check(not R.allow(s, "market.sell")["ok"], "sell refused")
	t.eq(R.allow(s, "barter.after_run")["effect"], R.OFF_SKIP, "free restock skipped (no draw)")
	var f: Dictionary = R.facility(s, "market", {"gated": false})
	t.check(not f["open"], "market page closed")


static func run_phases_and_facility(t: TestCase) -> void:
	var s: Dictionary = K.snapshot()
	t.eq(R.allow(s, "alchemy.preview")["phase"], R.PREVIEW, "preview phase")
	t.eq(R.allow(s, "alchemy.dissolve")["phase"], R.CONSUME, "consume phase")
	t.eq(R.allow(s, "nursery.advance")["phase"], R.SETTLE, "settle phase")
	var closed: Dictionary = R.allow(s, "smithy.forge", {"facility_open": false})
	t.check(not closed["ok"], "on but facility closed -> refused")
	t.eq(closed["why"], R.WHY_FACILITY, "facility why")
	t.check(not R.allow(s, "nope")["ok"], "unknown action refused")
	# 委托专属设施：未授权不跳级；关委托不抹授权
	var off: Dictionary = K.snapshot({K.COMMISSIONS: false})
	t.check(not R.facility(off, "nursery", {"feature": true, "visible": true, "granted": false})["open"], "no skip")
	t.check(R.facility(off, "nursery", {"feature": true, "visible": true, "granted": true})["open"], "grant kept")
	t.check(not R.facility(off, "smithy", {"gated": true, "granted": false})["open"], "gated stays closed")
	t.check(R.facility(off, "smithy", {"gated": true, "granted": true})["open"], "granted smithy open")
	var tech_off: Dictionary = K.snapshot({K.TECH_RESEARCH: false, K.FLETCHING: false, K.CANTEEN_EAT: false})
	t.check(R.facility(tech_off, "tech", {})["open"], "tech page open while research off")
	t.check(R.facility(tech_off, "smithy", {})["open"], "smithy open while fletching off")
	t.check(R.facility(tech_off, "canteen", {"feature": true, "visible": true, "granted": true})["open"], "canteen open while eat off")
	t.check(R.allow(tech_off, "tech.view")["ok"], "learned techs visible")
	t.check(not R.allow(tech_off, "tech.submit")["ok"], "research refused")


static func run_depart_meal(t: TestCase) -> void:
	var on: Dictionary = K.snapshot()
	var base := {"canteen_open": true, "tutorial": false, "has_meal": true, "cells_mode": true}
	t.eq(R.depart_meal(on, base)["ops"], ["load_cells", "record_eaten", "clear_pot"], "ate")
	var hungry := base.duplicate()
	hungry["has_meal"] = false
	var h: Dictionary = R.depart_meal(on, hungry)
	t.eq(h["ops"], ["clear_last"], "chose hungry: original clears last")
	t.check(not h["meal"], "no meal")
	var tut := base.duplicate()
	tut["tutorial"] = true
	t.eq(R.depart_meal(on, tut)["ops"], ["load_cells", "clear_pot"], "tutorial: no record")
	var off: Dictionary = K.snapshot({K.CANTEEN_EAT: false})
	var o: Dictionary = R.depart_meal(off, base)
	t.eq(o["ops"], [], "eat off: pot and last untouched")
	t.check(not o["meal"], "eat off: no meal into run")


static func run_after_run(t: TestCase) -> void:
	var facts := {"formal": true, "visible": true, "nursery_open": true}
	var all := R.after_run(K.snapshot(), facts)
	t.eq(all.map(func(r): return r["action"]), R.AFTER_RUN, "original order")
	t.check(all.all(func(r): return r["run"]), "all run by default")
	var off := R.after_run(K.snapshot({K.COMMISSIONS: false, K.NURSERY: false}), facts)
	var ran := off.filter(func(r): return r["run"]).map(func(r): return r["action"])
	t.eq(ran, ["commission.arrive", "barter.after_run"], "commission + nursery steps skipped; arrival is a story fact")
	var casual := R.after_run(K.snapshot(), {"formal": false, "visible": false, "nursery_open": true})
	t.eq(casual.filter(func(r): return r["run"]).map(func(r): return r["action"]), ["commission.merge", "barter.after_run"], "host conditions kept")


## 到来和宿主对齐：GameFlow._settle_run 正式局一律到来，不看任何营地键；规则表也只认宿主前提
static func run_arrive_host_only(t: TestCase) -> void:
	var cfg := {}
	for key in K.keys():
		cfg[key] = false
	var snaps := {"default": K.snapshot(), "commissions_off": K.snapshot({K.COMMISSIONS: false}),
		"legacy_off": K.snapshot({}, {"commission": false}), "all_off": K.snapshot(cfg)}
	t.eq(R.ACTIONS["commission.arrive"]["key"], "", "arrive not tied to a camp key")
	for name in snaps:
		var snap: Dictionary = snaps[name]
		var a: Dictionary = R.allow(snap, "commission.arrive")
		t.check(a["ok"], "arrive allowed: " + String(name))
		var formal := R.after_run(snap, {"formal": true, "visible": false, "nursery_open": false})
		var row: Dictionary = formal.filter(func(r): return r["action"] == "commission.arrive")[0]
		t.check(row["run"], "formal run arrives: " + String(name))
		var casual := R.after_run(snap, {"formal": false, "visible": true, "nursery_open": true})
		var c_row: Dictionary = casual.filter(func(r): return r["action"] == "commission.arrive")[0]
		t.eq(c_row, {"action": "commission.arrive", "run": false, "why": "host"}, "casual: only host stops it: " + String(name))


static func run_commissions_off(t: TestCase) -> void:
	var s: Dictionary = K.snapshot({K.COMMISSIONS: false})
	t.check(not R.allow(s, "commission.take")["ok"], "no new take")
	t.eq(R.allow(s, "commission.sync")["effect"], R.OFF_SKIP, "no new letters")
	t.eq(R.allow(s, "commission.board")["effect"], R.OFF_SKIP, "no deadline refresh")
	t.check(R.allow(s, "commission.claim", {"taken": true})["ok"], "old voucher settles")
	t.check(R.allow(s, "commission.report", {"taken": true})["ok"], "old report ok")
	t.eq(R.allow(s, "commission.report", {"taken": false})["why"], R.WHY_NOT_TAKEN, "only taken ones")


static func run_tech_effects(t: TestCase) -> void:
	var levels := {"a": 2, "b": 1}
	var one: Dictionary = K.snapshot({K.TECH_EFFECTS_OFF: ["b"]})
	t.eq(R.levels_for_effects(one, levels), {"a": 2, "b": 0}, "single effect off")
	t.eq(levels, {"a": 2, "b": 1}, "levels kept")
	t.eq(R.levels_for_effects(K.snapshot({K.TECH_EFFECTS: false}), levels), {"a": 0, "b": 0}, "all effects off")
	t.eq(R.levels_for_effects(K.snapshot(), levels), levels, "default unchanged")


static func run_entry_points(t: TestCase) -> void:
	var rows := R.entry_points()
	t.eq(rows.size(), R.ACTIONS.size(), "every action listed")
	for r in rows:
		t.check(String(r["check"]) != "", "check location: " + String(r["action"]))
		if r["phase"] == R.CONSUME:
			t.check(String(r["submit"]) != "", "consume has submit: " + String(r["action"]))
