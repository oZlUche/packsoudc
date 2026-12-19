## P07-T27 A1 ([P07TrialCasework]): the card's table (0..3 copies, insight / plain), the goal judged on the confirmed
## second hand, the gap lines, the hints, the same start for every plan, and that nothing outside is touched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_casework.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")


static func run_table(t: TestCase) -> void:
	var got: Array = []
	for r in T.table(T.S_INSIGHT):
		got.append([r["case"], r["quote"], r["pct"], r["gap"], r["met"], r["left"]])
	t.eq(got, [
		[0, 70, 70, T.G_SHORT, false, 1],
		[1, 80, 80, T.G_SHORT, false, 1],
		[2, 90, 90, T.G_NONE, true, 1],
		[3, 95, 95, T.G_SPENT, false, 1],
	], "insight: 70 / 80 / 90 / 95, only 2 copies meet the goal; a hand pays 1 hit or miss")
	var plain: Array = []
	for r in T.table(T.S_PLAIN):
		plain.append([r["quote"], r["met"]])
	t.eq(plain, [[70, false], [75, false], [80, false], [85, false]], "no insight: 70 / 75 / 80 / 85, no goal")
	t.eq([T.fewest(true), T.fewest(false)], [2, -1], "the fewest copies for 90: 2 with insight, none without")


static func run_same_start(t: TestCase) -> void:
	var firsts := {}
	for n in 4:
		var p := T.plan(T.S_INSIGHT, n)
		firsts[p["first"]] = true
		var r := T.second(p["state"])
		t.eq(int(r["pct"]), H.pct(2, n, true), "the receipt's rate is L2-15's own (%d copies)" % n)
	t.eq(firsts.size(), 1, "every plan starts from the same first thing")
	var a: Dictionary = T.plan(T.S_INSIGHT, 0)["state"]
	var b: Dictionary = T.plan(T.S_INSIGHT, 3)["state"]
	t.eq([a["seed"], (a["pool"] as Dictionary)["seed"]], [b["seed"], (b["pool"] as Dictionary)["seed"]], "same seed, same batch")


static func run_flow(t: TestCase) -> void:
	var s := T.fresh()
	t.eq([T.judge(s)["gap"], T.judge(s)["met"]], [T.G_UNTRIED, false], "nothing is met before a hand")
	s = T.set_case(s, 2)["state"]
	t.eq(T.quote(s), 100, "the first hand quotes 100")
	var r := T.steal(s)
	t.check(bool(r["ok"]), "the first hand goes")
	s = r["state"]
	t.eq([s["phase"], s["left"]], [T.P_FIRST, 2], "first hand landed, 1 paid")
	t.eq(T.set_case(s, 3)["why"], T.X_PHASE, "copies are fixed once the first hand went")
	t.eq(T.steal(s)["why"], H.X_BUSY, "the second hand waits for the pick")
	s = T.pick(s, String(T.offer(s)[0]))["state"]
	t.eq([s["phase"], T.quote(s)], [T.P_QUOTE, 90], "the second hand's quote: 90 with insight and 2 copies")
	t.eq(T.judge(s)["gap"], T.G_UNTRIED, "the quote alone is not the goal")
	s = T.steal(s)["state"]
	var j := T.judge(s)
	t.eq([j["pct"], j["gap"], j["met"], s["left"]], [90, T.G_NONE, true, 1], "confirmed at 90 with 2: met")
	t.check(T.hit_text(s) != "", "the steal's outcome is told apart")
	t.eq(T.set_case(T.fresh(), 4)["why"], T.X_CASE, "4 copies are refused")
	t.eq(T.switch(s, "nope")["why"], T.X_SAMPLE, "unknown sample refused")


static func run_lines(t: TestCase) -> void:
	var short: Dictionary = T.plan(T.S_INSIGHT, 1)["state"]
	t.eq(T.gap_text(short), "第二手 80%，还差 10 个百分点", "short line")
	var spent: Dictionary = T.plan(T.S_INSIGHT, 3)["state"]
	t.eq(T.gap_text(spent), "第二手 95% 够了，但多花了 1 份踩点", "spent line")
	var met: Dictionary = T.plan(T.S_INSIGHT, 2)["state"]
	t.eq(T.gap_text(met), "达成：第二手 90%，只用 2 份踩点", "met line")
	t.eq(T.gap_text(T.plan(T.S_PLAIN, 3)["state"]), T.text("no_goal"), "plain has no goal")
	t.eq(T.hint(short, 1), "第二手还差 10 个百分点才到 90%", "hint 1: points short")
	t.eq(T.hint(spent, 1), "少带 1 份踩点也够", "hint 1: copies over")
	t.eq(T.hint(T.fresh(), 1), "先把第二手偷出去，再看差多少", "hint 1 before the second hand")
	t.eq(T.hint(short, 2), "第二手本是 70%；有洞察时每份踩点 +10，没洞察 +5，最高 95%", "hint 2: bonus and cap")
	var c := T.compare(met)
	t.eq([c["plain"]["case"], c["plain"]["pct"], c["chosen"]["pct"], c["plain"]["first"] == c["chosen"]["first"]], [0, 70, 90, true],
		"compare: plain 0 copies beside the chosen, the same first thing")
	t.eq(T.compare(T.fresh(T.S_INSIGHT, 2))["chosen"]["done"], false, "compare before the second hand: not done")
	t.eq([T.hint(met, 1), T.hint(met, 2)], ["", ""], "no hints once met")
	t.eq(T.gap_text(spent, "en"), "Second hand 95% is enough, but 1 Case the Mark more than needed", "en line")


static func run_pure(t: TestCase) -> void:
	var s := T.fresh(T.S_INSIGHT, 2)
	var before := s.duplicate(true)
	T.steal(s)
	T.set_case(s, 1)
	T.read_back(s)
	t.eq(s, before, "operations never change the state given")
	var p: Dictionary = T.plan(T.S_INSIGHT, 2)["state"]
	t.eq(T.read_back(p)["state"], p, "read back: the same state")
	t.check(not T.item_name(p, String(T.offer(T.steal(T.fresh())["state"])[0])).is_empty(), "item names")
