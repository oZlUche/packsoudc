## P07-L2-16 A2 Vanish in the Fuss tries ([P07EscapeOddsTry]) and the ransom payment ([P07EscapeOddsRansom]): the
## 0-99 samples (84 gets away at 85%, 85 does not), two single cells light without a probe at 60%, a try with no Wits
## left, no try after being caught stealing, a blocked fight never rolled, one try per encounter locked on confirm (the
## same request replays, a new one is refused, another encounter is out of date, a read-back keeps it), getting away
## (stay, keep the loot, no reward) or not (fight now), re-entering with only the new encounter's cells and the old
## load, the asking price, Negotiation and Haggle (100 with a 40 item: 60 plus haggle 40, one Wits; a 70 item counts
## 105, no further cap; covered, no saving, no Wits, ties, no change), a deal once, and that nothing outside is touched.
extends RefCounted

const O := preload("res://core/run/faith/p07_escape_odds.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")


static func _ctx(more: Dictionary = {}) -> Dictionary:
	var c := {"card": true, "picking": false, "forced": false, "fight_why": "", "cells": 1, "enc": 1, "weight": 40,
		"capacity": 48, "rules": EncumbranceRules.standard(), "probe": 0}
	c.merge(more, true)
	return c


## The first seed from 1 whose roll for [param enc] is [param want]
static func _seed_for(enc: int, want: int) -> int:
	var sd := 1
	while T.roll_of(T.fresh("E1", sd), enc) != want:
		sd += 1
	return sd


static func run_samples(t: TestCase) -> void:
	t.eq([T.lands(85, 84), T.lands(85, 85), T.lands(60, 59), T.lands(60, 60)], [true, false, true, false], "0-99: below the percent gets away")
	var ctx := _ctx({"probe": 1})
	t.eq(int(T.odds_of(ctx)["pct"]), 85, "one cell, light, a probe: 85%")
	var s84 := T.fresh("E1", _seed_for(1, 84))
	var r := T.request(s84, ctx, {"req": "c1", "enc": 1})
	t.eq([r["ok"], r["res"]["roll"], r["res"]["pct"], r["res"]["ok"], r["res"]["go"]], [true, 84, 85, true, T.GO_STAY], "roll 84 at 85%: got away")
	var s85 := T.fresh("E1", _seed_for(1, 85))
	r = T.request(s85, ctx, {"req": "c1", "enc": 1})
	t.eq([r["res"]["roll"], r["res"]["ok"], r["res"]["go"]], [85, false, T.GO_FIGHT], "roll 85 at 85%: the fight starts")
	t.eq(int(T.odds_of(_ctx({"cells": 2, "weight": 42}))["pct"]), 60, "two single cells, light, no probe: 60%")


static func run_refusals(t: TestCase) -> void:
	var s := T.fresh("E1", 7)
	var cases := [
		[{"card": false}, T.X_NO_CARD, "without the card"],
		[{"picking": true}, T.X_BUSY, "still picking"],
		[{"forced": true}, T.X_FORCED, "caught stealing: only the fight"],
		[{"fight_why": "队伍未就绪"}, T.X_BLOCK, "the fight is blocked: no roll"],
		[{"cells": 0}, T.X_NONE, "nothing stolen this encounter"],
	]
	for c in cases:
		var r := T.request(s, _ctx(c[0]), {"req": "x", "enc": 1})
		t.eq([r["ok"], r["why"], r["state"] == s, int(r["res"].get("pay", -1)), r["res"].has("roll")], [false, c[1], true, 0, false], "%s: nothing changes" % c[2])
	var blocked := T.request(s, _ctx({"fight_why": "队伍未就绪"}), {"req": "x", "enc": 1})
	t.eq(blocked["res"]["block"], "队伍未就绪", "the caller's own blocking reason is passed on")
	t.eq(T.text(T.X_BLOCK) % "队伍未就绪", "现在不能开战：队伍未就绪", "and shown")
	t.eq(T.request(s, _ctx({"forced": true, "cells": 0}), {"req": "x", "enc": 1})["why"], T.X_FORCED, "caught first, then nothing stolen")
	t.eq(T.request(s, _ctx({"fight_why": "x", "cells": 0}), {"req": "x", "enc": 1})["why"], T.X_BLOCK, "the fight check comes before 'nothing stolen'")
	t.eq(T.request(s, _ctx(), {"req": "", "enc": 1})["why"], T.X_BAD, "no request number")


static func run_lock(t: TestCase) -> void:
	var s := T.fresh("E1", 11)
	var ctx := _ctx({"cells": 3, "weight": 50})
	var r := T.request(s, ctx, {"req": "c1", "enc": 1})
	var after: Dictionary = r["state"]
	t.eq([r["ok"], r["res"]["pay"], r["res"]["keep_loot"], r["res"]["reward"], int(after["ver"]), T.tried(after, 1)], [true, 0, true, false, 1, true],
		"a try costs no Wits, keeps the loot, gives no reward, one version step")
	var again := T.request(after, ctx, {"req": "c1", "enc": 1})
	t.eq([again["res"]["replay"], again["res"]["roll"], again["res"]["ok"], again["state"] == after], [true, r["res"]["roll"], r["res"]["ok"], true],
		"the same request again: the first result, nothing new")
	t.eq(T.request(after, ctx, {"req": "c2", "enc": 1})["why"], T.X_TRIED, "a new request in the same encounter: already tried")
	t.eq(T.request(after, _ctx({"enc": 2}), {"req": "c1", "enc": 2})["why"], T.X_STALE, "the same number in another encounter: out of date")
	t.eq(T.request(after, _ctx({"enc": 2}), {"req": "c9", "enc": 1})["why"], T.X_STALE, "a confirm from an old page: out of date")
	var back := T.read_back(after)
	t.eq(back, after, "read-back is the same")
	t.eq(T.request(back, ctx, {"req": "c1", "enc": 1})["res"]["roll"], r["res"]["roll"], "after reading back, the same roll")
	t.eq(T.request(T.fresh("E1", 11), ctx, {"req": "other", "enc": 1})["res"]["roll"], r["res"]["roll"], "the roll does not depend on the request number")
	t.eq(T.request(T.fresh("E1", 11), _ctx({"cells": 1, "weight": 10}), {"req": "c1", "enc": 1})["res"]["roll"], r["res"]["roll"], "nor on the odds")


static func run_reenter(t: TestCase) -> void:
	var taken := [
		{"key": "b#13", "enc": 1, "cells": 1, "weight": 1},
		{"key": "b#14", "enc": 1, "cells": 1, "weight": 1},
		{"key": "b#11", "enc": 2, "cells": 3, "weight": 9},
	]
	var s := T.fresh("E1", 5)
	var r1 := T.request(s, _ctx({"cells": O.stolen_cells(taken, 1), "weight": 42}), {"req": "a", "enc": 1})
	t.eq(r1["res"]["pct"], 60, "encounter 1: two single cells, light: 60%")
	var s2: Dictionary = r1["state"]
	t.eq(T.why_not(s2, _ctx({"enc": 2, "cells": O.stolen_cells(taken, 2)})), T.X_OK, "encounter 2 may try again")
	t.eq(T.why_not(s2, _ctx({"enc": 2, "cells": 0})), T.X_NONE, "re-entered and nothing stolen yet: greyed")
	var r2 := T.request(s2, _ctx({"enc": 2, "cells": O.stolen_cells(taken, 2), "weight": 51, "probe": 2}), {"req": "b", "enc": 2})
	t.eq([r2["res"]["cells"], r2["res"]["weight"], r2["res"]["base"], r2["res"]["bonus"], r2["res"]["pct"]], [3, 51, 60, 10, 70],
		"encounter 2: only the new 3 cells, the load still has the old items, the paid probe still counts")
	t.eq(T.snapshot(r2["state"])["tries"].map(func(row): return [row["enc"], row["pct"]]), [[1, 60], [2, 70]], "L1-18 snapshot: every encounter's try")


static func run_ransom(t: TestCase) -> void:
	t.eq([M.price_of(30), M.price_of(33, 3.0), M.price_of(30, 2.5)], [90, 99, 75], "asking price = base x 3 (rounded)")
	var both := {"neg": true, "haggle": true}
	var p := M.plan(100, [{"key": "a", "value": 40}], both, true, 1, 0)
	t.eq([p["neg_extra"], p["credit"], p["need_plain"], p["haggle"], p["savings"], p["use"], p["coins"], p["ok"]], [20, 60, 40, 40, 40, 1, 0, true],
		"100 with a 40 item: Negotiation counts 60, Haggle 40, one Wits, no gold")
	t.eq(M.haggle_line(p), "用 1 次随机应变，少付 40 金", "the haggle line says what it saves")
	var only_neg := M.plan(100, [{"key": "a", "value": 40}], {"neg": true}, false, 1, 100)
	t.eq([only_neg["credit"], only_neg["coins"], only_neg["use"], only_neg["haggle_why"]], [60, 40, 0, M.H_NO_CARD], "Negotiation only: 40 gold")
	var only_hag := M.plan(100, [{"key": "a", "value": 40}], {"haggle": true}, true, 1, 100)
	t.eq([only_hag["credit"], only_hag["haggle"], only_hag["coins"], only_hag["use"]], [40, 40, 20, 1], "Haggle only: 20 gold and one Wits")
	var seventy := M.plan(100, [{"key": "a", "value": 70}], {"neg": true}, false, 1, 0)
	t.eq([seventy["neg_extra"], seventy["credit"], seventy["coins"], seventy["use"], seventy["waste"]], [35, 105, 0, 0, 5],
		"a 70 item: counts 105 with no further cap, nothing to pay, no Wits, the 5 over is not paid back")
	var seventy_h := M.plan(100, [{"key": "a", "value": 70}], both, true, 1, 0)
	t.eq([seventy_h["haggle_why"], seventy_h["use"], seventy_h["coins"], seventy_h["waste"]], [M.H_COVERED, 0, 0, 5], "with Haggle on as well: already covered, the Wits stay")
	var covered := M.plan(100, [{"key": "a", "value": 60}, {"key": "b", "value": 50}], both, true, 1, 0)
	t.eq([covered["neg_extra"], covered["haggle_why"], covered["use"], covered["coins"], covered["waste"]], [30, M.H_COVERED, 0, 0, 40], "the tray covers it: no haggle, no Wits, no change")
	t.eq(M.haggle_line(covered, "en"), "Already covered.", "en covered line")
	var small := M.plan(30, [{"key": "t", "value": 18}], both, true, 1, 0)
	t.eq([small["neg_extra"], small["need_plain"], small["haggle"], small["savings"], small["use"], small["waste"]], [9, 3, 12, 3, 1, 9],
		"asking 30, a figurine 18: Negotiation +9, Haggle saves 3, the 9 over is not paid back")
	t.eq(M.plan(30, [{"key": "t", "value": 18}, {"key": "u", "value": 18}], both, true, 1, 0)["haggle_why"], M.H_COVERED, "two at 18 cover it: the Wits stay")
	t.eq(M.plan(2, [], both, true, 1, 10)["haggle_why"], M.H_NO_SAVING, "40% of 2 rounds down to 0: no saving")
	var zero := M.plan(100, [{"key": "a", "value": 40}], both, true, 0, 50)
	t.eq([zero["haggle_why"], zero["use"], zero["coins"], zero["ok"]], [M.H_NO_LEFT, 0, 40, true], "no Wits left: no haggle, the ransom still works with gold")
	var ties := M.plan(100, [{"key": "a", "value": 40}, {"key": "b", "value": 40}, {"key": "c", "value": 10, "ordinary": false}], both, false, 1, 0)
	t.eq([ties["top_key"], ties["neg_extra"]], ["a", 20], "equal values: the first one put on")
	t.eq(M.top_index([{"key": "c", "value": 99, "ordinary": false}]), -1, "a non-ordinary item is never the Negotiation item")


static func run_deal(t: TestCase) -> void:
	var s := M.fresh(1, 30)
	var q := {"req": "d1", "price": 100, "tray": [{"key": "a", "value": 40}], "cards": {"neg": true, "haggle": true}, "haggle_on": false}
	var short := M.deal(s, q)
	t.eq([short["ok"], short["why"], short["state"] == s, short["res"]["coins"]], [false, M.X_SHORT, true, 40], "30 gold for 40: short, nothing paid, no Wits")
	q["haggle_on"] = true
	var r := M.deal(s, q)
	var after: Dictionary = r["state"]
	t.eq([r["ok"], int(after["left"]), int(after["coins"]), r["res"]["given"]], [true, 0, 30, ["a"]], "with Haggle: no gold, one Wits, the item given")
	t.eq([M.deal(after, q)["res"]["replay"], M.deal(after, q)["state"] == after], [true, true], "the same deal again: the first result")
	t.eq(M.deal(after, {"req": "d2", "price": 100, "tray": [], "cards": {}})["why"], M.X_DONE, "this scale settles once")
	var plain := M.deal(M.fresh(0, 100), {"req": "d", "price": 100, "tray": [{"key": "a", "value": 40}], "cards": {"neg": true, "haggle": true}, "haggle_on": true})
	t.eq([plain["ok"], int(plain["state"]["left"]), int(plain["state"]["coins"]), plain["res"]["use"]], [true, 0, 60, 0], "no Wits: 60 counted, 40 gold paid, no haggle")
	var full := M.deal(M.fresh(1, 0), {"req": "d", "price": 100, "tray": [{"key": "a", "value": 70}], "cards": {"neg": true, "haggle": true}, "haggle_on": true})
	t.eq([full["ok"], int(full["state"]["left"]), int(full["state"]["coins"]), full["res"]["use"], full["res"]["waste"]], [true, 1, 0, 0, 5],
		"a 70 item with Negotiation covers 100: no gold, no Wits even with Haggle switched on, no change")


static func run_text(t: TestCase) -> void:
	var missing: Array = []
	for lang in ["zh", "en"]:
		for key in T.REASONS + [T.GO_STAY, T.GO_FIGHT, "roll"]:
			if not (T.TEXT[lang] as Dictionary).has(key):
				missing.append(["try", lang, key])
		for key in M.REASONS + M.HAGGLE_WHYS + ["save", "price", "neg", "pay", "waste"]:
			if not (M.TEXT[lang] as Dictionary).has(key):
				missing.append(["ransom", lang, key])
	t.eq(missing, [], "every key has zh and en text")


static func run_clean(t: TestCase) -> void:
	var uid0 := ItemInstance._next_uid
	seed(515151)
	var want := randi()
	seed(515151)
	var s := T.fresh("E1", 3)
	for e in range(1, 40):
		s = T.request(s, _ctx({"enc": e}), {"req": "r%d" % e, "enc": e})["state"]
	M.deal(M.fresh(1, 50), {"req": "d", "price": 100, "tray": [{"key": "a", "value": 40}], "cards": {"neg": true, "haggle": true}, "haggle_on": true})
	t.eq([randi() == want, ItemInstance._next_uid == uid0], [true, true], "the global random stream and item numbers are untouched")
