## MOD-52 借势升级供选到实际回耐：[Mod52MomentumGrowth] 把 MOD-31 升级实持的借势份数交 MOD-34 fix。
## A1：card.momentum 只挡新供选、不撤已持；dodge.lean 只挡回耐、不改候选；升级后旧方案被拒，已开战保持原值。
## A2：T22 两次必闪 + 一次普通概率闪避（third_4），零份、一份、两份与满耐对照；同一升级重复选、取消改选、两轮读回；
## 逐事件实回、应回、上限截掉的部分、下一击层数；关借势仍正常闪避。
## 战斗锁（QA-Entrust-Coverage MOD-52）：开战到结束不受理新的升级请求，已成交的只读回原结果。
## MOD-31 与原账本是临时配测（#1859），不在时只核「不伪造持牌」。
extends RefCounted

const G := preload("res://core/run/mod_52/mod52_momentum_growth.gd")
const K := preload("res://core/run/mod_34/mod34_feint_keys.gd")
const R := preload("res://core/run/mod_34/mod34_feint_rules.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const OFFER := "card.momentum"


static func _res(lean: bool = true) -> Dictionary:
	return K.resolve({K.LEAN_KEY: lean})


static func _cfg(offer: bool = true) -> Variant:
	return G.config31({} if offer else {OFFER: false})


static func _grow(s0: Dictionary, n: int, tag: String = "up") -> Dictionary:
	var s: Dictionary = s0
	for i in n:
		var id := "%s%d" % [tag, i]
		s = G.open_up(s, _cfg(), id)["state"]
		s = G.pick(s, _cfg(), id, G.CARD, "req:" + id)["state"]
	return s


## 按假退开战并送完 T22 third_4 的五个事件
static func _fight(s0: Dictionary, res: Dictionary, stamina: int = -1) -> Dictionary:
	var base := P07TrialDodge.start_of("base")
	if stamina >= 0:
		base["stamina"] = stamina
	var st := G.start(res, s0, G.ticket(res, s0, R.FEINT), base)
	var s: Dictionary = st["state"]
	for ev in P07TrialDodge.events_of("third_4"):
		s = G.send(s, ev)["state"]
	return s


static func run_alone(t: TestCase) -> void:
	if G.present():
		t.skip("MOD-31 present: the stand-alone check runs on the branch without it")
		return
	var s := G.fresh("run1")
	t.eq([G.copies(s), String(G.open_up(s, _cfg(), "u0")["why"])], [0, G.WHY_NO_LEDGER], "no ledger: zero copies, no upgrade, nothing faked")


static func run_offer(t: TestCase) -> void:
	if not G.present():
		t.skip("MOD-31 / action ledger not present (temporary test files from #1859)")
		return
	var s := G.fresh("run1")
	var o := G.open_up(s, _cfg(), "u0")
	t.check((o["res"]["offer"] as Array).has(G.CARD), "momentum offered")
	var p := G.pick(o["state"], _cfg(), "u0", G.CARD, "r0")
	t.eq(G.copies(p["state"]), 1, "picked: one copy")
	t.eq([bool(G.pick(p["state"], _cfg(), "u0", G.CARD, "r0")["ok"]), G.copies(G.pick(p["state"], _cfg(), "u0", G.CARD, "r0")["state"])], [true, 1], "same request again: same answer, no copy added")
	t.eq(bool(G.pick(p["state"], _cfg(), "u0", G.CARD, "r0b")["ok"]), false, "picking again on a done upgrade: refused")
	# 取消改选：开着的升级改选别的或跳过，份数不动
	var u1 := G.open_up(p["state"], _cfg(), "u1")
	var alt := G.pick(u1["state"], _cfg(), "u1", "seize", "r1")
	t.eq([bool(alt["ok"]), G.copies(alt["state"])], [true, 1], "choose another card instead: copies kept")
	t.eq([bool(G.skip(u1["state"], "u1")["ok"]), G.copies(G.skip(u1["state"], "u1")["state"])], [true, 1], "or skip")
	# 关供选：新开的不给，已持不撤；开着时开的旧选项被拒
	var off := G.open_up(p["state"], _cfg(false), "u2")
	t.eq([(off["res"]["offer"] as Array).has(G.CARD), G.copies(off["state"])], [false, 1], "offer off: not offered, held copy kept")
	var u3 := G.open_up(p["state"], _cfg(), "u3")
	t.eq(bool(G.pick(u3["state"], _cfg(false), "u3", G.CARD, "r3")["ok"]), false, "offer turned off after opening: old option refused")
	# 关效果：候选照旧
	t.check((G.open_up(p["state"], _cfg(), "u4")["res"]["offer"] as Array).has(G.CARD), "lean off does not touch the offer (offer reads only card.momentum)")
	# 两轮读回
	var two := _grow(G.fresh("run2"), 2)
	var b1: Array = G.round_trip(two, _cfg(false))
	var b2: Array = G.round_trip(b1[0], b1[1])
	t.eq([G.copies(b1[0]), G.copies(b2[0]), (b2[1] as Object).call("on", StringName(OFFER))], [2, 2, false], "two read-backs: copies 2, offer key kept off")


static func run_regain(t: TestCase) -> void:
	if not G.present():
		t.skip("MOD-31 / action ledger not present (temporary test files from #1859)")
		return
	var res := _res()
	# [份数, 起始耐力, 实回, 应回, 截掉, 结束耐力]
	var cases: Array = [[0, 4, 0, 0, 0, 4], [1, 4, 6, 9, 3, 10], [2, 4, 6, 18, 12, 10], [1, 10, 0, 9, 9, 10], [3, 1, 9, 27, 18, 10]]
	for c in cases:
		var f := _fight(_grow(G.fresh("run1"), int(c[0])), res, int(c[1]))
		var sm := G.summary(f)
		t.eq([int(sm["dodged"]), int(sm["sure"]), int(sm["chance"]), int(sm["regain"]), int(sm["want"]), int(sm["over"]), int(sm["stamina"])],
			[3, 2, 1, c[2], c[3], c[4], c[5]], "%d copies from %d/10" % [int(c[0]), int(c[1])])
		t.eq([int(sm["layers"]), int(sm["next"]), int(sm["draws"])], [0, 0, 1], "%d copies: chance dodge halves 1 layer to 0, next 0%%, one draw" % int(c[0]))
	# 逐事件（一份，4/10）
	var one := _fight(_grow(G.fresh("run1"), 1), res)
	var ev: Array = (one["rows"] as Array).map(func(r): return [String(r["id"]).trim_prefix("T22-"), String(r["src"]), int(r["stamina"]), int(r["want"]), int(r["over"]), int(r["stamina_now"])])
	t.eq(ev, [["A", D.SRC_SKIP, 0, 0, 0, 4], ["B", D.SRC_SURE, 3, 3, 0, 7], ["C", D.SRC_SKIP, 0, 0, 0, 7], ["D", D.SRC_SURE, 3, 3, 0, 10], ["E", D.SRC_CHANCE, 0, 3, 3, 10]], "per event: B and D sure +3, E chance capped")
	# 关借势：闪避照旧，不回耐
	var lo := G.summary(_fight(_grow(G.fresh("run1"), 2), _res(false)))
	t.eq([int(lo["dodged"]), int(lo["sure"]), int(lo["chance"]), int(lo["regain"]), int(lo["want"])], [3, 2, 1, 0, 0], "lean off: still dodges 3, no regain")


static func run_plan(t: TestCase) -> void:
	if not G.present():
		t.skip("MOD-31 / action ledger not present (temporary test files from #1859)")
		return
	var res := _res()
	var s := _grow(G.fresh("run1"), 1)
	var tk := G.ticket(res, s, R.FEINT)
	var up := _grow(s, 1, "late")
	t.eq(String(G.start(res, up, tk, P07TrialDodge.start_of("base"))["why"]), R.WHY_STALE, "upgraded after the ticket: old plan refused")
	t.eq(String(G.start(_res(false), s, tk, P07TrialDodge.start_of("base"))["why"]), R.WHY_STALE, "lean key changed after the ticket: refused")
	var st := G.start(res, s, tk, P07TrialDodge.start_of("base"))
	t.eq([bool(st["ok"]), int(st["res"]["lean"])], [true, 1], "fixed with one copy")
	# QA-Entrust-Coverage MOD-52: upgrades asked for during the fight are refused (was: taken, held 1 -> 3)
	var mid := _grow(st["state"], 2, "mid")
	t.eq([G.copies(mid), int(mid["plan"]["lean"]), mid == st["state"]], [1, 1, true], "upgrades asked during the fight: refused, still 1 held, state untouched")
	var b := G.send(mid, P07TrialDodge.events_of("third_4")[1])
	t.eq(int(b["res"]["stamina"]), 3, "this fight regains by 1 copy")
	t.eq(String(G.start(res, b["state"], G.ticket(res, b["state"], R.FEINT), {})["why"]), G.WHY_IN_FIGHT, "no second plan inside a fight")
	var next: Dictionary = _grow(G.end_fight(b["state"])["state"], 2, "mid")
	var st2 := G.start(res, next, G.ticket(res, next, R.FEINT), P07TrialDodge.start_of("base"))
	t.eq([int(st2["res"]["lean"]), int(st2["state"]["fights"])], [3, 2], "the same two upgrades after the fight: next fight reads 3 copies")
	var again := G.send(b["state"], P07TrialDodge.events_of("third_4")[1])
	t.eq([bool(again["res"]["replay"]), int(again["res"]["over"]), (again["state"]["rows"] as Array).size()], [true, 0, 1], "same event again: replay, not counted twice")


## QA-Entrust-Coverage MOD-52 战斗锁：开战成功到结束，开升级、选牌、跳过的新请求一律拒（WHY_IN_FIGHT），持牌、待领升级、账本与随机流不动；
## 已成交的同号升级重开、同一请求重选只读回原结果，不重发；开战前已待选的、战中来的升级都留到战后按实际选；存读两轮仍锁
static func run_fight_lock(t: TestCase) -> void:
	if not G.present():
		t.skip("MOD-31 / action ledger not present (temporary test files from #1859)")
		return
	var res := _res()
	var s := _grow(G.fresh("run1"), 1)
	s = G.open_up(s, _cfg(), "wait")["state"]     # 开战前已待选
	t.check(((s["ledger"]["ups"]["wait"]["offer"]) as Array).has(G.CARD), "pre-fight upgrade offers momentum")
	var st := G.start(res, s, G.ticket(res, s, R.FEINT), P07TrialDodge.start_of("base"))
	t.check(bool(st["ok"]) and int(st["res"]["lean"]) == 1, "fight starts with one copy")
	var f: Dictionary = st["state"]
	seed(5252)
	var r0 := randi()
	seed(5252)
	var asks := [
		["new upgrade opened", G.open_up(f, _cfg(), "mid")],
		["waiting upgrade picked", G.pick(f, _cfg(), "wait", G.CARD, "req:wait")],
		["waiting upgrade skipped", G.skip(f, "wait")],
		["new upgrade picked", G.pick(f, _cfg(), "mid", G.CARD, "req:mid")],
		["picked upgrade, new request", G.pick(f, _cfg(), "up0", G.CARD, "req:other")],
		["picked upgrade, empty request", G.pick(f, _cfg(), "up0", G.CARD, "")],
		["picked upgrade skipped", G.skip(f, "up0")],
	]
	for a in asks:
		var r: Dictionary = a[1]
		t.check(not bool(r["ok"]) and String(r["why"]) == G.WHY_IN_FIGHT and r["state"] == f, "in fight, %s: refused (%s), state untouched" % [a[0], r["why"]])
	t.eq(randi(), r0, "refusals draw nothing from the random stream")
	t.eq([G.copies(f), String(f["ledger"]["ups"]["wait"]["state"]), (f["ledger"]["ups"] as Dictionary).has("mid")], [1, "open", false],
		"held 1, the waiting upgrade still waits, nothing opened")
	# 已成交：只读回原结果
	var again := G.pick(f, _cfg(), "up0", G.CARD, "req:up0")
	t.check(bool(again["ok"]) and bool(again["res"]["replay"]) and again["state"] == f and G.copies(again["state"]) == 1, "same settled request: read back, no second copy")
	var reopen := G.open_up(f, _cfg(), "wait")
	t.check(bool(reopen["ok"]) and bool(reopen["res"]["replay"]) and reopen["state"] == f, "reopening the waiting upgrade: read back only")
	# 存读两轮仍锁
	var back: Array = G.round_trip(f, _cfg())
	back = G.round_trip(back[0], back[1])
	var f2: Dictionary = back[0]
	t.check(not (f2["fight"] as Dictionary).is_empty() and String(G.open_up(f2, back[1], "mid")["why"]) == G.WHY_IN_FIGHT
		and String(G.pick(f2, back[1], "wait", G.CARD, "req:wait")["why"]) == G.WHY_IN_FIGHT, "two save/load rounds: still in the fight, still locked")
	var b := G.send(f2, P07TrialDodge.events_of("third_4")[1])
	t.eq(int(b["res"]["stamina"]), 3, "this fight regains by 1 copy")
	# 战后按实际权益选
	var after: Dictionary = G.end_fight(b["state"])["state"]
	var p1 := G.pick(after, _cfg(), "wait", G.CARD, "req:wait")
	t.check(bool(p1["ok"]) and G.copies(p1["state"]) == 2, "after the fight the waiting upgrade is picked: 2 held")
	var o2 := G.open_up(p1["state"], _cfg(), "mid")
	var p2 := G.pick(o2["state"], _cfg(), "mid", G.CARD, "req:mid")
	t.check(bool(o2["ok"]) and bool(p2["ok"]) and G.copies(p2["state"]) == 3, "the upgrade refused in the fight is opened and picked after: 3 held")
	var sk := G.skip(G.open_up(after, _cfg(), "mid")["state"], "wait")
	t.check(bool(sk["ok"]) and G.copies(sk["state"]) == 1, "or skipped after the fight: still 1 held")
	var st3 := G.start(res, p2["state"], G.ticket(res, p2["state"], R.FEINT), P07TrialDodge.start_of("base"))
	t.eq([int(st3["res"]["lean"]), int(st3["state"]["fights"])], [3, 2], "next fight reads the 3 copies actually held")
