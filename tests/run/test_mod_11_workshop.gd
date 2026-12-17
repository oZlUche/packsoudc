## MOD-11 A1：加工开关解析（规则配置 / 开发覆盖 / 最终值 / 原因）与各入口资格（纯函数）。
extends RefCounted

const S := preload("res://core/meta/mod_11/mod11_workshop_switches.gd")
const R := preload("res://core/meta/mod_11/mod11_workshop_rules.gd")


static func _craft() -> Dictionary:
	return {"tiers": {"0": {"on": true}, "1": {"on": true}, "2": {"on": true}, "3": {"on": true}, "4": {"on": true}}}


static func run_real_rules_default(t: TestCase) -> void:
	var cfg: Dictionary = S.resolve(ItemAffixes.rules(), StandardCraft.rules())
	for k in S.keys():
		t.check(S.on(cfg, k), "real rules: on " + k)
	t.eq(S.keys().size(), 9, "9 keys")


static func run_parse_like_original(t: TestCase) -> void:
	var absent: Dictionary = S.resolve({}, _craft())
	t.check(S.on(absent, S.REFRESH) and S.on(absent, S.FILL) and S.on(absent, S.TRANSFER), "process_open absent = open")
	var bad: Dictionary = S.resolve({"process_open": "x"}, _craft())
	t.check(not S.on(bad, S.REFRESH) and not S.on(bad, S.FILL), "not a table = all closed")
	t.eq(S.why(bad, S.FILL), S.WHY_RULE_OFF, "rule_off")
	var part: Dictionary = S.resolve({"process_open": {"refresh": "yes"}}, _craft())
	t.check(not S.on(part, S.REFRESH), "bad value closes that one")
	t.check(S.on(part, S.FILL), "missing key in table = open")
	var c := _craft()
	c["tiers"].erase("3")
	c["tiers"]["2"] = {"on": "true"}
	var tiers: Dictionary = S.resolve({}, c)
	t.check(not S.on(tiers, S.tier_key(3)), "missing tier row = closed")
	t.check(not S.on(tiers, S.tier_key(2)), "non-bool on = closed")
	t.check(S.on(tiers, S.FIRST_LOCK), "first lock has no rule: open")
	for k in S.keys():
		var row: Dictionary = tiers["keys"][k]
		t.eq(row["final"], row["rule"], "no dev: final = rule " + k)


static func run_dev_overrides(t: TestCase) -> void:
	var rules := {"process_open": {"refresh": true, "fill": false, "transfer": true}}
	var cfg: Dictionary = S.resolve(rules, _craft(), {S.REFRESH: false, S.FILL: true, S.TRANSFER: 1, "workshop.x": true})
	t.eq([S.on(cfg, S.REFRESH), S.why(cfg, S.REFRESH)], [false, S.WHY_DEV_OFF], "dev closes")
	t.eq([S.on(cfg, S.FILL), S.why(cfg, S.FILL)], [false, S.WHY_RULE_OFF], "dev open cannot bypass rule")
	t.eq(cfg["keys"][S.FILL]["dev"], true, "dev value reported")
	t.check(S.on(cfg, S.TRANSFER), "bad dev ignored")
	t.eq(cfg["keys"][S.TRANSFER]["note"], S.WHY_DEV_BAD, "bad dev noted")
	t.eq(cfg["unknown"], {"workshop.x": true}, "unknown kept")


static func run_rules_for(t: TestCase) -> void:
	var a := {"process_open": {"refresh": true, "fill": false}, "other": 1}
	var c := _craft()
	var a0 := a.duplicate(true)
	var c0 := c.duplicate(true)
	var cfg: Dictionary = S.resolve(a, c, {S.TRANSFER: false, S.tier_key(4): false, S.FILL: true})
	var out: Dictionary = S.rules_for(cfg, a, c)
	t.eq([a, c], [a0, c0], "originals untouched")
	t.check(not ItemAffixes.process_open("transfer", out["affix"]), "transfer closed in copy")
	t.check(not ItemAffixes.process_open("fill", out["affix"]), "fill stays closed")
	t.check(ItemAffixes.process_open("refresh", out["affix"]), "refresh stays open")
	t.eq(out["affix"]["other"], 1, "other fields kept")
	t.check(not bool(StandardCraft.tier_row(4, out["craft"])["on"]), "tier 4 closed in copy")
	t.check(bool(StandardCraft.tier_row(3, out["craft"])["on"]), "tier 3 open")
	var same: Dictionary = S.rules_for(S.resolve(a, c), a, c)
	t.eq(same["affix"], a, "nothing closed: affix copy equal")


static func run_refresh_lock(t: TestCase) -> void:
	var on: Dictionary = S.resolve({}, _craft())
	var no_first: Dictionary = S.resolve({}, _craft(), {S.FIRST_LOCK: false})
	t.check(R.refresh(on, {"slot": 0, "lock_slot": -1})["first_lock"], "first refresh locks")
	t.eq(R.refresh(no_first, {"slot": 0, "lock_slot": -1})["why"], S.WHY_DEV_OFF, "first lock off: unlocked refused")
	t.check(R.refresh(no_first, {"slot": 1, "lock_slot": 1})["ok"], "locked item: same slot still refreshes")
	t.eq(R.refresh(on, {"slot": 0, "lock_slot": 1})["why"], R.WHY_SLOT, "no slot change")
	t.eq(R.refresh(on, {"slot": 1, "lock_slot": 1, "pending": true})["why"], R.WHY_PENDING, "pending blocks")
	var closed: Dictionary = S.resolve({}, _craft(), {S.REFRESH: false})
	t.eq(R.refresh(closed, {"slot": 1, "lock_slot": 1})["why"], S.WHY_DEV_OFF, "refresh closed")
	t.check(R.settle(closed, {"pending": true})["ok"], "closed: pending still settles")
	t.eq(R.settle(closed, {"pending": true, "settled": true})["why"], R.WHY_SETTLED, "settles once")
	t.eq(R.settle(on, {})["why"], R.WHY_NO_PENDING, "nothing to settle")
	t.check(not R.fill(S.resolve({"process_open": {"fill": false}}, _craft()), {})["ok"], "fill closed")
	t.eq(R.transfer(on, {"pending": true})["why"], R.WHY_PENDING, "transfer blocked by pending")


static func run_craft(t: TestCase) -> void:
	var cfg: Dictionary = S.resolve({}, _craft(), {S.tier_key(2): false})
	t.check(not R.craft(cfg, {"rarity": 2, "standard": true})["ok"], "tier 2 standard closed")
	t.check(R.craft(cfg, {"rarity": 2, "standard": false})["ok"], "smithy forge kept")
	t.check(R.craft(cfg, {"rarity": 1, "standard": true})["ok"], "tier 1 open")
	t.eq(R.ENTRIES.size(), 11, "entry list")
