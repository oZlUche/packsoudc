## MOD-52 借势升级供选到实际回耐：[Mod52MomentumGrowth] 把 MOD-31 升级实持的借势份数交 MOD-34 fix。
## A1：card.momentum 只挡新供选、不撤已持；dodge.lean 只挡回耐、不改候选；升级后旧方案被拒，已开战保持原值。
## A2：T22 两次必闪 + 一次普通概率闪避（third_4），零份、一份、两份与满耐对照；同一升级重复选、取消改选、两轮读回；
## 逐事件实回、应回、上限截掉的部分、下一击层数；关借势仍正常闪避。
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
	var mid := _grow(st["state"], 2, "mid")
	t.eq([G.copies(mid), int(mid["plan"]["lean"])], [3, 1], "upgrades during the fight: this fight keeps 1")
	var b := G.send(mid, P07TrialDodge.events_of("third_4")[1])
	t.eq(int(b["res"]["stamina"]), 3, "this fight regains by 1 copy")
	t.eq(String(G.start(res, b["state"], G.ticket(res, b["state"], R.FEINT), {})["why"]), G.WHY_IN_FIGHT, "no second plan inside a fight")
	var next: Dictionary = G.end_fight(b["state"])["state"]
	var st2 := G.start(res, next, G.ticket(res, next, R.FEINT), P07TrialDodge.start_of("base"))
	t.eq([int(st2["res"]["lean"]), int(st2["state"]["fights"])], [3, 2], "next fight reads 3 copies")
	var again := G.send(b["state"], P07TrialDodge.events_of("third_4")[1])
	t.eq([bool(again["res"]["replay"]), int(again["res"]["over"]), (again["state"]["rows"] as Array).size()], [true, 0, 1], "same event again: replay, not counted twice")
