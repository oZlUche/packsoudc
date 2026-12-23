## P07-T21 A2 ([P07TrialLedger]): one action, one entry. Keep one back hidden after a first fight that spent nothing;
## pick and skip exclusive and never granted twice; a full rest keeps nothing, the same rest resent gives nothing, a
## cancelled rest gives nothing; no next hand before taking and tidying; a missed second hand is charged, keeps the
## first thing and forces the fight; an empty pool charges nothing; a resend, a stale request, a failed write and a
## read-back keep the books; a retry starts from the same start; after the slip, the same enemy again lets the free
## escape through and keeps what was taken; a new trip is back at 3/3.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_ledger.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")


static func _v(c: Vector2i) -> Array:
	return [c.x, c.y]


static func _hand(s: Dictionary) -> Dictionary:
	return T.tidy(T.take(T.confirm(s, L.A_STEAL)["state"])["state"])["state"]


static func _ready_at_e2(sample: String = T.S_BASE) -> Dictionary:
	return T.rest(T.pick(T.fresh(sample), C.C_KEEP)["state"])["state"]


static func run_upgrade(t: TestCase) -> void:
	var plain := T.fresh(T.S_PLAIN)
	t.eq([_v(T.chances(plain)), T.offer(plain).has(C.C_KEEP), T.pick(plain, C.C_KEEP)["why"]], [[3, 3], false, C.X_NOT_OFFERED], "a first fight that spent nothing: keep one back is not offered")
	var s := T.fresh()
	var picked: Dictionary = T.pick(s, C.C_KEEP)["state"]
	t.eq([T.skip_up(picked)["why"], _v(T.chances(picked))], [C.X_PICKED, [3, 4]], "picked: skipping is refused")
	var again := T.pick(picked, C.C_KEEP)
	t.eq([again["res"].get("replay", false), _v(T.chances(again["state"])), (again["state"]["steps"] as Array).size()], [true, [3, 4], (picked["steps"] as Array).size()], "the same pick again: the first answer, nothing granted again")
	var back: Dictionary = T.read_back(picked)["state"]
	t.eq([back == picked, T.pick(back, C.C_KEEP)["res"].get("replay", false), _v(T.chances(T.pick(back, C.C_KEEP)["state"]))], [true, true, [3, 4]], "read back: the same state, no second grant")
	var skipped: Dictionary = T.skip_up(s)["state"]
	t.eq([T.pick(skipped, C.C_KEEP)["why"], _v(T.chances(skipped))], [C.X_SKIPPED, [2, 3]], "skipped: picking is refused")


static func run_rest(t: TestCase) -> void:
	var full: Dictionary = T.pick(T.fresh(T.S_PLAIN), C.C_LIGHT)["state"]
	var r := T.rest(full)
	t.eq([r["res"]["gained"], _v(T.chances(r["state"]))], [0, [3, 3]], "a rest at full: nothing gained, nothing kept for later")
	var s: Dictionary = T.pick(T.fresh(), C.C_KEEP)["state"]
	var c := T.rest(s, true)
	t.eq([c["ok"], c["why"], _v(T.chances(c["state"])), c["state"]["phase"]], [false, L.X_CANCELLED, [3, 4], T.P_REST], "a cancelled rest: nothing back, the choice stays open")
	var rested: Dictionary = T.rest(s)["state"]
	var again := T.rest_again(rested)
	t.eq([again["why"], _v(T.chances(again["state"]))], [L.X_REST_SEEN, [4, 4]], "the same rest settlement resent: nothing more")
	var spent := _hand(rested)
	t.eq([T.rest_again(spent)["why"], _v(T.chances(T.rest_again(spent)["state"]))], [L.X_REST_SEEN, [3, 4]], "resent after a spend: still nothing")


static func run_hands(t: TestCase) -> void:
	var s := _ready_at_e2()
	var a := T.confirm(s, L.A_STEAL)
	var pick: Dictionary = a["state"]
	t.eq([T.confirm(pick, L.A_STEAL)["why"], T.confirm(pick, L.A_SLIP)["why"]], [L.X_BUSY, L.X_BUSY], "while picking: no next hand, no slip")
	var tidy: Dictionary = T.take(pick)["state"]
	t.eq([T.confirm(tidy, L.A_STEAL)["why"], _v(T.chances(tidy))], [L.X_BUSY, [3, 4]], "while tidying: no next hand")
	var miss := _ready_at_e2(T.S_MISS)
	miss = _hand(miss)
	var m := T.confirm(miss, L.A_STEAL)
	var caught: Dictionary = m["state"]
	t.eq([m["res"]["cost"], m["res"]["outcome"], _v(T.chances(caught)), caught["carried"], T.why_not(caught, L.A_SLIP), T.why_not(caught, L.A_FIGHT)],
		[1, L.O_FORCED, [2, 4], ["silver_nugget"], L.X_FORCED, T.X_OK], "the second hand misses: charged, the first thing kept, only the fight")
	t.eq([T.judge(caught)["how"], T.gap_text(caught)], [L.ST_FORCED, T.text("no_goal")], "caught: judged as forced, practice sample")
	var empty := _hand(_ready_at_e2(T.S_EMPTY))
	var e := T.confirm(empty, L.A_STEAL)
	t.eq([e["ok"], e["why"], _v(T.chances(e["state"])), T.why_not(e["state"], L.A_STEAL)], [false, L.X_EMPTY, [3, 4], L.X_EMPTY], "an empty pool: nothing charged, stealing greyed from now on")


static func run_receipts(t: TestCase) -> void:
	var s := _ready_at_e2()
	var one: Dictionary = T.confirm(s, L.A_STEAL)["state"]
	var re := T.resend(one)
	t.eq([re["res"]["replay"], _v(T.chances(re["state"])), re["state"]["led"] == one["led"]], [true, [3, 4], true], "the same request again: its first answer, charged once")
	var tidied: Dictionary = T.tidy(T.take(one)["state"])["state"]
	var back: Dictionary = T.read_back(tidied)["state"]
	t.eq([back == tidied, T.resend(back)["res"]["replay"], _v(T.chances(T.resend(back)["state"]))], [true, true, [3, 4]], "read back after tidying: the same books, the old request still answers once")
	var stale := T.send_stale(tidied, L.A_STEAL)
	t.eq([stale["why"], stale["state"]["led"] == tidied["led"]], [L.X_STALE, true], "a request from before the change: stale, nothing changes")
	var armed: Dictionary = T.fail_next(tidied)["state"]
	var w := T.confirm(armed, L.A_STEAL)
	t.eq([w["why"], _v(T.chances(w["state"])), w["state"]["led"] == tidied["led"], w["state"]["fail"]], [T.X_WRITE, [3, 4], true, false], "a failed write: the old books, nothing paid")
	var ok := T.confirm(w["state"], L.A_STEAL)
	t.eq([ok["res"]["hand"], _v(T.chances(ok["state"]))], [2, [2, 4]], "sent again after the failure: hand 2, paid once")
	var retry: Dictionary = T.reset(ok["state"])["state"]
	t.eq([retry == T.fresh(), _v(T.chances(retry))], [true, [2, 3]], "a retry starts from the same first fight, not on the old books")
	var other: Dictionary = T.switch(ok["state"], T.S_ORDER)["state"]
	t.eq([other["sample"], other["carried"], _v(T.chances(other))], [T.S_ORDER, [], [2, 3]], "another sample: a fresh start")


static func run_after(t: TestCase) -> void:
	var s := _hand(_hand(_ready_at_e2()))
	var out: Dictionary = T.confirm(s, L.A_SLIP)["state"]
	var again := T.rechallenge(out)
	var s2: Dictionary = again["state"]
	t.eq([again["ok"], s2["phase"], int(L.enc(s2["led"])["no"]), T.why_not(s2, L.A_FREE), L.enemy(s2["led"], T.E2)["taken"], T.pool(s2)],
		[true, T.P_ENEMY, 3, T.X_OK, ["silver_nugget", "gravestone_shard"], []], "the same enemy again: a new encounter, the free escape open, what was taken stays taken")
	var free: Dictionary = T.confirm(s2, L.A_FREE)["state"]
	t.eq([_v(T.chances(free)), T.judge(free)["met"], T.judge(free)["enc"]], [[1, 4], true, 2], "the free escape: nothing paid; the slip's encounter still met")
	var trip: Dictionary = T.new_trip(free)["state"]
	t.eq([_v(T.chances(trip)), C.copies(trip["led"], C.C_KEEP)], [[3, 3], 0], "a new trip: back at 3/3")


## Codex T21 A1 ruling 3: the first paid slip locks its encounter, the things still carried then, the pay and the
## chances; a later encounter neither fills the gap nor overwrites the result
static func run_lock(t: TestCase) -> void:
	var one: Dictionary = T.confirm(_hand(_ready_at_e2()), L.A_SLIP)["state"]
	t.eq([one["locked"]["enc"], one["locked"]["held"], one["locked"]["left"], T.judge(one)["gap"]], [2, ["silver_nugget"], 2, T.G_ITEMS], "one thing, slipped: locked with 2 left, one missing")
	var again: Dictionary = T.rechallenge(one)["state"]
	again = _hand(again)
	var two: Dictionary = T.confirm(again, L.A_SLIP)["state"]
	var j := T.judge(two)
	t.eq([j["enc"], j["held"], j["left"], j["gap"], (two["carried"] as Array).size()], [2, ["silver_nugget"], 2, T.G_ITEMS, 2], "a new encounter's thing fills no gap; the first slip's lock stays")
	var met: Dictionary = T.confirm(_hand(_hand(_ready_at_e2())), L.A_SLIP)["state"]
	var later: Dictionary = T.confirm(T.rechallenge(met)["state"], L.A_FREE)["state"]
	t.eq([T.judge(later)["met"], T.judge(later)["left"], later["locked"] == met["locked"]], [true, 1, true], "met stays met after coming back")


static func run_clean(t: TestCase) -> void:
	var uid0 := ItemInstance._next_uid
	seed(20261222)
	var r0 := randi()
	seed(20261222)
	var s := _ready_at_e2(T.S_MISS)
	var keep := s.duplicate(true)
	T.confirm(s, L.A_STEAL)
	T.fail_next(s)
	T.read_back(s)
	t.eq(s, keep, "the state passed in is never changed")
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
