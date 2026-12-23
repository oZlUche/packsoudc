## P07-T12 trial "one cell, both daggers gain" ([P07TrialHonor]) on L2-20's constructed loan_items board
## ([P07MarcusHonorPreviewSamples]): Marcus's phalera at (3,2), daggers K1-K5 and a buckler around it, five free bag
## cells. Goal: K3 and K4, by instance, both lit with real gains and at least four free cells. 8 points (gold): (0,2)
## and (0,1) meet it, the start misses K4; 7 points (silver) at (0,2) lights K4 only (K3 is diagonal). Other daggers
## never count for the targets; a refusal changes nothing and carries no earlier verdict; undo, back to the start,
## switching the start keeps the phalera where it stands; hints never move it; nothing is written or drawn.
extends RefCounted

const H := preload("res://core/run/faith/p07_trial_honor.gd")
const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")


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


static func run_facts(t: TestCase) -> void:
	t.begin("P07-T12 · 起点：L2-20 构造盘 loan_items，军功牌在 (3,2)，五把匕首与一面小盾都放得下，五格空；K3、K4 的实例与足迹；银 7、金 8 两个起点")
	var sample := H.sample_of()
	t.eq(sample["bad"], [], "构造盘每件都放得下")
	t.eq(String(sample["kind"]), S.BUILT, "标为构造样本")
	t.eq(S.diagram(sample), ["........", "A3311BB.", "A42M....", "A42SS55.", "........", "........"], "盘面：A 包左、B / C 长包、军功牌 (3,2)")
	var tg := H.targets()
	t.eq(tg.map(func(e): return [e["short"], e["id"], e["origin"], e["cells"]]),
		[["K3", "knife", Vector2i(1, 1), [Vector2i(1, 1), Vector2i(2, 1)]], ["K4", "knife", Vector2i(1, 2), [Vector2i(1, 2), Vector2i(1, 3)]]],
		"K3 横放 (1,1)-(2,1)，K4 竖放 (1,2)-(1,3)，都是匕首")
	t.check(int(tg[0]["uid"]) != int(tg[1]["uid"]) and int(tg[0]["uid"]) == H.uid_of("K3"), "两件目标按实例区分")
	var knives := H.pieces().filter(func(e): return String(e["id"]) == "knife")
	t.eq(knives.size(), 5, "同名匕首共五把（K1～K5）")
	t.eq([int(H.fresh(H.S_SILVER)["points"]), int(H.fresh(H.S_GOLD)["points"])], [7, 8], "银阶 7 点、金阶 8 点")
	t.eq([H.stage_of(7), H.stage_of(8)], [1, 2], "7 点银阶，8 点金阶（按真实阈值）")
	t.eq([H.reach(7), H.reach(8)], [[H.DIR_FOUR], [H.DIR_FOUR, H.DIR_DIAG]], "银阶只到四邻，金阶加斜角")
	var v := P.view(H.board(), H.pin_uid(), 8)
	t.eq([int(v["free"]), (v["mods"] as Array).size()], [5, 3], "原样：五格空，金阶三条真实修正")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-T12 · A1 对照表：金 (0,2)、(0,1) 两解都达标；金原样缺 K4；银 (0,2) 只有 K4（K3 在斜角）；别的匕首顶不了目标；越界、已占、原位被拒")
	for row in H.A1:
		t.eq(H.misses(row), [], "A1 %s" % row["name"])
	var r := H.run_steps([Vector2i(0, 2)])
	var cmp: Dictionary = r["result"]["compare"]
	t.eq([int(cmp["before"]["free"]), int(cmp["after"]["free"]), int(cmp["free_delta"])], [5, 4, -1], "金 (0,2)：空格 5 → 4")
	t.eq([int(cmp["before"]["points"]), int(cmp["after"]["points"])], [8, 8], "两列同为 8 点，阶位没有偷换")
	var s7 := H.run_steps([Vector2i(0, 2)], H.S_SILVER)
	t.eq([s7["result"]["look"]["lit"], s7["result"]["look"]["missing"]], [["K4"], ["K3"]], "银 7 同落点：K4 四邻可达，K3 在斜角未受益")


static func run_identity(t: TestCase) -> void:
	t.begin("P07-T12 · 按实例判：跨两格的同一件只算一次；K1、K2、K5 同名也顶不了 K3、K4；小盾在圈里也不算；圈外切掉的格不算")
	var v := P.view(H.board(), H.pin_uid(), 8)
	var k1: Array = v["lit"].filter(func(e): return int(e["uid"]) == H.uid_of("K1"))
	t.eq([k1.size(), int(k1[0]["hits"])], [1, 2], "原样金阶：K1 两格都在圈里，只列一次")
	var look := H.judge(v)
	t.eq([look["lit"], look["missing"]], [["K1", "K2", "K3"], ["K4"]], "原样：三把匕首受益，仍缺 K4")
	var other := H.run_steps([Vector2i(4, 2)])["result"]["look"] as Dictionary
	t.eq([other["lit"], other["missing"], bool(other["met"])], [["K1", "K5"], ["K3", "K4"], false], "(4,2)：两把别的匕首受益，不算达标")
	var vs := P.view(H.board(), H.pin_uid(), 8, Vector2i(4, 2))
	t.eq(S.shorts(H.sample_of(), vs["skipped"]), ["S1"], "(4,2)：小盾在圈里，标为非武器，不受益")
	var edge := P.view(H.board(), H.pin_uid(), 8, Vector2i(0, 2))
	t.eq([(edge["clipped"] as Array).size(), (edge["cells"] as Array).size()], [3, 5], "(0,2)：金阶八格里三格出了盘边被切掉，只剩盘内五格")
	var inert := H.judge(P.view(H.board(), H.pin_uid(), 0, Vector2i(0, 2)))
	t.eq([inert["gaps"], inert["lit"], inert["missing"], bool(inert["met"])], [[H.G_INERT, H.G_MISS], ["K4"], ["K3"], false],
		"0 点铜阶：K4 在四邻只标位置，没有修正，不算受益；K3 不在圈里")


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-T12 · 拒绝：已占、越界、原位都不改状态，不沿用上一次成功的结论；拒绝后仍可换落点")
	var s := H.fresh()
	var ok := H.confirm(s, Vector2i(0, 2))
	t.check(bool(ok["ok"]) and bool(ok["result"]["look"]["met"]), "先放到 (0,2)：达标")
	s = ok["state"]
	for pair in [[Vector2i(1, 2), P.WHY_TAKEN], [Vector2i(8, 2), P.WHY_OUT], [Vector2i(0, 2), H.WHY_SAME], [Vector2i(-1, 0), P.WHY_OUT]]:
		var r := H.confirm(s, pair[0])
		t.eq([bool(r["ok"]), String(r["why"])], [false, pair[1]], "%s 被拒：%s" % [pair[0], pair[1]])
		t.check(r["state"] == s, "%s：状态、落点和撤销记录都没变" % pair[0])
		t.check((r["result"]["look"] as Dictionary).is_empty() and (r["result"]["compare"] as Dictionary).is_empty(),
			"%s：结果里没有上一次的结论" % pair[0])
	var back := H.confirm(s, Vector2i(3, 2))
	t.check(bool(back["ok"]) and back["state"]["at"] == Vector2i(3, 2), "放回原处是合法的一步")
	t.eq(back["result"]["look"]["missing"], ["K4"], "回到原处：又缺 K4")
	var p := H.point(s, Vector2i(1, 2))
	t.eq([bool(p["ok"]), String(p["why"]), p["targets_lit"]], [false, P.WHY_TAKEN, []], "指向已占格：预览写原因，不亮")


static func run_point(t: TestCase) -> void:
	t.begin("P07-T12 · 指向只预览：圈、空格和亮起的目标；状态不变；鼠标与键盘指同一格得同一结果")
	var s := H.fresh()
	var before := H.copy(s)
	var p := H.point(s, Vector2i(0, 1))
	t.eq([bool(p["ok"]), p["targets_lit"], int(p["free"])], [true, ["K3", "K4"], 4], "指向 (0,1)：K3、K4 都亮，空格 4")
	t.eq(p["cells"], [Vector2i(0, 0), Vector2i(0, 2), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2)], "圈：盘内五格")
	t.check(s == before, "指向不改状态")
	t.eq(H.point(s, Vector2i(0, 1)), p, "同一格再指一次，结果一样")
	var here := H.point(s, Vector2i(3, 2))
	t.eq([bool(here["ok"]), here["targets_lit"]], [true, ["K3"]], "指向原处：照常预览，金阶只亮 K3")


static func run_switch(t: TestCase) -> void:
	t.begin("P07-T12 · 换起点：军功牌留在原地不自动挪；7 与 8 同格对照；撤销、恢复")
	var s := H.confirm(H.fresh(H.S_SILVER), Vector2i(0, 2))["state"] as Dictionary
	var g := H.switch(s, H.S_GOLD)
	t.eq([g["at"], int(g["points"]), g["history"]], [Vector2i(0, 2), 8, [Vector2i(3, 2)]], "银换金：军功牌仍在 (0,2)，撤销记录保留")
	t.eq(H.point(g, Vector2i(0, 2))["targets_lit"], ["K3", "K4"], "金阶同一格：K3、K4 都亮")
	t.eq(H.point(s, Vector2i(0, 2))["targets_lit"], ["K4"], "银阶同一格：只亮 K4")
	t.eq(H.switch(s, "platinum"), s, "不认识的起点不换")
	var s2 := H.confirm(g, Vector2i(0, 1))["state"] as Dictionary
	t.eq(s2["history"], [Vector2i(3, 2), Vector2i(0, 2)], "再放 (0,1)：记两步")
	var u1 := H.undo(s2)
	var u2 := H.undo(u1["state"])
	t.eq([u1["state"]["at"], u2["state"]["at"]], [Vector2i(0, 2), Vector2i(3, 2)], "撤销两次：回到 (0,2)，再回原处")
	t.eq([bool(H.undo(u2["state"])["ok"]), String(H.undo(u2["state"])["why"])], [false, "nothing"], "没有可撤销时不动")
	t.eq(H.restore(s2), H.fresh(H.S_GOLD), "恢复：本起点的原样，没有撤销记录")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T12 · 两级提示：一级只说少哪件、少几格；二级给当前阶覆盖的方向，银阶另说金阶能到斜角；达标后没有；不挪军功牌")
	var r := H.confirm(H.fresh(), Vector2i(3, 2) + Vector2i(1, 0))["result"] as Dictionary
	t.eq(_keys(H.hint(r, 1)), ["miss"], "金 (4,2) 一级：少的件")
	t.eq(H.hint(r, 1)[0]["items"], ["K3", "K4"], "一级写出少 K3、K4")
	t.eq(_keys(H.hint(r, 2)), ["miss", "reach"], "金阶二级：加覆盖方向，不再提金阶")
	t.eq(H.hint(r, 2)[1]["dirs"], [H.DIR_FOUR, H.DIR_DIAG], "金阶：四邻和斜角")
	var r7 := H.confirm(H.fresh(H.S_SILVER), Vector2i(0, 2))["result"] as Dictionary
	t.eq(_keys(H.hint(r7, 2)), ["miss", "reach", "gold"], "银阶二级：另说可以切到金阶")
	t.eq([H.hint(r7, 2)[1]["dirs"], int(H.hint(r7, 2)[2]["points"])], [[H.DIR_FOUR], 8], "银阶只到四邻；金阶 8 点")
	var met := H.confirm(H.fresh(), Vector2i(0, 2))["result"] as Dictionary
	t.eq(H.hint(met, 2), [], "达标后没有提示")
	var bad := H.confirm(H.fresh(), Vector2i(1, 2))["result"] as Dictionary
	t.eq(_keys(H.hint(bad, 1)), ["layout"], "被拒时一级只说原因")
	var room := {"ok": true, "points": 8, "look": {"met": false, "gaps": [H.G_ROOM], "missing": [], "free": 3}}
	t.eq(_keys(H.hint(room, 2)), ["room", "reach", "room_why"], "空格不够：一级少几格，二级说明军功牌进包占一格")
	t.eq([int(H.hint(room, 1)[0]["free"]), int(H.hint(room, 1)[0]["need"])], [3, 4], "空格 3，要 4")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-T12 · 只读：样本盘不变、同输入同结果；物品编号计数器、全局随机流、user:// 都不动")
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	seed(7212)
	var r0 := randi()
	seed(7212)
	var diagram0 := S.diagram(H.sample_of())
	var a := H.run_steps([Vector2i(0, 2), Vector2i(0, 1), Vector2i(1, 2)])
	var b := H.run_steps([Vector2i(0, 2), Vector2i(0, 1), Vector2i(1, 2)])
	t.eq(str(a), str(b), "同一输入两次结果一样")
	for row in H.A1:
		H.misses(row)
	for y in 6:
		for x in 8:
			H.point(H.fresh(), Vector2i(x, y))
	t.eq(S.diagram(H.sample_of()), diagram0, "样本盘没有被挪动")
	t.eq(H.board().get_item(H.pin_uid()).origin, S.PIN_AT, "样本盘上的军功牌仍在 (3,2)")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(_user_files(), files0, "user:// 下的文件不动")
