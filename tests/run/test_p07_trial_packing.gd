## P07-T11 trial "swap back to your own bag and keep the same goods" ([P07TrialPacking]) on L2-18's loan bags
## ([P07LoanLayout], an old-save account copy of [P07LoanLayoutTrip]): Brutus' 9x6 board with lent leather A, lent
## leather B and lent small C (22 cells), the old save's two first-gift leather bags on the rack (own bags 1 and 2), the
## warehouse shortsword across A and B and the salve in C (18 free cells by hand and on the real board). The goal: B an
## own leather bag, A and C lent, the same goods, the sword across A and B, at least 18 free. Both own bags pass; in
## place and by way of A both pass; swapping A, only moving the sword, leaving it in one bag and taking B off each name
## the gap. Identities (slot, loan tag, ownership), refusals that change nothing, previews, highlights, undo and back to
## the plan, hints, and nothing written or drawn.
extends RefCounted

const P := preload("res://core/run/faith/p07_trial_packing.gd")
const L := preload("res://core/run/faith/p07_loan_layout.gd")

const OWN1 := 9001
const OWN2 := 9002


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _keys(list: Array) -> Array:
	return list.map(func(h): return String(h["key"]))


static func _after(t: TestCase, r: Dictionary, msg: String) -> Dictionary:
	t.check(bool(r["ok"]), "%s (why %s)" % [msg, r["why"]])
	return r["state"]


static func _no(t: TestCase, s: Dictionary, r: Dictionary, why: String, msg: String) -> void:
	t.eq([bool(r["ok"]), String(r["why"])], [false, why], msg)
	t.check(P.same(r["state"], s) and r["state"] == s, msg + "：盘面、货物、身份和撤销记录都没变")


static func run_facts(t: TestCase) -> void:
	t.begin("P07-T11 · 起点：布鲁图斯 9×6，借用皮革包 A (0,1)、皮革包 B (3,1)、小包 C (6,1) 共 22 格；包架两只首赠皮革包标 1、2；短剑 (2,1)–(4,1) 跨 A、B，伤药在 C；手算与真实棋盘都是 18 格可用")
	var s := P.fresh()
	var r := P.look(s)
	var lay := P.lay_of(s)
	t.eq(lay["size"], Vector2i(9, 6), "布鲁图斯的盘 9×6")
	t.eq(r["slots"].map(func(x): return [x["slot"], x["kind"], String(x["id"]), x["at"], x["loan"]]),
		[["A", L.LOAN, "bag_leather", Vector2i(0, 1), "t1:A"], ["B", L.LOAN, "bag_leather", Vector2i(3, 1), "t1:B"],
		["C", L.LOAN, "bag_small", Vector2i(6, 1), "t1:C"]], "三只借包，本趟借用标记")
	t.eq(r["rack"], [{"uid": OWN1, "id": &"bag_leather", "no": 1, "on": ""}, {"uid": OWN2, "id": &"bag_leather", "no": 2, "on": ""}],
		"包架上两只同名自有皮革包，按包架顺序标 1、2")
	t.eq((s["acc"]["rack"] as Array).map(func(e): return String(e["src"])), ["gift", "gift"], "两只都是老档首赠")
	t.eq(r["goods"].map(func(g): return [g["uid"], String(g["id"]), g["cells"], "+".join(g["on"])]),
		[[P.SWORD_UID, "shortsword", [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)], "A+B"],
		[P.SALVE_UID, "salve", [Vector2i(6, 1)], "C"]], "短剑横放跨 A、B，伤药在 C（仓库编号）")
	t.eq(r["room"], {"raw": 22, "used": 4, "free": 18, "real_free": 18}, "22 格，货物占 4，手算与真实棋盘都余 18")
	t.check(bool(r["legal"]), "逐包检查与真实棋盘都通过")
	t.eq((s["made"] as Array).map(func(m): return int(m["uid"])), [P.SWORD_UID, P.SALVE_UID], "构造输入记在状态里")
	t.eq(lay["hist"], [], "构造不算玩家的步骤，撤销记录为空")
	t.eq([r["gaps"], r["met"]], [[P.G_B_LOAN], false], "起点：只差 B 还是借的")
	t.eq(P.sig(r), "A=loan B=loan C=loan sword=A+B free=18 b_loan", "签名")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-T11 · A1 对照表：两只自有包都过，原位换与经 A 换都过；换 A、只挪剑、剑留单包、卸下 B 给出差距；换 C 异款拒绝")
	for row in P.A1:
		var out := P.run_steps(row["steps"])
		var r: Dictionary = out["look"]
		t.eq([String(out["refused"]), r["gaps"]], [String(row["refuse"]), row["gaps"]], "%s：拒绝与差距" % row["name"])
		t.check(bool(r["legal"]) and bool(r["goods_ok"]), "%s：盘面合法、货物不变" % row["name"])
	var ways: Array = []
	for name in ["swap_b_1", "swap_b_2", "via_a"]:
		for row in P.A1:
			if row["name"] == name:
				ways.append(P.sig(P.run_steps(row["steps"])["look"]))
	t.eq(ways, ["A=loan B=own1 C=loan sword=A+B free=18 met", "A=loan B=own2 C=loan sword=A+B free=18 met",
		"A=loan B=own1 C=loan sword=A+B free=18 met"], "三种走法达标，换进的是不同的自有包实例")


static func run_identity(t: TestCase) -> void:
	t.begin("P07-T11 · 换 B 后核实际槽位、借用标记、所有权、货物实例：B 本趟借件回准备页，不提前记作收回；对照按身份")
	var s0 := P.fresh()
	var b_loan := int(P.slot_row(P.look(s0), "B")["uid"])
	var s := _after(t, P.swap(s0, "B", OWN1), "换 B ← 皮革包 1")
	var lay := P.lay_of(s)
	var b: Dictionary = P._slot_entry(lay, "B")
	t.eq([int(b["uid"]), String(b["kind"]), String(b["loan"]), b["at"], int(b["rot"])], [OWN1, L.OWN, "", Vector2i(3, 1), 0],
		"B 槽：自有包 9001，无借用标记，原位原向")
	t.eq((lay["off"] as Array).map(func(e): return [int(e["uid"]), String(e["loan"]), String(e["slot"])]), [[b_loan, "t1:B", "B"]],
		"被换下的借包 B 带着本趟标记回准备页")
	t.eq([s["acc"]["back"], s["acc"]["issues"], s["acc"]["rack"].size()], [[], [], 2], "还没出发：没有收回、没有出借记录、包架副本不动")
	t.check(L.audit(lay, P.db())["ok"], "逐包身份检查通过")
	var r := P.look(s)
	t.eq(r["rack"].map(func(e): return [e["no"], e["on"]]), [[1, "B"], [2, ""]], "包架 1 号在 B 上，2 号仍空着")
	var c := P.compare(P.look(s0), r)
	t.eq(c["slots"].map(func(x): return [x["slot"], x["changed"], x["from"]["kind"], x["to"]["kind"], x["to"]["no"]]),
		[["A", false, L.LOAN, L.LOAN, 0], ["B", true, L.LOAN, L.OWN, 1], ["C", false, L.LOAN, L.LOAN, 0]], "对照：只有 B 换了")
	t.eq(c["back"], [{"slot": "B", "uid": b_loan, "loan": "t1:B"}], "对照：借包 B 回准备页")
	t.eq(c["own_in"], [{"uid": OWN1, "no": 1, "slot": "B"}], "对照：自有 1 号上盘")
	t.eq([c["goods_same"], c["missing"], c["extra"], c["moved"], c["free"], c["met"]], [true, [], [], [], [18, 18], [false, true]],
		"对照：货物同一批、没挪，空格 18 → 18，达成")
	var via := P.run_steps([["move", "sword", Vector2i(0, 1), 1], ["swap", "B", 2]])
	var cv := P.compare(P.look(s0), via["look"])
	t.eq(cv["moved"], [{"uid": P.SWORD_UID, "id": &"shortsword", "from": "A+B", "to": "A", "from_at": Vector2i(2, 1), "to_at": Vector2i(0, 1)}],
		"剑留在 A：对照写出它从 A+B 挪到 A")


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-T11 · 拒绝什么都不改：异款、不在包架、已经是自有、放到包外、压到别的货、没有可撤销")
	var s := P.fresh()
	_no(t, s, P.swap(s, "C", OWN1), L.WHY_OTHER_DEF, "小包 C 不能换皮革包")
	_no(t, s, P.swap(s, "B", 12345), L.WHY_NO_OWN, "包架上没有的编号")
	_no(t, s, P.swap(s, "D", OWN1), L.WHY_NO_SLOT, "没有 D")
	var own := _after(t, P.swap(s, "B", OWN1), "换 B")
	_no(t, own, P.swap(own, "B", OWN2), L.WHY_NOT_LOAN, "B 已经是自有包")
	_no(t, own, P.swap(own, "A", OWN1), L.WHY_NO_OWN, "1 号已经在 B 上，不能再换到 A")
	_no(t, s, P.move(s, P.SWORD_UID, Vector2i(0, 0), 1), L.WHY_CANT, "包外不能放")
	_no(t, s, P.move(s, P.SWORD_UID, Vector2i(5, 1), 1), L.WHY_CANT, "压到伤药")
	_no(t, s, P.undo(s), L.WHY_NOTHING, "起点没有可撤销的")


static func run_preview(t: TestCase) -> void:
	t.begin("P07-T11 · 预览不扣不换：换包预览列出留在原地的货和另一只承托包；卸包预览写出东西会去哪；选包高亮")
	var s := P.fresh()
	var was := P.copy(s)
	var b_loan := int(P.slot_row(P.look(s), "B")["uid"])
	var p := P.swap_preview(s, "B", OWN2)
	t.eq([p["ok"], p["no"], p["stays"], p["carriers"], p["loan"], p["loan_tag"]], [true, 2, [P.SWORD_UID], PackedStringArray(["A"]), b_loan, "t1:B"],
		"换 B 预览：短剑留原地，A 也托着它，借包 B 回准备页")
	t.eq([P.swap_preview(s, "C", OWN1)["ok"], P.swap_preview(s, "C", OWN1)["why"]], [false, L.WHY_OTHER_DEF], "换 C 预览就说只能同款")
	var u := P.unload_preview(s, "B")
	t.eq([u["ok"], u["moves"].map(func(m): return [m["uid"], m["to"], m["rot"]]), u["stuck"]], [true, [[P.SWORD_UID, Vector2i(0, 1), 0]], []],
		"卸 B 预览：短剑要竖着挪进 A")
	t.check(s == was, "预览后状态一字不差")
	var r := P.look(s)
	t.eq([P.highlight(r, "A")["items"], P.highlight(r, "A")["carriers"]], [[P.SWORD_UID], PackedStringArray(["B"])], "选 A：亮短剑和 B")
	t.eq([P.highlight(r, "B")["items"], P.highlight(r, "B")["carriers"]], [[P.SWORD_UID], PackedStringArray(["A"])], "选 B：亮短剑和 A")
	t.eq([P.highlight(r, "C")["items"], P.highlight(r, "C")["carriers"]], [[P.SALVE_UID], PackedStringArray()], "选 C：只亮伤药")
	var in_a := P.look(P.run_steps([["move", "sword", Vector2i(0, 1), 1]])["state"])
	t.eq(P.highlight(in_a, "B")["items"], [], "剑挪进 A 后 B 是空包")


static func run_undo_restore(t: TestCase) -> void:
	t.begin("P07-T11 · 撤销退回同一件和来源；恢复推荐把自有包放回包架、借包回原位，货物不动")
	var s0 := P.fresh()
	var s := _after(t, P.swap(s0, "B", OWN1), "换 B")
	s = _after(t, P.move(s, P.SWORD_UID, Vector2i(0, 1), 1), "剑进 A")
	var back := _after(t, P.undo(s), "撤销一步")
	t.eq(P.sig(P.look(back)), "A=loan B=own1 C=loan sword=A+B free=18 met", "撤销：剑回到跨包")
	back = _after(t, P.undo(back), "再撤销")
	t.check(P.same(back, s0), "再撤销：B 回到同一只借包（同编号、同标记），1 号回包架")
	var rs := _after(t, P.restore(_after(t, P.swap(s0, "B", OWN2), "换 B ← 2"), P.db()), "恢复推荐")
	var r := P.look(rs)
	t.eq([P.sig(r), r["off"], (P.lay_of(rs)["own"] as Array).map(func(e): return int(e["uid"])).size()],
		["A=loan B=loan C=loan sword=A+B free=18 b_loan", [], 2], "恢复推荐：三只借包原位，两只自有包都回到可换列表")
	t.eq(int(P.slot_row(r, "B")["uid"]), int(P.slot_row(P.look(s0), "B")["uid"]), "恢复后 B 还是本趟那只借包")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T11 · 两级提示：一级指哪只包或哪件货不符，二级讲同款原位替换与卸下重新安置的区别、长件要压两只包；不改选择，达成后没有")
	var at_start := P.look(P.fresh())
	t.eq(_keys(P.hint(at_start, 1)), ["b_loan"], "起点一级：B 还是借的")
	t.eq(_keys(P.hint(at_start, 2)), ["b_loan", "in_place", "unload"], "起点二级：两种换法的区别")
	var by_name := {}
	for row in P.A1:
		by_name[row["name"]] = P.run_steps(row["steps"])["look"]
	t.eq(_keys(P.hint(by_name["swap_a"], 1)), ["b_loan", "keep"], "换了 A：B 还是借的，A 不该换")
	t.eq(P.hint(by_name["swap_a"], 1)[1]["slots"], ["A"], "指出是 A")
	t.eq(_keys(P.hint(by_name["sword_left_a"], 2)), ["sword", "bridge"], "剑留 A：指短剑，二级说要压两只包")
	t.eq(P.hint(by_name["sword_left_a"], 1)[0]["on"], "A", "写出剑现在只在 A")
	t.eq(_keys(P.hint(by_name["unload_b"], 2)), ["b_off", "sword", "room", "in_place", "unload", "bridge"], "卸下 B：三处差距")
	t.eq(P.hint(by_name["unload_b"], 1)[2], {"key": "room", "level": 1, "free": 9, "need": 18}, "空格 9，要 18")
	t.eq([P.hint(by_name["swap_b_1"], 1), P.hint(by_name["swap_b_1"], 2), P.hint(at_start, 0)], [[], [], []], "达成后、零级都没有提示")
	t.eq(P.look(P.fresh()), at_start, "提示不改结果")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-T11 · 只在副本上算：物品编号计数器、全局随机流、user:// 文件、真实定义都不动；同一输入结果相同")
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	seed(20261217)
	var r0 := randi()
	seed(20261217)
	var bag_cells := P.db().get_def(&"bag_leather").cells_rotated(0).duplicate()
	var sigs: Array = []
	for i in 2:
		for row in P.A1:
			sigs.append(P.sig(P.run_steps(row["steps"])["look"]))
	t.eq(sigs.slice(0, P.A1.size()), sigs.slice(P.A1.size()), "同一输入两次结果一样")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(_user_files(), files0, "user:// 下的文件不动")
	t.eq(P.db().get_def(&"bag_leather").cells_rotated(0), bag_cells, "皮革包定义不动")
