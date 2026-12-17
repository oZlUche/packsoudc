## P07-T16 A2 on [P07TrialStar]: the revealed result and the retry (undo only takes back an unconfirmed pick; a reveal
## read back stays locked and is not drawn again; a retry draws the same from the same seed), a 04S1 pair waiting and
## read back as a boundary outside the trial, later fights at 4 a use left, a node arrived at once even after stepping
## back, repeated presses, protected and too-far points, a battle-only pool, special points only and a build that
## fails (no use spent, nothing changed), the two hint levels, and the A2 table.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_star.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")


static func _codes(rows: Array) -> Array:
	var out: Array = []
	for h in rows:
		out.append([int(h["level"]), String(h["code"])])
	return out


static func run_table(t: TestCase) -> void:
	t.begin("P07-T16 · A2 对照表：每行从初态按步骤走，拒绝理由与结果都对")
	for row in T.A2:
		t.eq(T.misses(row), [], String(row["name"]))


static func run_reveal(t: TestCase) -> void:
	t.begin("P07-T16 · 揭晓与重试：撤销只退草稿；读回沿用已锁结果；原条件重试同种子新副本抽到同样的")
	var s := T.fresh()
	s.pick(1)
	var c := s.confirm({"id": "a", "ver": s.ver})
	var drawn := String(c["res"]["types"][0])
	t.eq([String(c["res"]["from"]), int(c["res"]["left"]), bool(c["res"]["applied"])], ["battle", 1, true], "确认：原类战斗，剩 1，已生效")
	t.eq(String(s.cancel()["why"]), T.X_NO_DRAFT, "揭晓后撤销：没有草稿可撤")
	var back := T.load_back(JSON.parse_string(JSON.stringify(s.save())))
	t.eq([back.left(), String(NodeEvents.effective_type(back.practice.graph().get_node(1))), back.draft], [1, drawn, -1], "读回：剩 1，1 号仍是 %s，草稿不带" % drawn)
	t.eq(String(back.pick(1)["why"]), R.N_CHANGED, "读回后 1 号锁着，不能重抽")
	t.eq(JSON.stringify(back.practice.graph().to_dict()), JSON.stringify(s.practice.graph().to_dict()), "读回：地图一字不差")
	s.reset()
	t.eq([s.left(), String(NodeEvents.effective_type(s.practice.graph().get_node(1)))], [2, "battle"], "重试：新副本，1 号是战斗，两次")
	s.pick(1)
	var c2 := s.confirm({"id": "a", "ver": s.ver})
	t.eq(String(c2["res"]["types"][0]), drawn, "原条件重试：同种子抽到同样的")
	t.check(not bool(c2["res"].get("repeat", false)), "重试后同一请求号算新的（旧请求记录随副本清掉）")
	var bad := T.load_back({"v": 99})
	t.eq([bad.sample, bad.left()], [T.S_STD, 2], "版本不对的保留状态：从原题新开")


static func run_two(t: TestCase) -> void:
	t.begin("P07-T16 · 04S1 边界：两种待选、读回仍是这两种、选定前不能出发；不混入标准题")
	var s := T.fresh(T.S_TWO)
	t.check(not s.goal(), "两种待选不设目标")
	s.pick(1)
	var c := s.confirm({"id": "a", "ver": s.ver})
	var types: Array = c["res"]["types"]
	t.eq([types.size(), bool(c["res"]["pending"]), s.left()], [2, true, 1], "揭晓两种，等着选，扣 1 次")
	t.check(types[0] != types[1] and not types.has("battle"), "两种不同，都不是原类")
	t.eq(String(s.end_plan()["why"]), R.W_PENDING, "选定前不能结束规划")
	var back := T.load_back(JSON.parse_string(JSON.stringify(s.save())))
	t.eq(str(back.practice.pending()["types"]), str(types), "读回：仍是这两种")
	t.eq(String(back.choose(1)["res"]["type"]), String(types[1]), "选第二种")
	t.eq(String(NodeEvents.effective_type(back.practice.graph().get_node(1))), String(types[1]), "1 号变成所选")
	back.end_plan()
	back.walk_all()
	var j := back.judge()
	t.eq([String(j["state"]), bool(j["met"]), int(j["node"])], [T.V_MET, false, 11], "照样判出 11 号首战，但不算达标（不设目标）")
	t.eq(back.hint(1), [], "边界题没有提示")


static func run_walk(t: TestCase) -> void:
	t.begin("P07-T16 · 行走：后续战每余一次 +4；首次抵达再折返不重记；首战只记一次")
	var none := T.play([])
	var j0: Dictionary = none["judge"]
	t.eq([int(j0["first"]["shield"]), int(j0["later"][0]["id"]), int(j0["later"][0]["shield"])], [16, 11, 8], "不改：首战 16，11 号后续战余 2 次给 8")
	var s := T.fresh()
	s.pick(1)
	s.confirm({"id": "a", "ver": s.ver})
	s.end_plan()
	var st := s.step()
	t.eq([int(st["res"]["id"]), bool(st["res"]["first"]), (st["res"]["fight"] as Dictionary).is_empty()], [1, true, true], "到 1 号：首次到达，不开打")
	t.eq(String(s.back()["why"]), "", "退回 0 号")
	var again := s.step()
	t.eq([bool(again["res"]["first"]), (s.judge()["arrived"] as Array)], [false, [1]], "再到 1 号：不算首次，到达记录仍只有一条")
	s.walk_all()
	t.eq((s.practice.record["battles"] as Array).size(), 1, "只有 11 号一场")
	var f := T.fresh()
	f.end_plan()
	f.step()
	f.back()
	f.step()
	t.eq((f.practice.record["battles"] as Array).size(), 1, "不改：到 1 号开打，退回再来不再记一场")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T16 · 两级提示：一级分开说首战地点与缺盾，二级说守成规则；不点名改哪一处")
	var s := T.fresh()
	t.eq(_codes(s.hint(1)), [[1, "walk"]], "没走：一级只说先走一遍")
	t.eq(_codes(s.hint(2)), [[1, "walk"], [2, "rule"]], "二级加规则")
	var early := T.play([])["trial"] as P07TrialStar
	t.eq(_codes(early.hint(1)), [[1, "where_early"], [1, "enough"]], "不改：首战早；盾够")
	t.eq(early.hint(1)[0]["args"], [1, 11], "首战在 1 号，目标 11 号")
	var short := T.play([1, 6])["trial"] as P07TrialStar
	t.eq(_codes(short.hint(1)), [[1, "where_ok"], [1, "short"]], "两处都改：地点对，缺盾")
	t.eq(short.hint(1)[1]["args"], [0, 8, 8], "0 盾，要 8，差 8")
	t.eq(short.hint(2)[2]["args"], [int(K.NUMBERS["p3_first"]), int(K.NUMBERS["p3_later"])], "二级：首战每余一次 +8，之后 +4")
	for h in short.hint(2):
		for a in h["args"]:
			t.check(not [1, 6].has(int(a)) or String(h["code"]) == "where_early", "提示参数不点名改点（%s %s）" % [String(h["code"]), str(h["args"])])
	t.eq(T.fresh(T.S_FAIL).hint(1), [], "边界题没有提示")


static func run_free(t: TestCase) -> void:
	t.begin("P07-T16 · 无合法替代不扣次、不换内容：仅剩原类、全特殊、改不成")
	for row in [[T.S_ONLY, 1, R.N_NO_CANDIDATE], [T.S_SPECIAL, 4, R.N_SPECIAL]]:
		var s := T.fresh(String(row[0]))
		var before := JSON.stringify(s.practice.graph().to_dict())
		t.eq(String(s.pick(int(row[1]))["why"]), String(row[2]), "%s：%d 号被拒" % [String(row[0]), int(row[1])])
		t.eq([s.left(), JSON.stringify(s.practice.graph().to_dict()) == before], [2, true], "%s：不扣，地图不变" % String(row[0]))
	var f := T.fresh(T.S_FAIL)
	var before := JSON.stringify(f.practice.graph().to_dict())
	t.eq(f.look(10)["chances"][0][0], &"battle", "改不成样本：10 号最可能变战斗")
	f.pick(10)
	t.eq(String(f.confirm({"id": "a", "ver": f.ver})["why"]), P.X_BUILD, "抽到战斗造不出敌人：改不成")
	t.eq([f.left(), JSON.stringify(f.practice.graph().to_dict()) == before, f.draft], [2, true, 10], "不扣，10 号仍是宝箱，草稿还在")
	t.check(not R.changed_at(f.practice.record, 10), "没有锁点")
