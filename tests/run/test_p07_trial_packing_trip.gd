## P07-T11 A2 core ([P07TrialPacking] full sample, [P07TrialPackingTrip]): same-kind, empty and other-kind swaps;
## every bag cell taken then taking C off (the preview says what has no spot, cancelling and the refusal keep every
## good, swapping in place still works); the departure plan before setting out; set out, save and read back, extract on
## L2-18's trip copy with the ledger (goods, lent bags taken back, the lent B returned at setting out, own bags back to
## the rack) checked number by number; the start against the choice (three lent bags along against A and C only);
## settling again, reading back after settling, the next trip's new loans; undo, back to the plan and reopening without
## new numbers, and the caller's state never written.
extends RefCounted

const P := preload("res://core/run/faith/p07_trial_packing.gd")
const PT := preload("res://core/run/faith/p07_trial_packing_trip.gd")
const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")

const OWN1 := 9001
const OWN2 := 9002
const BOUGHT := 9007


static func _after(t: TestCase, r: Dictionary, msg: String) -> Dictionary:
	t.check(bool(r["ok"]), "%s (why %s)" % [msg, r["why"]])
	return r["state"]


static func _no(t: TestCase, s: Dictionary, r: Dictionary, why: String, msg: String) -> void:
	t.eq([bool(r["ok"]), String(r["why"])], [false, why], msg)
	t.check(r["state"] == s, msg + "：状态一字不差")


static func _swapped(t: TestCase) -> Dictionary:
	return _after(t, P.swap(P.fresh(), "B", OWN1), "换 B ← 自有 1 号")


static func run_full_sample(t: TestCase) -> void:
	t.begin("P07-T11 · 满盘样本：三只包都填满，卸 C 预览说明放不下，取消与拒绝都不丢货；原地同款换包照常")
	var s := P.fresh(P.S_FULL)
	var r := P.look(s)
	t.eq([r["room"], int(r["need"]), r["gaps"]], [{"raw": 22, "used": 22, "free": 0, "real_free": 0}, 0, [P.G_B_LOAN]],
		"22 格全占，目标里的空格以起点 0 为准")
	t.eq(P.rack(s).map(func(e): return [e["uid"], String(e["id"]), e["no"]]),
		[[OWN1, "bag_leather", 1], [OWN2, "bag_leather", 2], [BOUGHT, "bag_small", 3]], "包架：两只首赠皮革包，另有自购小包 3 号")
	t.eq((s["acc"]["bought"] as Array), [BOUGHT], "小包记为自购")
	t.eq((s["made"] as Array).map(func(m): return [int(m["uid"]), String(m["id"]), String(m["src"])]),
		[[9003, "shortsword", "store"], [9004, "salve", "store"], [9008, "copper_ingot", "made"], [9009, "beast_hide", "made"],
		[9006, "ration", "store"], [9010, "chain_mail", "made"], [9005, "bandage", "store"], [9011, "copper_ingot", "made"]],
		"货物：仓库原编号优先，不够的先构造进仓库副本再摆上")
	t.eq(P.highlight(r, "C")["items"], [9004, 9005, 9011], "C 里三件")
	var was := P.copy(s)
	var pv := P.unload_preview(s, "C")
	t.eq([pv["ok"], pv["why"], (pv["stuck"] as Array).map(func(e): return int(e["uid"]))], [false, L.WHY_NO_ROOM, [9004, 9005, 9011]],
		"卸 C 预览：三件都没处放")
	t.check(s == was, "预览之后（相当于取消）什么都没变")
	_no(t, s, P.unload(s, "C"), L.WHY_NO_ROOM, "真的卸 C：拒绝")
	_no(t, s, P.unload(s, "B"), L.WHY_NO_ROOM, "卸 B 也放不下")
	var c := _after(t, P.swap(s, "C", BOUGHT), "C 原地换自购小包")
	var rc := P.look(c)
	t.eq([P.slot_row(rc, "C")["kind"], P.slot_row(rc, "C")["uid"], P.slot_row(rc, "C")["holds"], rc["goods_ok"], rc["room"]["free"]],
		[L.OWN, BOUGHT, [9004, 9005, 9011], true, 0], "原地换：C 里的三件原地不动")
	t.eq(rc["gaps"], [P.G_B_LOAN, P.G_KEEP], "但 C 不该换，B 还是借的")
	_no(t, s, P.swap(s, "B", BOUGHT), L.WHY_OTHER_DEF, "B 换小包：异款拒绝")
	var b := _after(t, P.swap(s, "B", OWN2), "B 原地换自有 2 号")
	t.eq(P.sig(P.look(b)), "A=loan B=own2 C=loan sword=A+B free=0 met", "满盘也能原位换达标")


static func run_kinds(t: TestCase) -> void:
	t.begin("P07-T11 · 同款替换、空包替换保留正确实例；异款替换拒绝且原盘不动")
	var s := P.fresh()
	var same := _swapped(t)
	t.eq([P._slot_entry(P.lay_of(same), "B")["uid"], P.look(same)["goods"].map(func(g): return [g["uid"], g["at"]])],
		[OWN1, [[P.SWORD_UID, Vector2i(2, 1)], [P.SALVE_UID, Vector2i(6, 1)]]], "同款：B 是 9001，货物原地")
	var empty := _after(t, P.move(s, P.SWORD_UID, P.SWORD_IN_A, 1), "剑先挪进 A")
	t.eq(P.slot_row(P.look(empty), "B")["holds"], [], "B 成了空包")
	empty = _after(t, P.swap(empty, "B", OWN2), "空包替换")
	var lay := P.lay_of(empty)
	t.eq([P._slot_entry(lay, "B")["uid"], (lay["off"] as Array).map(func(e): return String(e["loan"]))], [OWN2, ["t1:B"]],
		"空包：B 是 9002，借包 B 回准备页")
	var full := P.fresh(P.S_FULL)
	_no(t, full, P.swap(full, "C", OWN1), L.WHY_OTHER_DEF, "小包槽换皮革包：拒绝")


static func run_plan_depart(t: TestCase) -> void:
	t.begin("P07-T11 · 出发前列明带什么、留什么；出发、存读、撤离后按编号对账：先两件货，再随行借包收回、没带的 B、自有包回架")
	var start := PT.plan(P.fresh())
	t.eq([start["carry"].map(func(e): return [e["slot"], e["kind"]]), start["left"], start["rack"].map(func(e): return e["no"])],
		[[["A", L.LOAN], ["B", L.LOAN], ["C", L.LOAN]], [], [1, 2]], "原样：三只借包都带，包架两只都留着")
	var s := _swapped(t)
	var p := PT.plan(s)
	t.eq([p["carry"].map(func(e): return [e["slot"], e["kind"], e["no"]]), p["left"].map(func(e): return [e["slot"], e["loan"]]),
		p["rack"].map(func(e): return e["no"]), p["goods"].map(func(e): return e["uid"])],
		[[["A", L.LOAN, 0], ["B", L.OWN, 1], ["C", L.LOAN, 0]], [["B", "t1:B"]], [2], [P.SWORD_UID, P.SALVE_UID]],
		"换后：带 A 借、B 自有 1 号、C 借；借包 B 留在准备页；包架留 2 号；带两件货")
	var b_loan := int((P.lay_of(s)["off"] as Array)[0]["uid"])
	var d := _after(t, PT.depart(s), "出发")
	var acc: Dictionary = d["acc"]
	t.eq([PT.phase(d), (acc["issues"] as Array).size(), (acc["issues"][0]["loans"] as Array).map(func(e): return String(e["slot"])),
		(acc["issues"][0]["left"] as Array).map(func(e): return int(e["uid"]))], [T.RUN, 1, ["A", "C"], [b_loan]],
		"出借记录一条：随行 A、C；B 当场归还")
	t.eq([(acc["rack"] as Array).map(func(e): return int(e["uid"])), (acc["store"] as Array).map(func(e): return int(e["uid"]))],
		[[OWN2], [9005, 9006]], "1 号离开包架，两件货离开仓库副本")
	t.eq(d["before"], s["acc"], "出发前的账号副本留作对账")
	_no(t, d, P.swap(d, "A", OWN2), L.WHY_NOT_PREP, "出发后不能再换包")
	var sl := _after(t, PT.save_load(d), "存档并读回")
	t.eq(P.lay_of(sl)["bags"], P.lay_of(d)["bags"], "读回：同样的包和身份")
	var x := _after(t, PT.extract(sl), "撤离")
	var led := PT.ledger(x["rows"])
	t.eq(led.map(func(r): return [r["group"], int(r["uid"]), String(r["to"])]),
		[[PT.ROW_GOODS, P.SWORD_UID, T.TO_STORE], [PT.ROW_GOODS, P.SALVE_UID, T.TO_STORE],
		[PT.ROW_LOAN, L.LOAN_UID + 1, T.TO_RECOVER], [PT.ROW_LOAN, L.LOAN_UID + 3, T.TO_RECOVER],
		[PT.ROW_LEFT, b_loan, T.TO_LEFT], [PT.ROW_OWN, OWN1, T.TO_RACK]], "账目顺序：两件货 → 收回 A、C → 没带的 B → 1 号回架")
	var c := PT.check(x)
	t.check(PT.check_empty(c), "逐号对账没有差异：%s" % c)
	acc = x["acc"]
	t.eq([(acc["rack"] as Array).map(func(e): return int(e["uid"])), (acc["store"] as Array).map(func(e): return int(e["uid"]))],
		[[OWN2, OWN1], [9005, 9006, P.SWORD_UID, P.SALVE_UID]], "两只首赠都在包架，仓库各一件，没有复制")
	t.eq((acc["back"] as Array).map(func(e): return [int(e["uid"]), String(e["to"])]),
		[[b_loan, T.TO_LEFT], [L.LOAN_UID + 1, T.TO_RECOVER], [L.LOAN_UID + 3, T.TO_RECOVER]], "收回记录：B 出发时归还，A、C 撤离时收回，各一次")
	t.eq([acc["codex"], acc["codex_log"]], [{"shortsword": 1, "salve": 1, "bag_leather": 1}, [P.SWORD_UID, P.SALVE_UID, OWN1]],
		"图鉴只按回仓的两件货和回架的 1 号各记一次，借包不登记")
	var con := PT.contrast(s)
	t.eq([con["start_loans"], con["chosen_loans"]], [["A", "B", "C"], ["A", "C"]], "对比：原样三只借包随行，达标后只有 A、C")
	t.check(PT.check_empty(con["start"]["check"]) and PT.check_empty(con["chosen"]["check"]), "两边对账都没有差异")
	t.eq(con["start"]["ledger"].filter(func(r): return r["group"] != PT.ROW_GOODS).map(func(r): return [r["group"], String(r["to"])]),
		[[PT.ROW_LOAN, T.TO_RECOVER], [PT.ROW_LOAN, T.TO_RECOVER], [PT.ROW_LOAN, T.TO_RECOVER]], "原样：三只借包撤离时收回，没有自有包")


static func run_reentry(t: TestCase) -> void:
	t.begin("P07-T11 · 结算重入不重复收发；下一趟是新的借用身份，不把前次自有件误收")
	var x: Dictionary = PT.walk(_swapped(t))["state"]
	_no(t, x, PT.settle_again(x), T.WHY_SETTLED, "再结算")
	_no(t, x, PT.load_again(x), T.WHY_SETTLED, "结算后读回")
	var n2 := _after(t, PT.next_trip(x), "下一趟")
	var off := PT.offered(n2)
	t.eq([PT.trip_no(n2), PT.phase(n2), off["loans"].map(func(e): return [e["slot"], int(e["uid"]) - L.LOAN_UID, e["loan"]]), off["owns"]],
		[2, T.PREP, [["A", 1001, "t2:A"], ["B", 1002, "t2:B"], ["C", 1003, "t2:C"]], [OWN1, OWN2]],
		"第二趟：新借包编号与标记，两只首赠都可换")
	t.eq((n2["acc"]["back"] as Array).filter(func(e): return int(e["uid"]) < L.LOAN_UID), [], "收回记录里没有自有件")
	t.eq(P.lay_of(n2)["items"], [], "第二趟准备页不带上一趟的货（货在仓库副本里）")
	var d2 := _after(t, PT.depart(n2), "第二趟原样出发")
	d2 = _after(t, PT.extract(d2), "第二趟撤离")
	t.check(PT.check_empty(PT.check(d2)), "第二趟对账没有差异")
	t.eq((d2["acc"]["back"] as Array).map(func(e): return int(e["trip"])), [1, 1, 1, 2, 2, 2], "每趟各收三只，没有重复")
	_no(t, n2, PT.next_trip(n2), T.WHY_NOT_RUN, "准备时不能再开下一趟")


static func run_undo_reopen(t: TestCase) -> void:
	t.begin("P07-T11 · 换后撤销、恢复推荐、退出重开：自有包与借件不重号、不叠发，调用者的状态不被改")
	var s0 := P.fresh()
	var keep := P.copy(s0)
	var s := _after(t, P.swap(s0, "B", OWN1), "换 B")
	t.check(s0 == keep, "换包不改调用者传入的状态")
	var u := _after(t, P.undo(s), "撤销")
	t.eq([PT.offered(u), PT.dup_uids(u)], [PT.offered(s0), []], "撤销：同一套借包和自有包，没有重号")
	var keep2 := P.copy(s)
	var rs := _after(t, P.restore(s), "恢复推荐")
	t.check(s == keep2, "恢复推荐不改调用者传入的状态")
	t.eq([PT.offered(rs), PT.dup_uids(rs)], [PT.offered(s0), []], "恢复推荐：借包原位，两只自有包都回可换列表")
	var ro := _after(t, PT.reopen(s), "退出重开")
	t.eq([PT.trip_no(ro), PT.offered(ro), PT.dup_uids(ro), ro["acc"]["issues"], ro["acc"]["back"]],
		[1, PT.offered(s0), [], [], []], "重开：同一趟、同样编号，没有出借也没有收回")
	t.check(s == keep2, "重开不改调用者传入的状态")
	var d := _after(t, PT.depart(s), "出发")
	_no(t, d, PT.reopen(d), T.WHY_NOT_PREP, "出发后不能重开准备页")


static func run_full_trip(t: TestCase) -> void:
	t.begin("P07-T11 · 满盘样本走完一趟：八件货各回仓库一次，构造的货也不复制，自购小包没动")
	var s := _after(t, P.swap(P.fresh(P.S_FULL), "B", OWN1), "满盘换 B")
	var w := PT.walk(s)
	t.eq(w["trail"].map(func(e): return e["ok"]), [true, true, true], "出发、存读、撤离")
	t.check(PT.check_empty(w["check"]), "对账没有差异：%s" % w["check"])
	var store := (w["state"]["acc"]["store"] as Array).map(func(e): return int(e["uid"]))
	store.sort()
	t.eq(store, [9003, 9004, 9005, 9006, 9008, 9009, 9010, 9011], "八件货各一件")
	t.eq((w["state"]["acc"]["rack"] as Array).map(func(e): return int(e["uid"])), [OWN2, BOUGHT, OWN1], "包架：2 号、自购 3 号没动，1 号回来")
	var both := _after(t, P.swap(s, "C", BOUGHT), "再把 C 换成自购小包")
	var w2 := PT.walk(both)
	t.check(PT.check_empty(w2["check"]), "C 用自购小包也对得上")
	t.eq(w2["ledger"].filter(func(r): return r["group"] == PT.ROW_OWN).map(func(r): return int(r["uid"])), [OWN1, BOUGHT], "两只自有包都回架")
