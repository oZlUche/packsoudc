## MOD-08 A1：物品构筑键表、快照、投放许可、结算增量、只读编译视图与守恒核对（纯函数）。
extends RefCounted

const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")
const R := preload("res://core/inventory/mod_08/mod08_item_rules.gd")


static func run_snapshot(t: TestCase) -> void:
	var s: Dictionary = K.snapshot()
	t.eq(K.keys().size(), 10, "10 keys")
	for k in K.keys():
		t.check(K.on(s, k), "default on: " + k)
	var cfg := {K.SETS: false, K.WEAR: 0, "items.future": 1}
	var before := cfg.duplicate()
	var s2: Dictionary = K.snapshot(cfg, {"modules": {"honor": false}, "build_sample": false})
	t.eq(cfg, before, "cfg untouched")
	t.check(not K.on(s2, K.SETS), "sets off")
	t.check(K.on(s2, K.WEAR), "bad value -> default")
	t.eq(s2["keys"][K.WEAR]["note"], K.WHY_BAD, "bad noted")
	t.eq(K.why(s2, K.HONOR), K.WHY_LEGACY_OFF, "legacy honor module off")
	t.check(not K.on(s2, K.EXTRA_BAGS) and not K.on(s2, K.AFFIX_NEW), "legacy build_sample off: new drops off")
	t.check(K.on(s2, K.AFFIX_EFFECTS), "legacy build_sample never stops held affix effects")
	t.eq(s2["unknown"], {"items.future": 1}, "unknown kept")
	t.check(K.on(K.snapshot({K.HONOR: true}, {"modules": {"honor": false}}), K.HONOR), "independent key wins")


static func run_drops(t: TestCase) -> void:
	var f := {"build_sample": true, "kind_search": true}
	var on: Dictionary = R.search_drop(K.snapshot(), f)
	t.check(on["extra_ids"] and on["resume_rng"], "default: extra bags + resume rng")
	var off: Dictionary = R.search_drop(K.snapshot({K.EXTRA_BAGS: false}), f)
	t.check(not off["extra_ids"], "extra bags off")
	t.check(off["resume_rng"], "search rng version kept")
	t.check(not R.search_drop(K.snapshot(), {"build_sample": true, "kind_search": true, "resource": true})["extra_ids"], "resource node never")
	t.check(not R.search_drop(K.snapshot(), {"build_sample": false, "kind_search": true})["resume_rng"], "old chapter: no resume")
	t.check(R.may_stamp(K.snapshot(), {"build_sample": true})["ok"], "stamp default")
	t.eq(R.may_stamp(K.snapshot({K.AFFIX_NEW: false}), {"build_sample": true})["why"], K.WHY_OFF, "stamp off")
	t.eq(R.may_stamp(K.snapshot(), {"build_sample": false})["why"], "host", "host condition kept")


static func run_compile_view(t: TestCase) -> void:
	var v: Dictionary = R.compile_view(K.snapshot())
	t.check(v.values().all(func(x): return x), "all layers default")
	var v2: Dictionary = R.compile_view(K.snapshot({K.SETS: false, K.AFFIX_NEW: false, K.GROWTH: false}))
	t.check(not v2["set_mods"] and not v2["set_rules"], "sets off: both set layers")
	t.check(v2["affixes"], "affix_new off keeps held affix effects")
	t.check(v2["growth_stage"], "growth off keeps grown stage effects")
	var a_off: Dictionary = R.compile_view(K.snapshot({K.AFFIX_EFFECTS: false}))
	t.check(not a_off["affixes"] and a_off["solo_bags"], "affix effects off: solo bag layer stays")
	var s_off: Dictionary = R.compile_view(K.snapshot({K.SOLO_BAGS: false}))
	t.check(s_off["affixes"] and not s_off["solo_bags"], "solo bags off: affixes stay")


static func run_settle(t: TestCase) -> void:
	var rows := [{"uid": 1, "fuel": "steps"}, {"uid": 2, "fuel": "honor", "honor_pts": 3},
		{"uid": 3, "wear": true, "fed": true}, {"uid": 4, "wear": true, "fed": true, "wear_free": true},
		{"uid": 5, "wear": true, "fed": false}, {"uid": 6, "fuel": "steps", "dormant": true}]
	t.eq(R.on_steps(K.snapshot(), 2, rows)["grow"], {1: 2}, "steps grow only step fuel, awake")
	t.eq(R.on_steps(K.snapshot(), 2, [{"uid": 7, "fuel": "steps", "in_bag": false}, {"uid": 8, "fuel": "steps", "speed": 2}])["grow"], {8: 4}, "not fully in a bag: no growth; speed kept")
	t.eq(R.on_steps(K.snapshot({K.GROWTH: false}), 2, rows)["grow"], {}, "growth off")
	t.eq(R.on_steps(K.snapshot({K.HONOR: false}), 1, rows)["grow"], {1: 1}, "honor off: steps still grow")
	var b: Dictionary = R.on_battle(K.snapshot(), {"event": "b1", "won": true}, rows)
	t.eq(b["honor"], {2: 3}, "honor")
	t.eq(b["wear"], {3: 1}, "wear only fed, not free")
	t.eq(R.on_battle(K.snapshot({K.GROWTH: false}), {"event": "b1", "won": true}, rows)["honor"], {2: 3}, "growth off: victory still honors")
	t.eq(R.on_battle(K.snapshot({K.HONOR: false}), {"event": "b1", "won": true}, rows)["honor"], {}, "honor off")
	t.eq(R.on_battle(K.snapshot({K.WEAR: false}), {"event": "b1", "won": true}, rows)["wear"], {}, "wear off: no spend")
	t.eq(R.on_battle(K.snapshot(), {"event": "b1", "won": false}, rows)["honor"], {}, "lost: no honor")
	t.eq(R.on_battle(K.snapshot(), {"event": "b1", "won": true, "smite": true}, rows)["wear"], {}, "smite: no wear")
	var dup: Dictionary = R.on_battle(K.snapshot(), {"event": "b1", "won": true}, rows, ["b1"])
	t.eq([dup["why"], dup["honor"], dup["wear"]], [R.WHY_DUP, {}, {}], "re-sent event adds nothing")
	t.check(R.on_leave(K.snapshot(), {"fuel": "steps", "reset_on_leave": true}), "leave resets by original rule")
	t.check(not R.on_leave(K.snapshot({K.GROWTH: false}), {"fuel": "steps", "reset_on_leave": true}), "growth off: keep stage")
	t.check(not R.on_leave(K.snapshot(), {"fuel": "honor", "reset_on_leave": false}), "honor plate keeps")


static func run_locks(t: TestCase) -> void:
	var off: Dictionary = K.snapshot({K.AFFIX_LOCK: false})
	var first: Dictionary = R.quote(off, {"slot": 1, "lock_slot": -1, "fee": 40})
	t.eq([first["ok"], first["fee"], first["first_lock"]], [false, 0, true], "new lock off: no first paid lock, no fee")
	var on_first: Dictionary = R.quote(K.snapshot(), {"slot": 1, "lock_slot": -1, "fee": 40})
	t.eq([on_first["ok"], on_first["fee"], on_first["first_lock"]], [true, 40, true], "on: first refresh locks the slot")
	var kept: Dictionary = R.quote(off, {"slot": 1, "lock_slot": 1, "fee": 40})
	t.eq([kept["ok"], kept["fee"], kept["first_lock"]], [true, 40, false], "locked item: same slot, refresh fee only")
	t.eq(R.quote(off, {"slot": 0, "lock_slot": 1, "fee": 40})["why"], R.WHY_SLOT, "no slot change")
	t.eq(R.quote(K.snapshot(), {"slot": 0, "lock_slot": 1, "fee": 40})["why"], R.WHY_SLOT, "no slot change when on either")
	t.eq(R.quote(K.snapshot(), {"slot": 1, "lock_slot": 1, "pending": true})["why"], R.WHY_PENDING, "paid pending blocks new")
	t.check(R.protected({"lock_slot": 0}) and R.protected({"pending": true}), "lock slot and pending protected")
	t.check(not R.protected({"player_locked": true}), "player lock is not a processing lock")


static func run_audit(t: TestCase) -> void:
	var before := {1: {"lock_slot": 1, "hold": true, "charges": 0, "affixes": {"a": 1}, "honor": 5, "stage": 2}}
	t.eq(R.audit(before, before.duplicate(true)), [] as Array[String], "unchanged")
	var bad := {1: {"lock_slot": 0, "hold": false, "charges": 3, "affixes": {}, "honor": 0, "stage": 0}}
	t.eq(R.audit(before, bad).size(), 6, "six violations (slot moved, hold lost, repair, affixes, honor, stage)")
	t.eq(R.audit(before, {1: {"lock_slot": 1, "hold": true, "charges": 0, "affixes": {"a": 1}, "honor": 8, "stage": 3}}), [] as Array[String], "growth ok")


static func run_write_points(t: TestCase) -> void:
	var rows := R.key_layers()
	t.eq(rows.size(), K.KEYS.size(), "one row per key")
	const Tool := preload("res://tools/mod_08_items.gd")
	for r in rows:
		t.check(String(Tool.WRITE.get(r["key"], "")) != "", "write point: " + String(r["key"]))
