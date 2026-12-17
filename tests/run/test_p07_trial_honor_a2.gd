## P07-T12 A2 ([P07TrialHonor], [P07TrialHonorCells]): the contrast starts (bronze 0 points, K4 benched, only three
## free cells, L2-20's masked board), every legal landing cell worked out by hand and by the trial with no difference,
## the solutions per start, refusals (missing cell, taken, off the board, same spot) that keep the state and carry no
## earlier verdict, a benched target and the room condition, switching starts and undoing twice.
extends RefCounted

const H := preload("res://core/run/faith/p07_trial_honor.gd")
const C := preload("res://core/run/faith/p07_trial_honor_cells.gd")
const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")


static func run_samples(t: TestCase) -> void:
	t.begin("P07-T12 · 对照样本：铜 0 点、K4 不参战、只剩 3 格、L2-20 缺格盘；都放得下，构造的标明构造")
	for sample in H.ORDER:
		t.eq(H.sample_of(sample)["bad"], [], "%s：每件都放得下" % sample)
	t.eq([int(H.POINTS[H.S_BRONZE]), H.stage_of(0)], [0, 0], "铜阶 0 点")
	t.check(H.targets(H.S_BENCH)[1]["benched"] and not H.targets(H.S_BENCH)[0]["benched"], "不参战样本：只有 K4 标不参战")
	t.check(not H.targets(H.S_GOLD)[1]["benched"], "主样本的 K4 照常参战（样本互不影响）")
	t.eq(int(P.view(H.board(H.S_TIGHT), H.pin_uid(), 8)["free"]), 3, "只剩 3 格：B 的两格放了一块铜锭")
	t.eq(S.diagram(H.sample_of(H.S_TIGHT)).slice(1, 4), ["A3311XX.", "A42M....", "A42SS55."], "铜锭占 (5,1)–(6,1)，目标件都没挪")
	t.eq(H.targets(H.S_MASKED).map(func(e): return int(e["uid"])), [0, 0], "缺格盘没有匕首")
	t.check(H.board(H.S_MASKED).is_blocked(S.MASK_AT), "缺格盘 (7,2) 缺格")


static func run_all_cells(t: TestCase) -> void:
	t.begin("P07-T12 · 全部合法落点：手算（只看盘面）与挑战实算逐格一致，差集为空；各起点的解")
	var counts := {}
	for sample in [H.S_SILVER, H.S_GOLD, H.S_BRONZE, H.S_BENCH, H.S_TIGHT]:
		var d := C.diff(sample)
		t.eq([d["only_expected"], d["only_actual"], d["differ"]], [[], [], []], "%s：%d 个落点，预期与实测没有差集" % [sample, int(d["cells"])])
		counts[sample] = int(d["cells"])
	t.eq([int(counts[H.S_GOLD]), int(counts[H.S_TIGHT])], [35, 33], "金：48 格去掉原处与 12 个占用格，35 个落点；只剩 3 格的盘多占两格，33 个")
	t.eq(C.solutions(H.S_GOLD), [Vector2i(0, 1), Vector2i(0, 2)], "金阶两解：(0,1)、(0,2)")
	for sample in [H.S_SILVER, H.S_BRONZE, H.S_BENCH, H.S_TIGHT]:
		t.eq(C.solutions(sample), [], "%s：无解" % sample)
	var e7 := C.expected(H.S_SILVER)
	var e8 := C.expected(H.S_GOLD)
	var both7 := 0
	for c in e7:
		if (e7[c]["lit"] as Array).has("K3") and (e7[c]["lit"] as Array).has("K4"):
			both7 += 1
	t.eq(both7, 0, "银阶没有一格同时照到 K3、K4")
	t.eq([e7[Vector2i(0, 2)]["lit"], e8[Vector2i(0, 2)]["lit"]], [["K4"], ["K3", "K4"]], "同格 (0,2)：7 点只有 K4，8 点 K3、K4")


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-T12 · 拒绝：缺格（原 masked 盘）、已占、越界、原位；有效落点后的拒绝不改状态、不留旧结论")
	var m := H.fresh(H.S_MASKED)
	var r := H.confirm(m, S.MASK_AT)
	t.eq([bool(r["ok"]), String(r["why"])], [false, P.WHY_MISSING], "缺格 (7,2)：拒绝 missing")
	t.check(r["state"] == m and (r["result"]["look"] as Dictionary).is_empty(), "缺格：状态不变，没有结论")
	var ok := H.confirm(m, Vector2i(1, 2))
	t.check(bool(ok["ok"]) and ok["result"]["look"]["missing"] == ["K3", "K4"], "缺格盘上照常能放，但没有目标件")
	var s := H.confirm(H.fresh(), Vector2i(0, 1))["state"] as Dictionary
	for pair in [[Vector2i(2, 1), P.WHY_TAKEN], [Vector2i(0, -1), P.WHY_OUT], [Vector2i(0, 1), H.WHY_SAME]]:
		var x := H.confirm(s, pair[0])
		t.eq([bool(x["ok"]), String(x["why"]), x["state"]["at"], x["state"]["history"]], [false, pair[1], Vector2i(0, 1), [S.PIN_AT]],
			"%s 被拒：军功牌仍在 (0,1)，记录不变" % pair[0])
		t.check((x["result"]["look"] as Dictionary).is_empty(), "%s：结果不带上一次的「达标」" % pair[0])


static func run_bench_and_room(t: TestCase) -> void:
	t.begin("P07-T12 · 不参战的 K4 在圈里也不算；只剩 3 格时空格条件拦住，提示说少几格、军功牌进包占一格")
	var r := H.confirm(H.fresh(H.S_BENCH), Vector2i(0, 2))["result"] as Dictionary
	t.eq([r["look"]["lit"], r["look"]["missing"], bool(r["look"]["met"])], [["K3"], ["K4"], false], "K4 不参战：(0,2) 只有 K3 受益")
	var skipped: Array = r["compare"]["after"]["skipped"]
	t.eq(skipped.map(func(e): return [H.short_of(int(e["uid"]), H.S_BENCH), String(e["why"])]), [["K4", P.SKIP_BENCHED]], "K4 标为不参战")
	var tight := H.confirm(H.fresh(H.S_TIGHT), Vector2i(0, 2))["result"] as Dictionary
	t.eq([tight["look"]["lit"], tight["look"]["gaps"], int(tight["look"]["free"]), int(tight["look"]["short"])],
		[["K3", "K4"], [H.G_ROOM], 2, 2], "只剩 3 格放 (0,2)：K3、K4 都亮，但空格 2，差 2 格")
	t.eq(H.hint(tight, 2).map(func(h): return String(h["key"])), ["room", "reach", "room_why"], "提示：少几格；二级说明进包占一格")
	var off := H.confirm(H.fresh(H.S_TIGHT), Vector2i(2, 0))["result"] as Dictionary
	t.eq([int(off["look"]["free"]), off["look"]["gaps"]], [3, [H.G_MISS, H.G_ROOM]], "放到包外 (2,0)：不占格，仍只有 3 格")
	t.eq(S.diagram(H.sample_of(H.S_TIGHT))[2], "A42M....", "目标件没有被挤走")


static func run_switch(t: TestCase) -> void:
	t.begin("P07-T12 · 换题：同一张盘（银、金、铜）军功牌不动；换到别的盘从头开始；有效落点后撤销两次；再开一题无旧结果")
	var s := H.confirm(H.fresh(H.S_GOLD), Vector2i(0, 2))["state"] as Dictionary
	s = H.confirm(s, Vector2i(0, 1))["state"]
	var bronze := H.switch(s, H.S_BRONZE)
	t.eq([bronze["at"], int(bronze["points"]), bronze["history"]], [Vector2i(0, 1), 0, [S.PIN_AT, Vector2i(0, 2)]], "金换铜：同一张盘，军功牌不动")
	var lit0 := H.confirm(bronze, Vector2i(0, 2))["result"]["look"] as Dictionary
	t.eq([lit0["gaps"], lit0["lit"]], [[H.G_INERT, H.G_MISS], ["K4"]], "铜阶 (0,2)：只标位置，不算受益")
	t.eq(H.switch(s, H.S_TIGHT), H.fresh(H.S_TIGHT), "换到只剩 3 格的盘：从头开始")
	t.eq(H.switch(H.fresh(H.S_TIGHT), H.S_GOLD), H.fresh(H.S_GOLD), "换回主盘：从头开始")
	var u := H.undo(H.undo(s)["state"])
	t.eq([u["state"]["at"], u["state"]["history"]], [S.PIN_AT, []], "撤销两次：回到原处，没有可撤销")
