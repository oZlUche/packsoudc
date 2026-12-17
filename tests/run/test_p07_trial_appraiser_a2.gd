## P07-T14 A2 ([P07TrialAppraiser]): No.1 seen once already (new + old still costs one and adds one; all old is a look
## again, free even with none left), repeated callbacks never charge or count twice, chapters give the prechecks back
## and keep what each instance showed (only chapter 1 counts for the trial), unloading, a same-name instance and
## reopening drop the selection, and the two hint levels never name a piece.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_appraiser.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")


static func _pick(s: Dictionary, uid: int, slots: Array) -> Dictionary:
	var t := s
	for i in slots:
		t = T.toggle_slot(t, uid, int(i))["state"]
	return t


static func run_seen(t: TestCase) -> void:
	t.begin("P07-T14 · A2 已看一槽：1 号 0 槽已查过；新旧各一仍花一次、只新增一槽；全旧只回看，余量为零也能回看")
	var s := T.fresh(T.S_SEEN)
	t.eq([R.seen_slots(s["rec"], T.U_SW1), T.left(s), T.judge(s)["goal"]], [[0], 1, false], "1 号 0 槽已查过，剩 1，本样本是对照")
	var a := _pick(s, T.U_SW1, [0, 1])
	var pv := T.preview(a)
	t.eq([pv["new"], pv["seen"], int(pv["cost"]), bool(pv["again"])], [[1], [0], 1, false], "预览：1 槽新、0 槽旧，仍花一次")
	var c := T.confirm(a, {"id": "s1"})
	t.eq([int(c["res"]["cost"]), int(c["res"]["left"]), (c["res"]["rows"] as Array).size()], [1, 0, 2], "扣 1，剩 0，两槽都揭示")
	var j := T.judge(c["state"])
	t.eq([j["new"][T.U_SW1], j["gap"], j["met"]], [[1], T.G_ONE, false], "只新增一槽")
	var b := _pick(c["state"], T.U_SW1, [0, 1])
	t.eq([T.preview(b)["why"], int(T.preview(b)["cost"]), bool(T.preview(b)["again"])], [R.X_OK, 0, true], "全旧：余量为零也能回看，不扣")
	var c2 := T.confirm(b, {"id": "s2"})
	t.eq([c2["ok"], int(c2["res"]["cost"]), R.spent(c2["state"]["rec"], 1)], [true, 0, 3], "回看成立，本章仍是 3 次")
	t.eq(T.judge(c2["state"])["new"][T.U_SW1], [1], "回看不算新进度")
	var m := T.confirm(_pick(c2["state"], T.U_KITE, [1]), {"id": "s3"})
	t.eq([m["ok"], int(m["res"]["cost"])], [true, 0], "鸢盾 1 槽回看也不扣")
	var n := T.confirm(_pick(c2["state"], T.U_SW2, [1]), {"id": "s4"})
	t.eq([n["ok"], n["why"]], [false, R.X_NO_CHECKS], "新槽在余量为零时被拒")


static func run_repeat(t: TestCase) -> void:
	t.begin("P07-T14 · A2 重复回调：同一请求号再来不扣、不记进度；换个请求号也不能把旧选择再提交一次")
	var s := _pick(T.fresh(), T.U_SW1, [0, 1])
	var c := T.confirm(s, {"id": "q", "ver": int(s["ver"])})
	for k in 3:
		var again := T.confirm(c["state"], {"id": "q", "ver": int(s["ver"])})
		t.eq([again["ok"], again["res"]["repeat"], str(again["state"])], [true, true, str(c["state"])], "第 %d 次回调：同一结果，状态不变" % (k + 2))
	t.eq([R.spent(c["state"]["rec"], 1), (c["state"]["log"] as Array).size(), (c["state"]["rec"]["checks"] as Array).size()], [3, 1, 3], "只扣一次、只记一次")
	var other := T.confirm(c["state"], {"id": "q2", "ver": int(s["ver"])})
	t.eq([other["ok"], other["why"]], [false, T.X_STALE], "旧版本换个请求号：过期")
	var raw := T.confirm_raw(c["state"], T.U_SW1, [0, 1], "q")
	t.eq([raw["ok"], raw["res"]["repeat"]], [true, true], "直接请求用同一号：同一结果")
	var j := T.judge(c["state"])
	t.eq([j["met"], int(j["charged"])], [true, 1], "达标，只扣一次")


static func run_chapters(t: TestCase) -> void:
	t.begin("P07-T14 · A2 按章：下一章三次回来，已看槽按实例保留、回看仍免费；本题只算第 1 章的最后一次")
	var s: Dictionary = T.confirm(_pick(T.fresh(), T.U_SW1, [0]), {"id": "a"})["state"]
	var n := T.next_chapter(s)
	t.eq([n["ok"], int(n["state"]["rec"]["chapter"]), T.left(n["state"])], [true, 2, 3], "第 2 章：剩 3")
	t.eq(R.seen_slots(n["state"]["rec"], T.U_SW1), [0], "1 号 0 槽仍算看过")
	t.eq([int(T.preview(_pick(n["state"], T.U_SW1, [0]))["cost"])], [0], "跨章回看不扣")
	t.eq(n["state"]["pick"], {"uid": 0, "slots": []}, "换章清掉选择")
	var both := T.confirm(_pick(n["state"], T.U_SW1, [0, 1]), {"id": "b"})
	t.eq([both["ok"], int(both["res"]["cost"]), T.left(both["state"])], [true, 1, 2], "第 2 章照常预查、照常扣")
	var j := T.judge(both["state"])
	t.eq([j["met"], j["gap"], j["new"][T.U_SW1], int(j["charged"])], [false, T.G_ONE, [0], 1], "第 2 章的不算本题")
	t.eq(T.hint(both["state"], 1), [T.H_CHAPTER], "提示：本题只算第 1 章")
	var n3 := T.next_chapter(T.next_chapter(T.fresh())["state"])
	t.eq([T.next_chapter(n3["state"])["ok"], T.next_chapter(n3["state"])["why"]], [false, T.X_LAST], "第 3 章后没有下一章")


static func run_stale(t: TestCase) -> void:
	t.begin("P07-T14 · A2 失效选中项：取消、换件、卸下、关窗再开、同名实例替换后旧选择都不能提交")
	var s := _pick(T.fresh(), T.U_SW1, [0, 1])
	var v := int(s["ver"])
	var cases := {"cancel": T.cancel(s), "switch": T.pick_piece(s, T.U_SW2), "unload": T.unload(s, T.U_SW1),
		"reopen": T.reopen(s), "replace": T.replace(s, T.U_SW1)}
	for k in cases:
		var st: Dictionary = cases[k]["state"]
		t.check(int(st["pick"]["uid"]) != T.U_SW1 or (st["pick"]["slots"] as Array).is_empty(), "%s：选择清掉" % k)
		t.eq(T.confirm(st, {"ver": v})["why"], T.X_STALE, "%s：旧版本确认过期" % k)
		t.eq(R.spent(st["rec"], 1), 2, "%s：没有扣" % k)
	var un: Dictionary = cases["unload"]["state"]
	t.eq([T.toggle_slot(un, T.U_SW1, 0)["why"], T.confirm_raw(un, T.U_SW1, [0, 1])["why"]], [R.X_GONE, R.X_GONE], "卸下后不能查")
	t.eq(T.unload(un, T.U_SW1)["why"], R.X_GONE, "不能再卸一次")
	var back := T.put_back(un, T.U_SW1)
	t.eq([back["ok"], T.put_back(back["state"], T.U_SW1)["why"]], [true, T.X_HELD], "放回同一件；已在身上不能再放")
	var rp: Dictionary = cases["replace"]["state"]
	var nu := T.U_SW1 + T.SWAP_UID
	t.eq(rp["order"], [nu, T.U_SW2, T.U_MAIL, T.U_KITE], "同名另一件占原位")
	var twin := T.piece(rp, nu)
	t.eq([String(twin["id"]), int(twin["no"]), str(twin["rolls"]), twin["fixed"]], ["bone_broadsword", 3, str(T.piece(T.fresh(), T.U_SW1)["rolls"]), []], "同名、同词条，编号 3")
	t.eq([T.piece(rp, T.U_SW1), bool(R.piece(rp["pieces"], T.U_SW1)["held"])], [{}, false], "原 1 号不在列表、不在身上")
	var sr: Dictionary = T.replace(T.fresh(T.S_SEEN), T.U_SW1)["state"]
	t.eq([R.seen_slots(sr["rec"], nu), R.seen_slots(sr["rec"], T.U_SW1)], [[], [0]], "旧件看过的槽不过继给新件")
	var ro: Dictionary = cases["reopen"]["state"]
	t.eq(str(ro["rec"]), str(s["rec"]), "关窗再开：记录照旧")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T14 · A2 两级提示：先说缺新信息还是缺次数，再说两槽只能在同一件上；不点名哪件；达标后没有")
	var s := T.fresh()
	t.eq([T.hint(s, 0), T.hint(s, 1), T.hint(s, 2)], [[], [T.H_NEW], [T.H_NEW, T.H_SAME]], "起点：缺两槽新信息；二级说同一件")
	t.eq(T.hint(_pick(s, T.U_SW1, [0]), 1), [T.H_ONE], "只选一槽：这样只新增一槽")
	t.eq(T.hint(_pick(s, T.U_MAIL, [0]), 1), [T.H_OLD], "选的都看过：回看不算新信息")
	t.eq(T.hint(_pick(T.fresh(T.S_SEEN), T.U_SW1, [0, 1]), 1), [T.H_ONE], "已看一槽样本：新旧各一只新增一槽")
	var one: Dictionary = T.confirm(_pick(s, T.U_SW1, [0]))["state"]
	t.eq(T.hint(one, 2), [T.H_CHECKS, T.H_SAME], "用掉只新增一槽：缺的是次数")
	t.eq(T.hint(T.fresh(T.S_NO_P2), 2), [T.H_NEW, T.H_SINGLE], "无 08P2：二级说一次只能一槽")
	var met: Dictionary = T.confirm(_pick(s, T.U_SW1, [0, 1]))["state"]
	t.eq(T.hint(met, 2), [], "达标后没有提示")
	for name in T.ORDER:
		for lv in [1, 2]:
			for h in T.hint(T.fresh(name), lv):
				t.check(not str(h).is_valid_int(), "%s 提示只是代码，不带编号" % name)


static func run_tables(t: TestCase) -> void:
	t.begin("P07-T14 · A2 对照表")
	for row in T.A2:
		t.eq(T.misses(row), [], "A2 %s" % row["name"])
