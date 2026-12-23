## P07-T16 trial "go around a fight, keep the first fight's shield" ([P07TrialStar]) on L2-07's star change
## ([P07StarRerollPractice], FULL sample, 04P3 held, both uses left). The route 0 → 1 → 5 → 10 → 11 is given; the
## trial allows two normal battle points (1 on the route, 6 on a side road). Goal: 11 is the chapter's first fight and
## Hold Fast gives there at least 8 shield. Judged from the practice's own fight row; never from a plan, a node number
## or a button order. The chances and why each type is out are the practice's own table.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_star.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")


static func _graph_json(t: P07TrialStar) -> String:
	return JSON.stringify(t.practice.graph().to_dict())


static func _rows(t: P07TrialStar) -> Dictionary:
	var out := {}
	for row in t.rows():
		out[int(row["id"])] = String(row["why"])
	return out


static func _chances(lk: Dictionary) -> Array:
	var out: Array = []
	for row in lk["chances"]:
		out.append([String(row[0]), int(row[1]), int(row[2])])
	return out


static func run_facts(t: TestCase) -> void:
	t.begin("P07-T16 · 起点：全池样图、持守成、本章两次；路线 0→1→5→10→11；只许改 1 号（路上）和 6 号（支路）")
	var s := T.fresh()
	t.eq([s.left(), s.here(), s.phase, s.practice.held()], [2, 0, T.PH_PLAN, [K.P3]], "起点 0，两次，规划中，只持守成")
	t.eq(s.practice.map_key, M.FULL, "复用 L2-07 的全池样图")
	var g := s.practice.graph()
	for k in T.ROUTE.size() - 1:
		t.check(g.neighbors(int(T.ROUTE[k])).has(int(T.ROUTE[k + 1])), "路线 %d→%d 有路" % [int(T.ROUTE[k]), int(T.ROUTE[k + 1])])
	t.check(not T.ROUTE.has(6), "6 号不在路线上（支路）")
	var types := []
	for id in T.ROUTE:
		types.append(String(NodeEvents.effective_type(g.get_node(int(id)))))
	t.eq(types, ["spawn", "battle", "event", "chest", "battle"], "路线：出生 → 战斗 → 事件 → 宝箱 → 战斗")
	t.eq(_rows(s), {1: "", 6: "", 11: R.N_FAR, 14: R.N_HUNTER, 17: R.N_ANCHOR, 19: R.N_NEEDS_FAR},
		"战斗点：1、6 可改；11 超距、14 猎手、17 委托、19 恰好 3 边要远引")
	t.eq(String(s.pick(5)["why"]), T.X_OFF, "5 号按原演练可改，但不在本题两处")
	t.eq([int(s.row_of(1)["dist"]), int(s.row_of(6)["dist"]), int(s.row_of(11)["dist"])], [1, 2, 4], "1 号 1 边、6 号 2 边、11 号 4 边")
	var l1 := s.look(1)
	t.eq(_chances(l1), [["event", 2, 7], ["search", 2, 7], ["chest", 1, 7], ["rest", 1, 7], ["shop", 1, 7]],
		"1 号去掉战斗：搜索、事件各 2/7，商店、休息、宝箱各 1/7")
	t.eq(l1["out"], [{"type": "battle", "why": T.O_SAME, "by": -1}], "1 号只去掉原类")
	var l6 := s.look(6)
	t.eq(_chances(l6), [["event", 2, 6], ["search", 2, 6], ["chest", 1, 6], ["shop", 1, 6]],
		"6 号去掉战斗和休息：2/6、2/6、1/6、1/6")
	t.eq(l6["out"], [{"type": "battle", "why": T.O_SAME, "by": -1}, {"type": "rest", "why": T.O_ADJACENT, "by": 9}],
		"6 号：原类 + 邻接 9 号休息")
	t.eq([float(l1["total"]), float(l6["total"])], [7.0, 6.0], "实际分母 7 和 6")
	# 去掉的 + 表里的 = 本图权重里大于 0 的全部
	for lk in [l1, l6]:
		var all: Array = []
		for row in lk["chances"]:
			all.append(String(row[0]))
		for o in lk["out"]:
			all.append(String(o["type"]))
		all.sort()
		var want: Array = []
		for k in s.practice.weights():
			if float(s.practice.weights()[k]) > 0.0:
				want.append(String(k))
		want.sort()
		t.eq(all, want, "%d 号：表里的与去掉的合起来正好是本图权重" % int(lk["id"]))
	t.eq(_chances(l1), _chances({"chances": s.practice.preview(1)["chances"]}), "概率就是原演练的预览")
	var b := s.base()
	t.eq([int(b["first"]["id"]), int(b["first"]["left"]), int(b["first"]["shield"])], [1, 2, 16], "原样跑一遍：首战 1 号，余 2 次，16 盾")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-T16 · A1 四行 + 倒过顺序 + 换种子：首战地点、余次、守成都取演练记录")
	var rows := T.table_a1()
	t.eq(rows.size(), 10, "十行")
	for row in rows:
		t.eq(row["got"], row["want"], "%s：%s" % [String(row["key"]), str(row["want"])])
		t.check(int(row["ref"]) >= 0, "%s：首战有记录行" % String(row["key"]))
	var by := {}
	for row in rows:
		by[String(row["key"])] = row
	t.eq(by["both"]["types"], by["both_turned"]["types"], "倒过两次改点顺序：抽到的一样")
	t.eq(by["b_both"]["types"], by["b_both_turned"]["types"], "换种子后倒过顺序也一样")
	t.check(str(by["both"]["types"]) != str(by["b_both"]["types"]), "换种子：抽到的类型不同（%s / %s）" % [str(by["both"]["types"]), str(by["b_both"]["types"])])
	for k in ["only_1", "b_only_1", "both", "b_both"]:
		var ty := String(by[k]["types"][1])
		t.check(not P.FIGHTS.has(StringName(ty)), "%s：1 号改成 %s，不再开打" % [k, ty])
	# 判定只看记录：同样改 1 号，没走路线就没有首战，不能按预计盾量判达标
	var s := T.fresh()
	s.pick(1)
	s.confirm({"id": "a", "ver": s.ver})
	var j0 := s.judge()
	t.eq([String(j0["state"]), bool(j0["met"]), int(j0["node"])], [T.V_PLAN, false, -1], "改了还没走：没有首战，不判达标")
	s.end_plan()
	var j1 := s.judge()
	t.eq(String(j1["state"]), T.V_PLAN, "结束规划还没走：同样不判")
	s.walk_all()
	var j2 := s.judge()
	t.eq([String(j2["state"]), bool(j2["met"]), int(j2["node"]), int(j2["shield"]), int(j2["short"])], [T.V_MET, true, 11, 8, 0], "走完：11 号首战 8 盾，达标")
	t.eq(j2["diff"], {"node_from": 1, "node_to": 11, "shield_from": 16, "shield_to": 8, "uses": 1}, "对照：首战 1 → 11，盾 16 → 8，用掉 1 次")
	t.eq(j2["changed"], [{"id": 1, "from": "battle", "to": String(by["only_1"]["types"][1]), "kept": false}], "实际改点：1 号")
	t.eq(j2["arrived"], [1], "到达记录：1 号")
	# 改掉记录里的盾：判定跟着记录走
	var fake := T.fresh()
	fake.pick(1)
	fake.confirm({"id": "a", "ver": fake.ver})
	fake.end_plan()
	fake.walk_all()
	((fake.practice.record["battles"] as Array)[0] as Dictionary)["shield"] = 4
	var jf := fake.judge()
	t.eq([String(jf["state"]), int(jf["short"])], [T.V_SHORT, 4], "记录里首战盾 4：判缺盾 4（不按按钮或编号给盾）")
	# 只改 6：首战仍在 1 号
	var six := T.play([6])
	t.eq([String(six["judge"]["state"]), int(six["judge"]["node"]), int(six["judge"]["shield"])], [T.V_EARLY, 1, 8], "只改 6：仍过早")
	t.eq((six["judge"]["later"] as Array).size(), 1, "11 号是后续战")
	t.eq(int(six["judge"]["later"][0]["shield"]), 4, "后续战每余一次 +4：余 1 次给 4")


static func run_steps(t: TestCase) -> void:
	t.begin("P07-T16 · 规划与行走：取消不扣、同一请求不重扣、过期拒、走后不能改、只能沿路线走")
	var s := T.fresh()
	t.eq(String(s.confirm({"id": "x"})["why"]), T.X_NO_PICK, "没选就确认：拒")
	t.check(bool(s.pick(6)["ok"]), "选 6")
	t.check(bool(s.pick(6)["res"].get("same", false)), "再点 6：不变")
	t.eq(String(s.cancel()["why"]), "", "取消")
	t.eq([s.left(), s.draft], [2, -1], "取消不扣")
	t.eq(String(s.cancel()["why"]), T.X_NO_DRAFT, "没有草稿可撤")
	s.pick(1)
	var v := s.ver
	s.pick(6)
	t.eq(String(s.confirm({"id": "old", "ver": v})["why"]), T.X_STALE, "选择变了，旧请求过期")
	t.eq(s.left(), 2, "过期不扣")
	var c1 := s.confirm({"id": "c1", "ver": s.ver})
	t.eq([bool(c1["ok"]), int(c1["res"]["id"]), String(c1["res"]["from"]), int(c1["res"]["left"])], [true, 6, "battle", 1], "确认 6：原类战斗，剩 1")
	var c2 := s.confirm({"id": "c1", "ver": s.ver})
	t.eq([bool(c2["res"]["repeat"]), s.left()], [true, 1], "同一请求再来：照旧答复，不再扣")
	t.eq(String(s.pick(6)["why"]), R.N_CHANGED, "6 号本章改过，不能再改")
	t.eq(String(s.step()["why"]), T.X_PLANNING, "规划中不能走")
	t.eq(String(s.end_plan()["why"]), "", "结束规划")
	t.eq(String(s.pick(1)["why"]), T.X_WALKING, "出发后不能再改")
	t.eq(String(s.back()["why"]), T.X_START, "起点不能后退")
	var st := s.step()
	t.eq([int(st["res"]["id"]), int(st["res"]["fight"]["shield"])], [1, 8], "走到 1 号：首战，余 1 次 8 盾")
	s.walk_all()
	t.eq(s.here(), 11, "走到 11 号")
	t.eq(String(s.step()["why"]), T.X_END, "路线到头")
	t.eq(String(s.judge()["state"]), T.V_EARLY, "首战在 1 号：仍过早")


static func run_untouched(t: TestCase) -> void:
	t.begin("P07-T16 · 不碰别处：物品编号、全局随机、L2-07 原演练照常独立运行")
	var uid0 := ItemInstance._next_uid
	seed(4242)
	var want := randi()
	seed(4242)
	T.table_a1()
	var s := T.fresh(T.S_TWO)
	s.pick(1)
	s.confirm({"id": "a", "ver": s.ver})
	s.judge()
	t.eq(randi(), want, "全局随机流未被消耗")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数未动")
	var pr := P.open(M.FULL)
	t.eq(pr.left(), 2, "L2-07 原演练照常开局")
	t.eq(String(pr.confirm(1)["why"]), "", "原演练照常改 1 号")
	t.eq(pr.left(), 1, "原演练自己扣自己的")
	t.eq(T.fresh().left(), 2, "本题不受原演练影响")
	var a := T.fresh()
	var b := T.fresh()
	t.eq(_graph_json(a), _graph_json(b), "两次开题：地图一样")
	a.pick(1)
	a.confirm({"id": "a", "ver": a.ver})
	t.eq(b.left(), 2, "两份副本互不影响")
