## P07-T19 trial core ([P07TrialTheft]): the E1 two-hand branch table with Eye for Loot (only the offers that come up),
## the one passing branch, the as-is and wrong routes with their gaps, the three-way split of the original batch,
## the same request / pick again, a changed pick refused, no win while a pick waits, retry rebuilds the same copy,
## E3 (empty pool: free, nothing foretold, the loot intact), no Eye, zero chances, the third steal caught, switching
## samples and opening twice, a broken record never passes, and nothing outside the copy changes.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_theft.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _uids(rows: Array) -> Array:
	return rows.map(func(r): return int((r as Dictionary)["uid"]))


static func run_branches(t: TestCase) -> void:
	var b := T.branches("E1")
	t.eq(b.size(), 4, "E1 with Eye: two shown in each of two steals, four branches")
	t.eq(b.map(func(r): return r["offers"][0]), [[13, 11], [13, 11], [13, 11], [13, 11]], "steal 1 shows the salve #13 and the shortsword #11 on every branch")
	t.check(b.all(func(r): return bool(r["hit2"]) and int(r["left"]) == 1), "the second steal lands on every branch; 1 chance left")
	var good := b.filter(func(r): return bool(r["ok"]))
	t.eq(good.map(func(r): return r["picks"]), [[11, 12]], "only #11 then #12 passes (#12 is never shown first, so the other order is not asked)")
	t.eq(good[0]["won"], [13, 14], "after the win: the salve, then the small bag")
	t.eq(b.filter(func(r): return not bool(r["ok"])).map(func(r): return r["gaps"]), [["target"], ["target"], ["target"]], "taking the salve before the fight: the salve's destination is the gap")


static func run_compare(t: TestCase) -> void:
	var asis := T.route("E1", [["finish"]])
	t.eq([asis.verdict["ok"], asis.verdict["gaps"], _uids(asis.practice.won_loot)], [false, ["paid", "kept"], [11, 12, 13, 14]], "as is: the win hands over all four; no chance used, nothing kept")
	var salve := T.route("E1", [["steal"], ["pick", 13], ["steal"], ["pick", 11], ["finish"]])
	t.eq([salve.verdict["gaps"], salve.verdict["rows"][2]["dest"], _uids(salve.practice.won_loot)], [["target"], T.D_KEPT, [12, 14]], "salve then a sword: the salve went before the fight")
	var one := T.route("E1", [["steal"], ["pick", 11], ["finish"]])
	t.eq([one.verdict["gaps"], one.verdict["paid"], one.verdict["kept"], one.practice.left], [["paid", "kept"], 1, 1, 2], "one take then the win: one chance short, one item short")
	var drop := T.route("E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["drop", 12], ["finish"]])
	t.eq([drop.verdict["gaps"], drop.verdict["kept"], drop.verdict["dropped"], _uids(drop.practice.won_loot)], [["kept"], 1, 1, [13, 14]], "two taken, one dropped: one kept; the dropped sword is not in the loot")
	t.eq(T.hint_groups(drop.verdict), ["kept"], "first hint for the drop: the kept count")
	t.check(T.deep_lines(drop.verdict, "zh").has(T.text("h2_drop", "zh")) and T.deep_lines(drop.verdict, "zh").has(T.text("h2_seen", "zh")), "second hint explains dropping and shown-not-taken")
	var good := T.route("E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["finish"]])
	t.eq([good.verdict["ok"], good.verdict["paid"], good.verdict["kept"], good.verdict["left"]], [true, 2, 2, 1], "the passing route: 2 paid, 2 kept, 1 left")
	t.eq(good.verdict["rows"].map(func(r): return r["dest"]), [T.D_KEPT, T.D_KEPT, T.D_WON, T.D_WON], "rows: #11 #12 kept, #13 #14 after the fight")
	t.eq(good.verdict["rows"][2]["seen"], [1, 2], "the salve was shown in both steals and not taken")
	t.eq(good.verdict["rows"][3]["out"], P.OUT_BAG, "the small bag never was in the pool")
	t.eq(T.hint_lines(good.verdict), [] as Array[String], "passing: no hint lines")


static func run_split(t: TestCase) -> void:
	for steps in [[["steal"], ["pick", 11], ["steal"], ["pick", 12], ["finish"]], [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["drop", 11], ["finish"]], [["finish"]]]:
		var trial_ := T.route("E1", steps)
		var all: Array = trial_.kept() + trial_.dropped() + trial_.practice.won_loot.map(func(r): return String(r["key"]))
		var sorted_all := all.duplicate()
		sorted_all.sort()
		var orig: Array = (trial_.pool()["order"] as Array).duplicate()
		orig.sort()
		t.eq(sorted_all, orig, "original batch = kept + dropped + won (%d steps)" % steps.size())
		t.eq(all.size(), orig.size(), "the three groups never share an item (%d steps)" % steps.size())


static func run_replays(t: TestCase) -> void:
	var trial_ := T.open("E1")
	var r1 := trial_.steal()
	t.eq([trial_.resend()["res"]["replay"], trial_.practice.left], [true, 2], "the same request again: the first answer, nothing paid")
	var a := String(r1["res"]["offer"][1])
	var b := String(r1["res"]["offer"][0])
	t.eq([trial_.finish()["why"], trial_.settled()], [H.X_BUSY, false], "no win while a pick waits")
	trial_.pick(a)
	t.eq([trial_.pick(a)["res"].get("replay", false), trial_.practice.left], [true, 2], "the same pick again: read back, nothing paid")
	t.eq(trial_.pick(b)["why"], H.X_PICKED, "another item for a picked steal: refused")
	t.eq(trial_.offer(), [], "no open offer after the pick")
	trial_.steal()
	trial_.pick(String(trial_.offer()[1]))
	trial_.finish()
	t.eq(trial_.steal()["why"], T.X_SETTLED, "after the win nothing more happens on this copy")
	trial_.next_hint()
	trial_.retry()
	t.eq([trial_.settled(), trial_.hint_level, trial_.practice.left, trial_.tries], [false, 0, 3, 1], "retry: the whole copy rebuilt, verdict and hints gone")
	t.eq(trial_.steal()["res"]["offer"], r1["res"]["offer"], "retry: the same seed shows the same first steal (no reroll of a bad result)")


static func run_edges(t: TestCase) -> void:
	var e3 := T.open("E3")
	var r := e3.steal()
	t.eq([r["why"], e3.practice.left, P.known_empty(e3.pool())], [H.X_EMPTY, 3, true], "E3: empty pool, nothing paid")
	t.eq(T.open("E3").hands(), [], "E3 before any request: nothing foretold")
	e3.finish()
	t.eq([_uids(e3.practice.won_loot), e3.verdict["gaps"]], [[31, 32, 33], ["paid", "kept"]], "E3: the loot is all still there (salve #33 included); short on chances and kept")
	var e2 := T.branches("E2")
	t.check(e2.size() > 0 and e2.all(func(x): return x["offers"][0].size() == 2), "E2 is judged by its own events (%d branches)" % e2.size())
	var noeye := T.open("E1", {"eye": false})
	noeye.steal()
	t.eq(noeye.offer().size(), 1, "no Eye: one shown")
	noeye.pick(String(noeye.offer()[0]))
	noeye.steal()
	noeye.pick(String(noeye.offer()[0]))
	noeye.finish()
	t.eq(noeye.verdict["ok"], not noeye.verdict["gaps"].has("target") and noeye.verdict["kept"] == 2, "no Eye: judged by what actually came up")
	var zero := T.open("E1", {"left": 0})
	t.eq([zero.steal()["why"], zero.practice.left], [H.X_LEFT, 0], "no chances: refused, nothing paid")
	zero.finish()
	t.eq(zero.verdict["gaps"], ["paid", "kept"], "no chances: settles without a pass")
	var third := T.route("E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["steal"]])
	t.eq([third.forced(), third.steal()["why"], third.practice.left], [true, "forced", 0], "the third steal caught: only the fight")
	third.finish()
	t.eq([third.verdict["ok"], third.verdict["gaps"], third.verdict["paid"]], [false, ["paid", "miss"], 3], "three paid: not exactly two, one caught")
	var sw := T.route("E1", [["steal"], ["pick", 11], ["finish"]])
	sw.next_hint()
	sw.switch_to("E3")
	t.eq([sw.enemy, sw.settled(), sw.hint_level, sw.practice.left, sw.hands()], ["E3", false, 0, 3, []], "switch sample: nothing left of the old one")
	t.eq(sw.switch_to("E9")["why"], T.X_SAMPLE, "unknown sample refused")
	var a := T.open("E1")
	a.steal()
	var b := T.open("E1")
	t.eq([b.practice.left, b.hands(), a.practice.left], [3, [], 2], "opening twice: two separate copies")


static func run_records(t: TestCase) -> void:
	var trial_ := T.route("E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["finish"]])
	t.eq(trial_.judge()["ok"], true, "untouched: passes")
	trial_.practice.log_lines = trial_.practice.log_lines.filter(func(l): return String(l[0]) != "steal")
	t.eq(trial_.judge()["gaps"], ["record"], "a steal missing from the log: no pass")
	trial_ = T.route("E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["finish"]])
	trial_.practice.won_loot.append(trial_.practice.won_loot[0].duplicate())
	t.check(trial_.judge()["gaps"].has("record"), "a won item listed twice: no pass")
	trial_ = T.route("E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12], ["finish"]])
	trial_.practice.left = 2
	t.check(trial_.judge()["gaps"].has("record"), "chances spent do not match the steals: no pass")
	trial_ = T.route("E1", [["steal"], ["pick", 11], ["steal"], ["pick", 12]])
	t.eq(trial_.judge()["gaps"], ["settle"], "before the win: not settled")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261217)
	var r0 := randi()
	seed(20261217)
	T.branches("E1")
	T.route("E3", [["steal"], ["finish"]])
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
	t.eq(_user_files(), files, "nothing under user:// changes")
