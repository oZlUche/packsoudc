## P07-L2-16 A1 Vanish in the Fuss odds ([P07EscapeOdds]): the standard capacity 48 boundaries (57/58, 76/77,
## 105/106 for one cell without a probe: 75/65, 65/50, 50/50), two, three and four cells, load off and no valid
## capacity on the middle row, the probe's +10 for 1/2/3 points (the Mark and Case the Mark add nothing), the cap at 85
## (light, one cell, probe) and the floor row (heavy, four cells, 20), other capacities and other chapter levels moving
## the boundaries, the stolen raw cells counted once per item (dropping, turning or squeezing do not take them back),
## the estimate while picking against the real load after tidying (the new item not added twice), the texts, and that
## nothing outside is touched.
extends RefCounted

const O := preload("res://core/run/faith/p07_escape_odds.gd")


static func _std() -> EncumbranceRules:
	return EncumbranceRules.standard()


static func _q(cells: int, weight: int, more: Dictionary = {}) -> Dictionary:
	var q := {"cells": cells, "weight": weight, "capacity": 48, "rules": _std(), "probe": 0}
	q.merge(more, true)
	return q


static func _pct(cells: int, weight: int, more: Dictionary = {}) -> int:
	return int(O.odds(_q(cells, weight, more))["pct"])


static func run_boundaries(t: TestCase) -> void:
	t.eq(O.level_starts(48, _std()), [58, 77, 106], "capacity 48, standard levels start at 58, 77 and 106")
	t.eq([_pct(1, 57), _pct(1, 58)], [75, 65], "57 light 75%, 58 burdened 65%")
	t.eq([_pct(1, 76), _pct(1, 77)], [65, 50], "76 burdened 65%, 77 overloaded 50%")
	t.eq([_pct(1, 105), _pct(1, 106)], [50, 50], "105 overloaded 50%, 106 immobile still on the same row 50%")
	var r := O.odds(_q(1, 106))
	t.eq([r["row"], r["level"], r["load_why"], r["base"], r["bonus"]], [O.LOAD_HEAVY, 3, O.LOAD_BY_LEVEL, 50, 0], "106: level 3 on the heavy row")
	t.eq(O.odds(_q(1, 0))["row"], O.LOAD_LIGHT, "an empty bag is light")


static func run_cells(t: TestCase) -> void:
	var rows := {57: [75, 60, 60, 45], 70: [65, 50, 50, 35], 90: [50, 35, 35, 20], 120: [50, 35, 35, 20]}
	for w in rows:
		t.eq([_pct(1, w), _pct(2, w), _pct(3, w), _pct(4, w)], rows[w], "weight %d: one, two, three and four cells" % w)
	t.eq([_pct(9, 57), O.cell_tier(9)], [45, O.CELL_BIG], "nine cells are still 4+")
	t.eq([O.cell_tier(1), O.cell_tier(2), O.cell_tier(3), O.cell_tier(4)], [O.CELL_ONE, O.CELL_SMALL, O.CELL_SMALL, O.CELL_BIG], "cell tiers")
	var none := O.odds(_q(0, 40))
	t.eq([none["why"], none["pct"], none["base"]], [O.X_NONE, 0, 0], "nothing stolen this fight: no odds")


static func run_off(t: TestCase) -> void:
	for cap in [0, -5]:
		var r := O.odds(_q(1, 200, {"capacity": cap}))
		t.eq([r["row"], r["load_why"], r["pct"], O.odds(_q(4, 200, {"capacity": cap}))["pct"]], [O.LOAD_STRAIN, O.LOAD_NO_CAP, 65, 35],
			"capacity %d: no valid capacity, the burdened row whatever the weight" % cap)
	var off := O.odds(_q(2, 500, {"rules": null}))
	t.eq([off["row"], off["load_why"], off["pct"], off["level"]], [O.LOAD_STRAIN, O.LOAD_OFF, 50, -1], "load off: the burdened row")
	t.eq(O.level_starts(0, _std()), [] as Array[int], "no boundaries without a capacity")


static func run_probe(t: TestCase) -> void:
	for paid in [1, 2, 3]:
		t.eq([_pct(1, 70, {"probe": paid}), _pct(4, 90, {"probe": paid})], [75, 30], "a probe of %d point(s) adds 10 once" % paid)
	t.eq(_pct(1, 57, {"probe": 1}), 85, "light, one cell, probe: 85% (the cap)")
	t.eq(_pct(4, 106), 20, "heavy, four cells, no probe: 20%")
	t.eq([_pct(2, 50, {"probe": 1})], [70], "two single cells light with a probe: 70% (design example)")
	t.eq(_pct(1, 57, {"marks": 2}), 75, "the Mark adds nothing")
	t.eq(_pct(1, 57, {"case": 3}), 75, "Case the Mark does not touch the escape")
	t.eq(_pct(1, 57, {"probe": 0, "marks": 2, "case": 3}), 75, "no probe, Mark and Case: the base")
	var r := O.odds(_q(1, 57, {"probe": 2}))
	t.eq([r["base"], r["bonus"], r["pct"]], [75, 10, 85], "base, bonus and total are all kept")
	t.eq([O.CAP, O.PROBE_BONUS], [85, 10], "cap 85, probe +10")


static func run_other_rules(t: TestCase) -> void:
	t.eq(O.level_starts(30, _std()), [37, 49, 67], "capacity 30: 36 x / 48 x / 66 x are the last of each row")
	t.eq([_pct(1, 36, {"capacity": 30}), _pct(1, 37, {"capacity": 30}), _pct(1, 48, {"capacity": 30}), _pct(1, 49, {"capacity": 30})],
		[75, 65, 65, 50], "capacity 30 moves the boundaries")
	t.eq(O.level_starts(60, _std()), [73, 97, 133], "capacity 60: 72 / 96 / 132")
	var rules := EncumbranceRules.new()
	for over in [1.0, 1.5]:
		var lv := EncumbranceLevel.new()
		lv.over = over
		rules.levels.append(lv)
	t.eq(O.level_starts(48, rules), [49, 73], "another chapter's levels (1.0, 1.5): 49 and 73")
	var q := {"rules": rules, "capacity": 48}
	t.eq([_pct(1, 48, q), _pct(1, 49, q), _pct(1, 72, q), _pct(1, 73, q)], [75, 65, 65, 50], "the boundaries come from the chapter, not from 57/76/105")
	var one := EncumbranceRules.new()
	var only := EncumbranceLevel.new()
	only.over = 1.2
	one.levels.append(only)
	t.eq([_pct(1, 200, {"rules": one}), O.odds(_q(1, 200, {"rules": one}))["level"]], [65, 1], "a chapter with only one level never reaches the heavy row")


static func run_stolen(t: TestCase) -> void:
	var taken := [
		{"key": "b#11", "hand": 1, "enc": 1, "cells": 3, "weight": 9, "count": 1},
		{"key": "b#13", "hand": 2, "enc": 1, "cells": 1, "weight": 1, "count": 1},
		{"key": "b#21", "hand": 3, "enc": 2, "cells": 2, "weight": 4, "count": 1},
	]
	t.eq([O.stolen_cells(taken, 1), O.stolen_cells(taken, 2), O.stolen_cells(taken)], [4, 2, 6], "by encounter, and all together")
	var twice := taken + [taken[0].duplicate()]
	t.eq(O.stolen_cells(twice, 1), 4, "the same item listed twice counts once")
	t.eq(O.stolen_cells(taken, 3), 0, "a fresh encounter starts at zero")
	t.eq(O.stolen_cells([{"key": "", "enc": 1, "cells": 5}, {}, {"key": "x", "enc": 1, "cells": -2}], 1), 0, "rows without a key or with bad cells add nothing")
	# Dropping, turning or squeezing the item later does not change its taken record: the count stays
	var dropped := taken.duplicate(true)
	(dropped[1] as Dictionary)["dropped"] = true
	t.eq(O.stolen_cells(dropped, 1), 4, "a dropped item still counts")


static func run_estimate(t: TestCase) -> void:
	var q := _q(1, 50)
	var est := O.estimate(q, {"cells": 3, "weight": 9})
	t.eq([est["cells"], est["weight"], est["cell_tier"], est["row"], est["pct"], est["estimate"]], [4, 59, O.CELL_BIG, O.LOAD_STRAIN, 35, true],
		"while picking: 1 + 3 cells, 50 + 9 load, an estimate")
	var real := O.after_tidy(_q(4, 59))
	t.eq([real["pct"], real["estimate"]], [35, false], "after tidying with the item in the bag: the same, not counted twice")
	t.eq(O.after_tidy(_q(4, 55))["pct"], 45, "tidied lighter (dropped something else): the real load counts")
	t.eq(O.odds(q), O.odds(_q(1, 50)), "the estimate does not change the input")
	t.eq(q["cells"], 1, "the caller's query is not changed")


static func run_text(t: TestCase) -> void:
	var missing: Array = []
	for lang in ["zh", "en"]:
		for key in O.REASONS + O.CELL_TIERS + O.LOAD_ROWS + [O.LOAD_OFF, O.LOAD_NO_CAP, "card", "rate", "rate_est", "parts", "probe", "load", "load_next", "load_no_cap", "detail", "detail_step"]:
			if not (O.TEXT[lang] as Dictionary).has(key):
				missing.append([lang, key])
	t.eq(missing, [], "every key has zh and en text")
	t.eq(O.line(O.odds(_q(1, 57, {"probe": 1})), _std(), "zh"), "趁乱脱身 85% · 负重 57 · 轻装（58 起吃力） · 偷到 1 格 · 基础 75% · 探头 +10%", "zh line: weight, level and where the next one starts (Codex action-a1 #8)")
	t.eq(O.line(O.odds(_q(4, 90)), _std(), "en"), "Vanish in the Fuss 20% · load 90 · Overloaded (Immobile from 106) · cells stolen: 4 · base 20%", "en line")
	t.eq(O.line(O.estimate(_q(1, 50), {"cells": 3, "weight": 9}), _std(), "zh"), "趁乱脱身约 35% · 负重 59 · 吃力（77 起超重） · 偷到 4 格 · 基础 35%", "estimate line")
	t.eq(O.line(O.odds(_q(2, 10, {"capacity": 0})), _std(), "zh"), "趁乱脱身 50% · 负重 10 · 上限无效 · 偷到 2 格 · 基础 50%", "no valid capacity line")
	t.eq(O.line(O.odds(_q(0, 10)), _std(), "en"), "Nothing stolen in this fight yet", "nothing stolen")
	t.eq(O.line(O.odds(_q(1, 120)), _std(), "zh"), "趁乱脱身 50% · 负重 120 · 寸步难行 · 偷到 1 格 · 基础 50%", "the top level has no next one")
	t.eq(O.line(O.odds(_q(1, 120, {"rules": null})), _std(), "zh"), "趁乱脱身 65% · 不算负重 · 偷到 1 格 · 基础 65%", "load off")
	t.eq(O.detail(O.odds(_q(1, 55)), _std(), "zh"), "负重上限 48：58 起吃力、77 起超重、106 起寸步难行", "details give the capacity and every step")
	t.eq(O.detail(O.odds(_q(1, 55, {"capacity": 30})), _std(), "en"), "Load capacity 30: Burdened from 37, Overloaded from 49, Immobile from 67", "en details follow the capacity")


static func run_clean(t: TestCase) -> void:
	var uid0 := ItemInstance._next_uid
	seed(424242)
	var want := randi()
	seed(424242)
	for w in range(0, 130):
		for c in range(0, 6):
			O.odds(_q(c, w, {"probe": c % 2}))
	O.estimate(_q(1, 40), {"cells": 2, "weight": 3})
	t.eq([randi() == want, ItemInstance._next_uid == uid0], [true, true], "the global random stream and item numbers are untouched")
