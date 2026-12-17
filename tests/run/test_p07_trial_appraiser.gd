## P07-T14 trial "the last precheck" ([P07TrialAppraiser]) on L2-12's precheck rules ([P07AppraiserCheck]): two of the
## chapter's three prechecks already spent on a chain mail and a kite shield, the appraisal unused, 08P2 held, two bone
## broadswords found this trip (No.1: two slots with real candidates; No.2: one, the other fixed). Goal: one precheck,
## two new slots on one piece, the appraisal kept. One slot charges and misses one; slots of two pieces, the same slot
## twice, a fixed slot or a stale selection never count; the right piece follows the instance; without 08P2 it is
## practice; slots without a real candidate are no slots. Nothing is drawn, written or appraised.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_appraiser.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")


static func _legal(s: Dictionary) -> Dictionary:
	var out := {}
	for u in s["order"]:
		out[int(u)] = R.legal_slots(T.piece(s, int(u)))
	return out


static func run_facts(t: TestCase) -> void:
	t.begin("P07-T14 · 起点：两次预查已花在锁子甲和鸢盾上，剩一次；鉴定未用；持 08P2；两把同名骨柄阔剑本趟搜到，1 号两槽有真实候选，2 号一槽 + 固定槽")
	for name in T.ORDER:
		var s := T.fresh(name)
		for p in s["pieces"]:
			t.eq(R.roll_problems(String(p["id"]), p["rolls"]), [], "%s %s 的词条按真实规则合法" % [name, p["key"]])
			t.eq([String(p["src"]), int(p["ch"]), int(p["proc"])], [R.SRC_SEARCH, 1, 0], "%s %s 本趟搜到、未加工" % [name, p["key"]])
	var s0 := T.fresh()
	t.eq([R.spent(s0["rec"], 1), T.left(s0), (s0["rec"]["checks"] as Array).size()], [2, 1, 2], "本章已花两次，剩一次")
	t.eq([R.seen_slots(s0["rec"], T.U_MAIL), R.seen_slots(s0["rec"], T.U_KITE)], [[0], [1]], "两次花在另外两件上")
	t.eq([A.state(s0["rec"]), A.used(s0["rec"])], [A.ST_IDLE, false], "本趟鉴定未用")
	t.eq(_legal(s0), {T.U_SW1: [0, 1], T.U_SW2: [1], T.U_MAIL: [0], T.U_KITE: [1]}, "1 号两槽、2 号一槽；锁子甲一槽、鸢盾一槽")
	t.eq(R.slot_why(T.piece(s0, T.U_SW2), 0), R.X_FIXED, "2 号 0 槽固定")
	t.eq(R.slot_why(T.piece(s0, T.U_KITE), 0), R.X_SLOT_EMPTY, "鸢盾 0 槽没有真实候选（盾不许比例，锋刃与腾挪互斥）")
	t.eq(String(T.piece(s0, T.U_SW1)["id"]), String(T.piece(s0, T.U_SW2)["id"]), "两件同名")
	t.eq([A.piece_why(T.piece(s0, T.U_SW1)), A.piece_why(T.piece(s0, T.U_SW2))], [R.X_OK, R.X_OK], "两把都能放进皮箱、都有鉴定资格")
	t.eq(T.want(T.S_PAIR), T.U_SW1, "原题：1 号能达标")
	var sm := T.fresh(T.S_MOVED)
	t.eq(_legal(sm)[T.U_SW1], [1], "换条件：固定槽在 1 号")
	t.eq(_legal(sm)[T.U_SW2], [0, 1], "换条件：2 号两槽")
	t.eq(T.fresh(T.S_SWAPPED)["order"], [T.U_SW2, T.U_SW1, T.U_MAIL, T.U_KITE], "换顺序：2 号排在前，编号跟实例不变")
	var se := T.fresh(T.S_EMPTY)
	t.eq(_legal(se)[T.U_PL1], [2], "空候选：1 号板甲三条词条只有 2 槽有真实候选")
	t.eq(_legal(se)[T.U_PL2], [0, 1], "空候选：2 号板甲两槽")
	t.eq([T.top(s0), T.top(T.fresh(T.S_NO_P2))], [2, 1], "持 08P2 一次两槽；不持只一槽")
	t.eq([T.judge(T.fresh(T.S_NO_P2))["goal"], T.judge(s0)["goal"]], [false, true], "无 08P2 只演练，不设目标")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-T14 · A1 对照表：同一件两槽达标；只看一槽照常扣、还差一槽；跨件、重复槽、固定槽、过期选择不能凑数；换顺序、换条件按实例；无 08P2 演练；空候选不算槽")
	for row in T.A1:
		t.eq(T.misses(row), [], "A1 %s" % row["name"])
	var run := T.run_steps([["slot", T.U_SW1, 0], ["slot", T.U_SW1, 1], ["confirm"]])
	var res: Dictionary = run["res"]
	var p := T.piece(run["state"], T.U_SW1)
	t.eq([int(res["cost"]), bool(res["again"]), int(res["left"])], [1, false, 0], "两槽一次扣一次，剩 0")
	t.eq((res["rows"] as Array).map(func(r): return int(r["slot"])), [0, 1], "揭示两槽")
	for r in res["rows"]:
		t.eq(r["view"], R.view(String(p["id"]), p["rolls"], int(r["slot"])), "槽 %d 的类别与数量来自原规则" % int(r["slot"]))
	var j := T.judge(run["state"])
	t.eq([j["met"], j["gap"], j["kept"]], [true, T.G_NONE, true], "达标且鉴定保留")
	var one := T.judge(T.run_steps([["slot", T.U_SW1, 0], ["confirm"]])["state"])
	t.eq([one["met"], one["gap"], int(one["charged"])], [false, T.G_ONE, 1], "只看一槽：合法、照常扣、还差一槽")


static func run_pure(t: TestCase) -> void:
	t.begin("P07-T14 · 选择与确认：不改传入的状态；被拒不变；确认前不露类别与数量；同一请求号重放不重扣；取消、换件清掉旧选择")
	var s := T.fresh()
	var before := str(s)
	var r1 := T.toggle_slot(s, T.U_SW1, 0)
	t.eq(str(s), before, "点槽不改传入的状态")
	t.check(bool(r1["ok"]) and int(r1["state"]["ver"]) == 1, "点槽版本 +1")
	var bad := T.toggle_slot(r1["state"], T.U_SW2, 1)
	t.eq([bad["ok"], bad["why"], str(bad["state"])], [false, T.X_CROSS, str(r1["state"])], "跨件被拒，状态不变")
	var r2 := T.toggle_slot(r1["state"], T.U_SW1, 1)
	var pv := T.preview(r2["state"])
	t.eq(pv.keys(), ["uid", "slots", "why", "cost", "left", "again", "new", "seen", "top"], "预览只有合法性、代价、剩余")
	t.eq([pv["why"], int(pv["cost"]), int(pv["left"]), pv["new"]], [R.X_OK, 1, 1, [0, 1]], "两槽合法，扣 1，剩 1")
	for row in T.rows(r2["state"]):
		for sl in row["slots"]:
			t.check(not (sl as Dictionary).has("view") and not (sl as Dictionary).has("ok"), "列表不带候选")
	var c := T.confirm(r2["state"], {"id": "q1", "ver": int(r2["state"]["ver"])})
	t.check(bool(c["ok"]), "确认")
	var again := T.confirm(c["state"], {"id": "q1", "ver": 0})
	t.eq([again["ok"], again["res"]["repeat"], str(again["state"]), R.spent(again["state"]["rec"], 1)],
		[true, true, str(c["state"]), 3], "同一请求号重放：同一结果，不重扣")
	var other := T.confirm(c["state"], {"id": "q2"})
	t.eq([other["ok"], other["why"]], [false, T.X_NO_PICK], "确认后选择清空，再确认无物可查")
	var sw := T.pick_piece(r1["state"], T.U_SW2)
	t.eq(sw["state"]["pick"], {"uid": T.U_SW2, "slots": []}, "换件清掉上一件的槽")
	var cn := T.cancel(r2["state"])
	t.eq(cn["state"]["pick"], {"uid": 0, "slots": []}, "取消清空")
	t.eq(T.confirm(cn["state"], {"ver": int(r2["state"]["ver"])})["why"], T.X_STALE, "取消前的确认过期")
	var rs := T.reset(c["state"])
	t.eq(str(rs["state"]), str(T.fresh()), "重试回到题目初态")
	var off := T.toggle_slot(T.toggle_slot(s, T.U_SW1, 0)["state"], T.U_SW1, 0)
	t.eq([off["ok"], off["state"]["pick"]["slots"]], [true, []], "同一槽再点一下是取消")


static func run_untouched(t: TestCase) -> void:
	t.begin("P07-T14 · 不碰别处：物品编号、全局随机、L2-12 原演练照常独立运行")
	var uid0 := ItemInstance._next_uid
	seed(4242)
	var want := randi()
	seed(4242)
	var s := T.fresh()
	for st in [["slot", T.U_SW1, 0], ["slot", T.U_SW1, 1]]:
		s = T.toggle_slot(s, int(st[1]), int(st[2]))["state"]
	s = T.confirm(s)["state"]
	T.judge(s)
	T.rows(s)
	t.eq(randi(), want, "全局随机流未被消耗")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数未动")
	var pr := P07AppraiserCheckPractice.open([R.P2])
	t.eq(pr.left(), 3, "L2-12 原演练照常开局：三次预查")
	var u := pr.uid_of("sw_b")
	t.eq(pr.check(u, [0, 1]), R.X_OK, "原演练照常预查两槽")
	t.eq(pr.left(), 2, "原演练自己扣自己的")
	t.eq(T.left(T.fresh()), 1, "本题不受原演练影响")
