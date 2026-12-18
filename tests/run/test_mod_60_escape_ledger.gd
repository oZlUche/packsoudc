## MOD-60 逃跑去向交同一趟账本：[Mod60EscapeLedger] 在 48 的副本上判定，再按实际去向给 P07ActionLedger.request 一次。
## A1：两边事实一致才出可选行；免费逃与溜走记停留，概率逃与趁乱按 leave / battle 记 stay / battle，迎战记 battle；
## 演练余次只校验并照账本回写，只有溜走扣 1。
## A2：3/3 未偷免费逃不扣；实偷整理后余 2 禁免费逃、溜走余 1、零次拒溜走仍可迎战；85% 样例种子 222 掷 84 走、122 掷 85 转战斗；
## 两项逃跑开关交叉；选物中拒；确认前变更事实拒旧凭据；写失败重试与读回改键重放核判定数、扣次、首次实付资格与结清次数。
## 账本（#1859）与 MOD-30（#1856）是临时配测，不在时整组跳过。
extends RefCounted

const A := preload("res://core/run/mod_60/mod60_escape_ledger.gd")
const M := preload("res://core/run/mod_48/mod48_escape_menu.gd")
const K26 := preload("res://core/run/mod_26/mod26_chaos_keys.gd")


static func _ready(t: TestCase) -> bool:
	if not A.present():
		t.skip("ledger / MOD-30 not present (temporary test files from #1859, #1856)")
		return false
	return true


static func _keys26(on: bool) -> Dictionary:
	return K26.resolve({} if on else {K26.KEY: false})


static func _cfg(on: bool) -> Variant:
	return M.config30({} if on else {"action.escape": false})


static func _open(esc: bool = true, chaos: bool = true, o: Dictionary = {}) -> Mod60EscapeLedger:
	return A.open(_cfg(esc), _keys26(chaos), o)


static func _one_cell_key() -> String:
	for k in P07EscapeOddsPractice.loot_keys():
		if int(P07EscapeOddsPractice.loot_row(String(k))["cells"]) == 1:
			return String(k)
	return ""


## 轻装、带探头、另路实偷一件一格并整理回页
static func _stolen(a: Mod60EscapeLedger) -> Mod60EscapeLedger:
	a.m.p.pay_probe(1)
	a.steal(_one_cell_key())
	a.take()
	return a


static func _ids(a: Mod60EscapeLedger) -> Array:
	return a.rows().map(func(r): return String(r["id"]))


static func _why(a: Mod60EscapeLedger, id: String) -> String:
	return String(a.row(id).get("why", "-"))


static func run_free(t: TestCase) -> void:
	if not _ready(t):
		return
	var a := _open()
	t.eq(a.check(), "", "same trip: ledger and practice agree")
	t.eq([_why(a, "free"), int(a.row("free")["cost"])], ["", 0], "3/3 nothing stolen: free escape open, no cost")
	var r := a.submit(a.ticket("free"))
	t.eq([r["ok"], r["go"], r["outcome"], r["cost"], r["left"], int(a.s["left"]), a.m.p.left, int(a.s["spent"]), int(a.s["first_spend_up"])],
		[true, "leave", "stay", 0, 3, 3, 3, 0, -1], "free escape: stay, nothing paid, first spend still open")
	t.eq([String(a.s["enc"]["stage"]), String(a.s["enc"]["outcome"]), a.m.p.stage, a.judged], ["done", "stay", "escaped", 1], "one judgement, settled as stay")
	t.eq([a.settle()["ok"], a.settle()["why"], a.settles], [true, M.WHY_SETTLED, 1], "settled once")


static func run_slip(t: TestCase) -> void:
	if not _ready(t):
		return
	var a := _stolen(_open())
	t.eq([a.check(), int(a.s["left"]), a.m.p.left, int(a.s["first_spend_up"])], ["", 2, 2, 0], "real steal tidied: 2 left both sides, first spend taken by the steal")
	t.eq([_ids(a).has("free"), _why(a, "slip"), int(a.row("slip")["cost"])], [false, "", 1], "stolen: no free escape, slip costs 1")
	var lg: Variant = load(A.LEDGER)
	t.eq(String(lg.why_not(a.s, "free")), "stolen", "ledger refuses free once stolen")
	var r := a.submit(a.ticket("slip"))
	t.eq([r["go"], r["outcome"], r["cost"], r["left"], int(a.s["spent"]), a.m.p.left], ["leave", "stay", 1, 1, 2, 1], "slip: stay, ledger 1 left, practice follows")
	var z := _stolen(_open())
	z.s["left"] = 0
	z.m.p.left = 0
	t.eq([_why(z, "slip"), _why(z, "fight")], ["left", ""], "0 left: slip refused, fight still open")
	var f := z.submit(z.ticket("fight"))
	t.eq([f["go"], f["outcome"], f["cost"], int(z.s["left"])], ["battle", "battle", 0, 0], "fight goes to battle at 0")


static func run_rolls(t: TestCase) -> void:
	if not _ready(t):
		return
	for c in [[222, 84, "leave", "stay"], [122, 85, "battle", "battle"]]:
		var a := _stolen(_open(true, true, {"seed": int(c[0])}))
		t.eq(int(a.row("chaos")["pct"]), 85, "one-cell light load with probe: 85")
		var r := a.submit(a.ticket("chaos"))
		t.eq([r["pct"], r["roll"], r["go"], r["outcome"], r["cost"], int(a.s["left"])], [85, c[1], c[2], c[3], 0, 2], "seed %d rolls %d" % [int(c[0]), int(c[1])])
		t.eq([(a.m.p.try_state["tries"] as Dictionary).size(), a.judged, (a.s["enc"]["tried"] as Array)], [1, 1, ["chaos"]], "one roll, one judgement")
	var o := _open(true, true, {"role": "other"})
	var fr := o.submit(o.ticket("flee"))
	t.eq([fr["ok"], fr["outcome"] in ["stay", "battle"], o.m.draws, int(o.s["left"])], [true, true, 1, 3], "other hero: flee rolls once, nothing paid")


static func run_combos(t: TestCase) -> void:
	if not _ready(t):
		return
	for esc in [true, false]:
		for chaos in [true, false]:
			var a := _stolen(_open(esc, chaos))
			var ids := _ids(a)
			var tag := "escape %s chaos %s" % [esc, chaos]
			t.eq([ids.has("slip"), ids.has("chaos"), _why(a, "fight")], [esc, chaos, ""], tag + ": own row leaves, fight stays")
			if esc:
				t.eq(a.submit(a.ticket("slip"))["left"], 1, tag + ": slip costs 1")
			elif chaos:
				t.eq([a.submit(a.ticket("chaos"))["cost"], int(a.s["left"])], [0, 2], tag + ": chaos free")
			else:
				t.eq(a.submit(a.ticket("fight"))["outcome"], "battle", tag + ": fight")


static func run_busy_stale(t: TestCase) -> void:
	if not _ready(t):
		return
	var a := _open()
	a.m.p.pay_probe(1)
	a.steal(_one_cell_key())
	t.eq([a.check(), _why(a, "chaos") != "", _why(a, "fight") != "", a.ticket("slip")], ["", true, true, {}], "picking: nothing goes")
	a.took_only()
	t.eq([a.m.p.stage, _why(a, "slip")], ["page", "busy"], "still tidying in the ledger: busy")
	a.tidied()
	var tk := a.ticket("slip")
	a.drop(_one_cell_key())
	var r := a.submit(tk)
	t.eq([r["ok"], r["why"], int(a.s["left"]), a.judged], [false, A.WHY_STALE, 2, 0], "load changed before confirm: old ticket refused, nothing paid")
	var b := _stolen(_open())
	var tb := b.ticket("chaos")
	b.m.p.left = 1
	t.eq([b.submit(tb)["why"], _why(b, "fight")], [A.WHY_MISMATCH + "left", A.WHY_MISMATCH + "left"], "practice chances differ from ledger: refused")


static func run_write_replay(t: TestCase) -> void:
	if not _ready(t):
		return
	var a := _stolen(_open(true, true, {"seed": 122}))
	var tk := a.ticket("slip")
	var w := a.submit(tk, false)
	t.eq([w["ok"], w["why"], int(a.s["left"]), int(a.s["spent"]), a.judged, a.m.p.stage], [false, "write", 2, 1, 0, "page"], "write failed: nothing paid, page kept")
	var r := a.submit(tk)
	t.eq([r["ok"], r["left"], int(a.s["spent"]), int(a.s["first_spend_up"]), a.judged], [true, 1, 2, 0, 1], "retry: paid once")
	# 趁乱：写失败后同一凭据再发，取样同一个数
	var c := _stolen(_open(true, true, {"seed": 122}))
	var tc := c.ticket("chaos")
	c.submit(tc, false)
	var rc := c.submit(tc)
	t.eq([rc["roll"], rc["outcome"], (c.m.p.try_state["tries"] as Dictionary).size(), c.judged], [85, "battle", 1, 1], "chaos retry: same roll, one try kept")
	# 两轮存读，读回改键：同一请求回原回执
	var d := A.from_dict(c.to_dict(), _cfg(false), _keys26(false))
	d = A.from_dict(d.to_dict(), _cfg(false), _keys26(false))
	var again := d.submit(tc)
	t.eq([again["ok"], again["replay"], again["roll"], again["outcome"], int(d.s["left"]), d.judged], [true, true, 85, "battle", 2, 1], "read back with keys off: same receipt, no new roll or charge")
	t.eq(d.submit(d.ticket("fight") if not d.ticket("fight").is_empty() else {"id": "fight", "lreq": String(tc["lreq"])})["why"],
		A.WHY_OTHER_ACT, "same request id with another act: refused")
	t.eq([d.settle()["ok"], d.settle()["ok"], d.settles], [true, false, 1], "settled once after read back")
	var e := A.from_dict(d.to_dict(), _cfg(true), _keys26(true))
	t.eq([e.settle()["ok"], e.settles, e.judged], [false, 1, 1], "second read back: still settled once")
