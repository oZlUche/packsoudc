## MOD-26 趁乱脱身的机会与概率：独立键 [Mod26ChaosKeys]、取数与凭据 [Mod26ChaosRules]、演练替身宿主 [Mod26ChaosHost]。
## A1 取数：原始实格、预估、负重档位（上限 48 的 57/58、76/77、105/106）、探头 1～3 点同加 10、暗记不加、关负重、无效上限、空手、同名异件。
## A2 调用：键先于原服务；关后旧预览不能提交、不掷不占机会；已锁定结果结清一次；读回两次、关开、重入同敌；余量为零可试、失手不可试。
extends RefCounted

const K := preload("res://core/run/mod_26/mod26_chaos_keys.gd")
const R := preload("res://core/run/mod_26/mod26_chaos_rules.gd")
const H := preload("res://core/run/mod_26/mod26_chaos_host.gd")
const O := preload("res://core/run/faith/p07_escape_odds.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")
const P := preload("res://core/run/faith/p07_escape_odds_practice.gd")


static func _q(cells: int, weight: int, probe: int = 0, capacity: int = 48, rules: EncumbranceRules = EncumbranceRules.standard()) -> Dictionary:
	return {"card": true, "cells": cells, "enc": 1, "weight": weight, "capacity": capacity, "rules": rules, "probe": probe}


static func _off() -> Dictionary:
	return K.resolve({K.KEY: false})


## 演练开一个敌人，偷到 [param keys] 并整理回页
static func _stolen(keys: Array) -> P07EscapeOddsPractice:
	var p := P.open()
	p.face()
	for k in keys:
		p.steal(String(k))
		p.take()
	return p


static func run_keys(t: TestCase) -> void:
	t.eq(K.on(K.resolve({})), true, "not set: as before (on)")
	t.eq([K.on(_off()), K.why(_off())], [false, K.WHY_CFG_OFF], "set false")
	t.eq([K.on(K.resolve({K.KEY: 1})), K.why(K.resolve({K.KEY: 1}))], [false, K.WHY_BAD], "a bad value: off")
	t.eq(K.why(K.resolve({}, {K.KEY: false})), K.WHY_DEV_OFF, "dev override closes")
	t.eq(K.on(K.resolve({K.KEY: false}, {K.KEY: true})), false, "dev override cannot open")
	t.eq(K.resolve({}, {K.KEY: "x"})["key"]["notes"], [K.NOTE_DEV_BAD], "a bad dev value noted, ignored")
	t.eq(K.on(K.resolve(null)), true, "not a dictionary: on")


static func run_odds(t: TestCase) -> void:
	t.eq(int(R.odds(_q(1, 40, 1))["pct"]), 85, "light, one cell, a probe: 85%")
	t.eq([T.lands(85, 84), T.lands(85, 85)], [true, false], "84 gets away, 85 does not")
	t.eq([int(R.odds(_q(1, 40, 2))["pct"]), int(R.odds(_q(1, 40, 3))["pct"])], [85, 85], "2 or 3 probe points: still +10")
	t.eq(int(R.odds(_q(1, 40, 0))["pct"]), 75, "no probe: 75")
	var marked := _q(1, 40)
	marked["marks"] = 2
	t.eq(int(R.odds(marked)["pct"]), 75, "marks add nothing")
	var two := O.stolen_cells([{"key": "a", "enc": 1, "cells": 1}, {"key": "b", "enc": 1, "cells": 1}], 1)
	t.eq(int(R.odds(_q(two, 40))["pct"]), 60, "two one-cell pieces, light, no probe: 60%")
	var rows: Array = []
	for w in [57, 58, 76, 77, 105, 106]:
		var od := R.odds(_q(1, w))
		rows.append([String(od["row"]), int(od["level"])])
	t.eq(rows, [["light", 0], ["strain", 1], ["strain", 1], ["heavy", 2], ["heavy", 2], ["heavy", 3]], "capacity 48: 57/58, 76/77, 105/106")
	t.eq(String(R.odds(_q(1, 40, 0, 48, null))["load_why"]), O.LOAD_OFF, "load off: the strain row")
	t.eq(int(R.odds(_q(1, 40, 0, 48, null))["pct"]), 65, "load off: 65")
	t.eq(String(R.odds(_q(1, 40, 0, 0))["load_why"]), O.LOAD_NO_CAP, "no valid capacity: the strain row")
	var empty := R.odds(_q(0, 40))
	t.eq([String(empty["why"]), int(empty["pct"])], [O.X_NONE, 0], "empty hand: nothing to go on")
	# same-named different pieces: the two shortswords both count; one piece listed twice counts once
	var ks: Array = P.loot_keys()
	var sw_a := P.loot_row(ks[2])
	var sw_b := P.loot_row(ks[3])
	t.eq([sw_a["id"], sw_b["id"]], ["shortsword", "shortsword"], "two shortswords")
	var both := O.stolen_cells([{"key": sw_a["key"], "enc": 1, "cells": sw_a["cells"]}, {"key": sw_b["key"], "enc": 1, "cells": sw_b["cells"]},
		{"key": sw_a["key"], "enc": 1, "cells": sw_a["cells"]}], 1)
	t.eq(both, int(sw_a["cells"]) + int(sw_b["cells"]), "same-named pieces count apart, one piece once")


static func run_estimate_and_raw(t: TestCase) -> void:
	var p := _stolen([P.loot_keys()[0]])
	var h := H.over(p, K.resolve({}))
	var cells := p.cells_now()
	var weight := p.weight()
	p.steal(P.loot_keys()[1])
	var taken_before := p.taken.duplicate(true)
	var est := h.odds_now()
	t.check(bool(est["estimate"]), "while picking: an estimate")
	t.eq(int(est["cells"]), cells + int(p.candidate["cells"]), "the candidate added to the look")
	t.eq(p.taken, taken_before, "the estimate writes no taken record")
	p.take()
	var real := h.odds_now()
	t.eq([bool(real["estimate"]), int(real["cells"]), int(real["weight"])], [false, p.cells_now(), p.weight()], "after tidying: the real")
	p.drop(P.loot_keys()[0])
	t.eq(int(h.odds_now()["cells"]), int(real["cells"]), "dropping gives no cells back")
	t.eq(int(h.odds_now()["weight"]), int(real["weight"]) - (weight - P.BASE_WEIGHT), "but the weight is the real bag")


static func run_gate(t: TestCase) -> void:
	var on := K.resolve({})
	var p := _stolen([P.loot_keys()[0], P.loot_keys()[1]])
	var twin := _stolen([P.loot_keys()[0], P.loot_keys()[1]])
	var h := H.over(p, _off())
	var before := R.facts(p.try_state)
	var look := h.preview()
	t.eq(look["why"], R.WHY_OFF, "off: the preview carries the reason")
	var r := h.submit(look)
	t.eq([r["ok"], r["why"]], [false, R.WHY_OFF], "off: refused")
	t.eq([R.facts(p.try_state), p.left, p.stage], [before, P.WITS - 2, "page"], "no draw, no chance used, the page as it was")
	h.res = on
	var before_steal := h.preview()
	h.res = _off()
	t.eq(p.steal(P.loot_keys()[2])["ok"], true, "stealing goes on (the shared chances are not this key's)")
	p.take()
	twin.steal(P.loot_keys()[2])
	twin.take()
	h.res = on
	t.eq(h.submit(before_steal)["why"], R.WHY_STALE, "a preview from before another steal: stale (the odds moved)")
	t.eq(R.facts(p.try_state), before, "no draw")
	# an old preview taken while on cannot be sent after turning off
	h.res = on
	var old := h.preview()
	h.res = _off()
	t.eq(h.submit(old)["why"], R.WHY_OFF, "a preview from before turning off: refused")
	t.eq(R.facts(p.try_state), before, "still no draw")
	# turned back on: the same as never turned off
	h.res = on
	var got := h.submit(old)
	var want := twin.chaos()
	t.eq([got["ok"], got["res"]["pct"], got["res"]["roll"], got["res"]["ok"]], [want["ok"], want["res"]["pct"], want["res"]["roll"], want["res"]["ok"]], "on again: the same as the service straight")
	t.eq(p.stage, twin.stage, "the same stage")
	# a locked result: off cannot stop it, replay and settle once
	h.res = _off()
	var again := h.submit(old)
	t.eq([again["ok"], again["res"]["replay"], again["res"]["roll"]], [true, true, got["res"]["roll"]], "off: the locked result comes back as it was")
	t.eq(R.facts(p.try_state)["draws"], 1, "one draw")
	var s1 := h.settle(p.enc_no)
	t.eq([s1["ok"], s1["go"]], [true, String(got["res"]["go"])], "settled once")
	t.eq(h.settle(p.enc_no)["why"], R.WHY_SETTLED, "not twice")
	t.eq(h.settle(p.enc_no + 5)["why"], R.WHY_NO_RESULT, "no result there: nothing to settle")
	t.eq(T.request(p.try_state, p.ctx(), {"req": "fresh", "enc": p.enc_no})["why"], T.X_TRIED, "once an encounter (the service's own)")


static func run_order(t: TestCase) -> void:
	var on := K.resolve({})
	var bare := P.open()
	bare.face()
	var h := H.over(bare, on)
	t.eq(h.preview()["why"], T.X_NONE, "nothing stolen yet: the service's reason")
	h.res = _off()
	t.eq(h.preview()["why"], R.WHY_OFF, "off: the key comes first")
	var nc := _stolen([P.loot_keys()[0]])
	nc.toggle("card")
	t.eq(H.over(nc, on).preview()["why"], T.X_NO_CARD, "no card")
	var bl := _stolen([P.loot_keys()[0]])
	bl.toggle("block")
	t.eq(H.over(bl, on).preview()["why"], T.X_BLOCK, "cannot fight")
	var z := _stolen([P.loot_keys()[0]])
	z.zero()
	var hz := H.over(z, on)
	t.eq(hz.submit(hz.preview())["ok"], true, "no shared chances left: may still try")
	var m := P.open()
	m.face()
	m.miss()
	t.eq(H.over(m, on).preview()["why"], T.X_FORCED, "caught stealing: may not try")
	var pk := P.open()
	pk.face()
	pk.steal(P.loot_keys()[0])
	t.eq(H.over(pk, on).preview()["why"], T.X_BUSY, "still picking")


static func run_stale_and_back(t: TestCase) -> void:
	var on := K.resolve({})
	var p := _stolen([P.loot_keys()[0]])
	var h := H.over(p, on)
	var first := h.preview()
	var spare := first.duplicate()
	spare["req"] = "spare"
	var r := h.submit(first)
	t.eq(r["ok"], true, "tried")
	t.eq(h.submit(spare)["why"], R.WHY_STALE, "another preview from before the try: stale (no second roll)")
	# two read-backs keep the locked result
	p.save()
	p.load_saved()
	p.save()
	p.load_saved()
	h.res = _off()
	var back := h.submit(first)
	t.eq([back["ok"], back["res"]["roll"], back["res"]["replay"]], [true, r["res"]["roll"], true], "read back twice, off: the same locked result")
	# re-entering the same enemy: only the new encounter's cells, old things still weigh
	t.eq(p.stage, "escaped", "the sample seed: one light cell gets away (the route below needs it)")
	var weight_before := p.weight()
	t.eq(p.face()["ok"], p.stage == "page", "face again")
	if p.stage == "page":
		h.res = on
		t.eq(h.preview()["why"], T.X_NONE, "a new encounter: nothing stolen in it yet")
		t.eq(p.weight(), weight_before, "the old loot still weighs")
		p.steal(P.loot_keys()[1])
		p.take()
		t.eq(int(h.odds_now()["cells"]), int(P.loot_row(P.loot_keys()[1])["cells"]), "only the new encounter's cells")
		var old_enc := first.duplicate()
		old_enc["req"] = "c-old"
		t.eq(h.submit(old_enc)["why"], R.WHY_STALE, "a preview from the last encounter: stale")
		t.eq(h.submit(first)["why"], R.WHY_STALE, "the last encounter's locked confirm sent again: stale (no replay across encounters)")
		t.eq(h.submit(h.preview())["ok"], true, "a fresh one goes")
		t.eq(R.facts(p.try_state)["draws"], 2, "two draws in all")


static func run_isolation(t: TestCase) -> void:
	var uid0 := ItemInstance._next_uid
	seed(2026)
	var g0 := randi()
	seed(2026)
	var p := _stolen([P.loot_keys()[0]])
	var h := H.over(p, _off())
	h.submit(h.preview())
	h.res = K.resolve({})
	h.submit(h.preview())
	t.eq(randi(), g0, "the global random stream untouched")
	t.eq(ItemInstance._next_uid, uid0, "the uid counter untouched")
