## P07-T21 A1 ([P07TrialLedger]): the card's table (other / keep x skip / rest), the goal judged from receipts and the
## carried things, the gap lines, the hints, the comparison from the same first fight, another sample order, and that
## nothing outside is touched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_ledger.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")


static func _v(c: Vector2i) -> Array:
	return [c.x, c.y]


static func _two(s: Dictionary) -> Dictionary:
	for _i in 2:
		s = T.confirm(s, L.A_STEAL)["state"]
		s = T.take(s)["state"]
		s = T.tidy(s)["state"]
	return s


static func run_table(t: TestCase) -> void:
	var rows := T.table(T.S_BASE)
	var got: Array = []
	for r in rows:
		got.append([_v(r["before"]), _v(r["after_two"]), _v(r["after"]), r["how"], r["met"]])
	t.eq(got, [
		[[2, 3], [0, 3], [0, 3], "", false],
		[[3, 3], [1, 3], [0, 3], L.A_SLIP, false],
		[[3, 4], [1, 4], [0, 4], L.A_SLIP, false],
		[[4, 4], [2, 4], [1, 4], L.A_SLIP, true],
	], "the card's table: only keep one back + rest reaches 1 after the slip")
	t.eq([rows[0]["gap"], rows[1]["gap"], rows[2]["gap"]], [T.G_SHORT, T.G_LEFT, T.G_LEFT], "gaps: cannot pay the slip / nothing left")
	var order := T.table(T.S_ORDER)
	t.eq([order[3]["met"], order[3]["held"]], [true, ["gravestone_shard", "silver_nugget"]], "the other list order: the same goal, the things in hand order")


static func run_flow(t: TestCase) -> void:
	var s := T.fresh()
	t.eq([_v(T.chances(s)), s["phase"], T.offer(s).has(C.C_KEEP)], [[2, 3], T.P_UP, true], "after the ambush and the win: 2/3, the upgrade offers keep one back")
	t.eq(T.confirm(s, L.A_STEAL)["why"], T.X_PHASE, "no steal before the upgrade and the rest")
	s = T.pick(s, C.C_KEEP)["state"]
	t.eq([_v(T.chances(s)), T.pick(s, C.C_LIGHT)["why"]], [[3, 4], C.X_PICKED], "keep one back: 3/4; the upgrade is done")
	s = T.rest(s)["state"]
	t.eq([_v(T.chances(s)), s["phase"]], [[4, 4], T.P_ENEMY], "the rest: 4/4, at the second enemy")
	var a := T.confirm(s, L.A_STEAL)
	t.eq([a["res"]["cost"], a["res"]["hand"], a["res"]["outcome"], _v(T.chances(a["state"]))], [1, 1, L.O_PICK, [3, 4]], "first hand lands: 1 paid")
	t.eq(T.confirm(a["state"], L.A_STEAL)["why"], L.X_BUSY, "no next hand before taking and tidying")
	s = T.tidy(T.take(a["state"])["state"])["state"]
	t.eq([s["carried"], T.judge(s)["gap"]], [["silver_nugget"], T.G_ITEMS], "one thing carried: one missing")
	s = T.tidy(T.take(T.confirm(s, L.A_STEAL)["state"])["state"])["state"]
	t.eq([s["carried"], _v(T.chances(s)), T.judge(s)["gap"], T.why_not(s, L.A_FREE)], [["silver_nugget", "gravestone_shard"], [2, 4], T.G_LEAVE, L.X_STOLEN], "both carried, 2/4, not left; the free escape is closed after a theft")
	s = T.confirm(s, L.A_SLIP)["state"]
	var j := T.judge(s)
	t.eq([j["met"], j["how"], j["left"], j["cap"], s["phase"]], [true, L.A_SLIP, 1, 4, T.P_OUT], "slipped away: 1/4, met")
	var tags: Array = []
	for row in s["steps"]:
		tags.append([row["tag"], row["cost"], row["left"], row["cap"]])
	t.eq(tags, [[L.A_AMBUSH, 1, 2, 3], ["won", 0, 2, 3], ["pick:keep", 0, 3, 4], ["rest", 0, 4, 4], ["enter", 0, 4, 4],
		[L.A_STEAL, 1, 3, 4], ["take", 0, 3, 4], ["tidy", 0, 3, 4], [L.A_STEAL, 1, 2, 4], ["take", 0, 2, 4], ["tidy", 0, 2, 4],
		[L.A_SLIP, 1, 1, 4]], "every step lists its cost, chances left and cap")


static func run_not_by_balance(t: TestCase) -> void:
	var s: Dictionary = T.rest(T.pick(T.fresh(), C.C_KEEP)["state"])["state"]
	var one: Dictionary = T.tidy(T.take(T.confirm(s, L.A_STEAL)["state"])["state"])["state"]
	var gone: Dictionary = T.confirm(one, L.A_SLIP)["state"]
	t.eq([T.judge(gone)["met"], T.judge(gone)["gap"], T.judge(gone)["left"]], [false, T.G_ITEMS, 2], "one thing and leave: chances do not make up for it")
	var both := _two(s)
	var dropped: Dictionary = T.confirm(T.drop(both, "silver_nugget")["state"], L.A_SLIP)["state"]
	t.eq([T.judge(dropped)["met"], T.judge(dropped)["gap"], T.judge(dropped)["held"]], [false, T.G_ITEMS, ["gravestone_shard"]], "a dropped thing does not count")
	var free: Dictionary = T.confirm(s, L.A_FREE)["state"]
	t.eq([T.judge(free)["gap"], T.judge(free)["how"]], [T.G_ITEMS, L.A_FREE], "the free route before any theft: no things")
	var fought: Dictionary = T.confirm(both, L.A_FIGHT)["state"]
	t.eq([T.judge(fought)["gap"], T.judge(fought)["how"]], [T.G_LEAVE, L.A_FIGHT], "fighting after both: not the slip")


static func run_text(t: TestCase) -> void:
	var s: Dictionary = T.plan(T.S_BASE, T.K_OTHER, true)["state"]
	t.eq(T.gap_text(s), "溜走后没有剩余，还差 1 次", "zh gap: one short")
	t.eq(T.hint(s, 1), "到第二个敌人前要有 4 次：两手各 1 次，溜走 1 次，再留 1 次", "hint 1: the key condition")
	t.eq(T.hint(s, 2, "en").begins_with("Keep One Back: cap and chances +1"), true, "hint 2: the two ways differ")
	var met: Dictionary = T.plan(T.S_BASE, T.K_KEEP, true)["state"]
	t.eq([T.hint(met, 1), T.gap_text(met)], ["", T.text("met")], "met: no hint")
	var short: Dictionary = T.plan(T.S_BASE, T.K_OTHER, false)["state"]
	t.eq(T.gap_text(short, "en"), "Both things carried, but only 0 chance left: the slip cannot be paid", "en gap: cannot pay")
	t.eq(T.gap_text(T.fresh(T.S_MISS)), T.text("no_goal"), "a practice sample shows no goal")
	for lang in ["zh", "en"]:
		for k in (T.TEXT["zh"] as Dictionary):
			t.eq((T.TEXT[lang] as Dictionary).has(k), true, "%s text %s" % [lang, k])


static func run_compare(t: TestCase) -> void:
	var s: Dictionary = T.plan(T.S_BASE, T.K_KEEP, true)["state"]
	var c := T.compare(s)
	t.eq([_v(c["base"]["after"]), c["base"]["met"], c["mine"]["left"], c["mine"]["met"]], [[0, 3], false, 1, true], "the same first fight, another card and the rest: 0/3 against 1/4")
	t.eq([c["base"]["steps"][0]["tag"], c["mine"]["steps"][0]["tag"]], [L.A_AMBUSH, L.A_AMBUSH], "both start from the same ambush")


static func run_clean(t: TestCase) -> void:
	var uid0 := ItemInstance._next_uid
	seed(20261221)
	var r0 := randi()
	seed(20261221)
	var s := T.fresh()
	var keep := s.duplicate(true)
	T.pick(s, C.C_KEEP)
	T.skip_up(s)
	T.table()
	t.eq(s, keep, "the state passed in is never changed")
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
