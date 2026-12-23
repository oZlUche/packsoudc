## P07-L1-17 A1 偷取接真实掉落（[P07TheftSettlement]）：安德烈乌斯在普通固定战点。同种子三局对照：不偷、只看「偷取」不按、
## 偷一件；第一次真要偷才锁定这一场打赢会给的尸体（原编号、原位置、原词条），胜利 = 原批次去掉偷走的那件，其余（含同名的
## 另一件、金银、包）照原样；共享次数只由 L1-16 扣一次，重按只回第一次；只有禁物 = 查空不扣不掷、记住；次数为零、旧页不锁；
## 精英点、别的角色、开关关着都没有；读回原批次与池不变。胜利走 [method NodeEvents._settle_won]（打赢之后的那一段）。
extends RefCounted

const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
## 掉落固定成这几件（敌人身上的东西清空，只留兽类掉落那条必掉的路）：两把同名小刀、一壶酒、一根金条、一个小包
const SPOILS := ["knife", "knife", "ale", "gold_bar", "bag_small"]


static func _content() -> TestSupport.Content:
	return E._content()


## 出发、走到第一个普通战点（战前屏）；掉落固定成 [param spoils]
static func _at_point(c: TestSupport.Content, spoils: Array = SPOILS, who: StringName = &"andreus", on: bool = true) -> GameFlow:
	var f := E._begin(c, who, on)
	if f == null:
		return null
	var node := E._point(f.run)
	if node == null:
		return null
	E._arrive(f, node)
	var content: Dictionary = f.run.events.pending_battle.get("content", {})
	content["items"] = []
	content["spoils"] = spoils.duplicate()
	content.erase("guaranteed_drops")
	return f


static func _node(f: GameFlow) -> MapNode:
	return f.run.events.pending_battle_node()


## 打赢这一场：走胜利结算，返回尸体里的东西（id、位置、朝向、状态），按位置排
static func _win(f: GameFlow) -> Array:
	var node := _node(f)
	var content: Dictionary = f.run.events.pending_battle.get("content", {})
	var before := f.run.pending_loot
	f.run.events._settle_won(node, &"battle", content)
	var out: Array = []
	if f.run.pending_loot != null and f.run.pending_loot != before:
		for raw in f.run.pending_loot.items():
			out.append(_sig(raw as ItemInstance))
	out.sort_custom(func(a: Array, b: Array) -> bool: return str(a) < str(b))
	return out


## 偷走的那件在锁定尸体里的样子（原位置、原朝向、原状态）
static func _locked_sig(run: RunState, key: String) -> Array:
	var f: Dictionary = (run.theft_settlement["foes"] as Dictionary).values()[0]
	var uid := int(P.entry(f["pool"], key)["uid"])
	var corpse := GridInventory.from_dict(f["corpse"], run.items)
	return _sig(corpse.get_item(uid))


static func _sig(inst: ItemInstance) -> Array:
	return [String(inst.def.id), inst.origin, inst.rotation, inst.state]


static func run_compare(t: TestCase) -> void:
	t.begin("P07-L1-17 A1 · 同种子对照：不偷 = 只看不按 = 原局；偷一件后胜利只少这一件，同名的另一件、金条、小包照给")
	var c := _content()
	var base := _at_point(c)
	t.not_null(base, "不偷的局：到战点")
	if base == null:
		return
	var original := _win(base)
	var ids: Array = original.map(func(s: Array): return s[0])
	t.check(ids.count("knife") == 2 and ids.has("ale") and ids.has("gold_bar") and ids.has("bag_small"), "原局掉落：%s" % str(ids))
	# looked, not pressed
	var look := _at_point(c)
	var v := look.steal_view()
	t.eq([bool(v["shown"]), int(v["pct"]), int(v["hand"]), String(v["why"]), bool(v["known_empty"])], [true, 100, 1, "", false],
		"「偷取 100%」第一手，没请求过不知有没有货")
	t.eq(_win(look), original, "只看不按：胜利与原局一模一样")
	t.eq((look.run.theft_settlement["foes"] as Dictionary).size(), 0, "只看不按：没有锁定任何一批")
	# steal one
	var f := _at_point(c)
	var run := f.run
	var vv := f.steal_view()
	var res := f.steal(vv)
	t.eq([bool(res["ok"]), bool(res["hit"]), int(res["hand"]), int(res["cost"]), (res["offer"] as Array).size()], [true, true, 1, 1, 1],
		"第一手 100% 偷中：扣 1，给一件候选（没有眼力）")
	t.eq(P07EncounterActions.chances(run), Vector2i(2, 3), "随机应变 2/3（只扣一次）")
	var again := f.steal(vv)
	t.eq([bool(again["replay"]), P07EncounterActions.chances(run)], [true, Vector2i(2, 3)], "同一确认再按：只回第一次，不再扣")
	var f_rec: Dictionary = (run.theft_settlement["foes"] as Dictionary).values()[0]
	var pool: Dictionary = f_rec["pool"]
	var in_pool: Array = (pool["pool"] as Array).map(func(k): return String(P.entry(pool, String(k))["id"]))
	in_pool.sort()
	t.eq(in_pool, ["ale", "knife", "knife"], "池：两把小刀各算一件、一壶酒；金条、小包不进池")
	var key := String((res["offer"] as Array)[0])
	var inst := f.steal_pick(key)
	t.not_null(inst, "拿这一件")
	if inst == null:
		return
	var stolen := _locked_sig(run, key)     # 在原批次里的位置
	t.eq([String(inst.def.id), inst.uid], [String(P.entry(pool, key)["id"]), int(P.entry(pool, key)["uid"])], "拿到的就是候选那件（原编号）")
	t.eq(f.screen, GameFlow.Screen.LOOT, "放进战利品，收进背包")
	t.eq(L.stage(P07EncounterActions.ledger(run)), L.ST_TIDY, "次数账：整理中")
	f.take_all_loot()
	t.eq([f.screen, L.stage(P07EncounterActions.ledger(run))], [GameFlow.Screen.PREBATTLE, L.ST_BACK], "收完：回到同一个敌人的战前屏")
	var v2 := f.steal_view()
	t.eq([int(v2["hand"]), int(v2["pct"])], [2, 70], "下一手是第二手 70%")
	var won := _win(f)
	var expect := original.duplicate()
	expect.erase(stolen)
	t.eq(won, expect, "胜利：原批次去掉偷走的那件，别的原位置、原词条照给")
	t.eq(won.size(), original.size() - 1, "正好少一件")


static func run_empty(t: TestCase) -> void:
	t.begin("P07-L1-17 A1 · 只有禁物：第一次查空不扣不掷、记住；再按直接说明；胜利照原样；次数为零、旧页不锁定")
	var c := _content()
	var base := _at_point(c, ["gold_bar", "bag_small"])
	var original := _win(base) if base != null else []
	var f := _at_point(c, ["gold_bar", "bag_small"])
	t.not_null(f, "到战点")
	if f == null:
		return
	var run := f.run
	var v := f.steal_view()
	t.eq([bool(v["shown"]), String(v["why"])], [true, ""], "没请求过：和有货的一样能按")
	var res := f.steal(v)
	t.eq([bool(res["ok"]), bool(res["empty"]), int(res["cost"])], [false, true, 0], "查空：没拿到、不扣")
	t.eq(P07EncounterActions.chances(run), Vector2i(3, 3), "随机应变不变")
	var v2 := f.steal_view()
	t.eq([bool(v2["known_empty"]), String(v2["why"])], [true, P07TheftSettlement.tx("empty")], "之后灰掉，写着身上没有能偷的")
	t.eq(String(f.steal(v2)["why"]), L.X_EMPTY, "再按：直接说明，不扣")
	t.eq(String(f.escape_view()["act"]), L.A_FREE, "没偷到：仍是免费必逃")
	var back := E._back(run)
	t.check(back != null and bool(P07TheftSettlement.view(back)["known_empty"]), "读回：仍知道没货")
	t.eq(_win(f), original, "胜利：金条、小包照原样")
	# zero chances / stale page: nothing locked
	var g := _at_point(c)
	g.run.skills.uses_left[String(P07EncounterActions.AMBUSH)] = 0
	var gv := g.steal_view()
	t.eq(String(gv["why"]), P07TheftSettlement.tx("left"), "次数为零：灰，写着不够")
	t.eq([String(g.steal(gv)["why"]), (g.run.theft_settlement["foes"] as Dictionary).size()], [L.X_LEFT, 0], "按了：不锁定、不扣")
	var h := _at_point(c)
	var old := h.steal_view()
	old["ver"] = int(old["ver"]) - 1
	t.eq([String(h.steal(old)["why"]), (h.run.theft_settlement["foes"] as Dictionary).size()], [P07TheftSettlement.X_STALE, 0], "旧页：过期，不锁定")


static func run_where(t: TestCase) -> void:
	t.begin("P07-L1-17 A1 · 只在普通固定战点、安德烈乌斯、开关开着；精英点与别的角色没有「偷取」，胜利照原流程")
	var c := _content()
	var f := E._begin(c)
	if f == null:
		t.check(false, "开得了局")
		return
	var elite := E._point(f.run, &"elite")
	t.check(elite != null, "有精英点")
	if elite != null:
		E._arrive(f, elite)
		t.eq(bool(f.steal_view()["shown"]), false, "精英点：没有")
	var other := _at_point(c, SPOILS, &"brutus")
	t.check(other != null and not bool(other.steal_view()["shown"]), "别的角色：没有")
	var off := _at_point(c, SPOILS, &"andreus", false)
	t.check(off != null and off.run.theft_settlement.is_empty() and not bool(off.steal_view()["shown"]), "开关关着：没有记录、没有键")
	if off != null:
		t.eq(off.run.to_dict().has("theft_settlement"), false, "存档不多一个键")


static func run_back(t: TestCase) -> void:
	t.begin("P07-L1-17 A1 · 读回：锁定的原批次、池、已偷都在；锁定用过的编号留出，之后新东西不撞号；读回后胜利照样少那一件")
	var c := _content()
	var base := _at_point(c)
	var original := _win(base) if base != null else []
	var f := _at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var res := f.steal(f.steal_view())
	var key := String((res["offer"] as Array)[0])
	f.steal_pick(key)
	var stolen := _locked_sig(f.run, key)
	f.take_all_loot()
	var snap := P07TheftSettlement.snapshot(f.run, _node(f))
	var back := E._back(f.run)
	t.check(back != null, "读得回来")
	if back == null:
		return
	t.eq(P07TheftSettlement.snapshot(back, back.events.pending_battle_node()), snap, "池快照一致（剩余、每一手）")
	var top := int(((back.theft_settlement["foes"] as Dictionary).values()[0] as Dictionary)["top"])
	t.check(ItemInstance.create(c.items.get_def(&"ale")).uid > top, "新东西的编号在锁定那批之后")
	var won: Array = []
	back.events._settle_won(back.events.pending_battle_node(), &"battle", back.events.pending_battle.get("content", {}))
	for raw in back.pending_loot.items():
		won.append(_sig(raw as ItemInstance))
	won.sort_custom(func(a: Array, b: Array) -> bool: return str(a) < str(b))
	var expect := original.duplicate()
	expect.erase(stolen)
	t.eq(won, expect, "读回后打赢：同样只少偷走的那件")


## 偷一手、拿第一件、收进背包（回到战前屏）。返回 steal 的结果
static func _one(f: GameFlow) -> Dictionary:
	var res := f.steal(f.steal_view())
	if bool(res.get("hit", false)):
		f.steal_pick(String((res["offer"] as Array)[0]))
		f.take_all_loot()
	return res


static func run_second(t: TestCase) -> void:
	t.begin("P07-L1-17 A2 · 第二手：踩点三份无洞察 85%、有洞察 95%（带标记的输入），第三手回到 40%；存退不改")
	var c := _content()
	var f := _at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var run := f.run
	var s := P07EncounterActions.ledger(run)
	s["cards"] = {"case_mark": 3}
	run.encounter_actions["ledger"] = s
	t.eq(int(f.steal_view()["pct"]), 100, "第一手照样 100%（踩点只改第二手）")
	_one(f)
	t.eq(int(f.steal_view()["pct"]), 85, "第二手：70 + 3 × 5 = 85%")
	P07TheftSettlement.mark_insight(run, _node(f), true)
	t.eq(int(f.steal_view()["pct"]), 95, "有洞察：70 + 3 × 10 封顶 95%")
	var back := E._back(run)
	t.check(back != null and int(P07TheftSettlement.view(back)["pct"]) == 95, "读回：仍 95%")
	run.skills.uses_left[String(P07EncounterActions.AMBUSH)] = 3
	var r2 := _one(f)
	if bool(r2.get("hit", false)):
		t.eq(int(f.steal_view()["pct"]), 40, "第三手回到 40%")
	else:
		t.eq(L.stage(P07EncounterActions.ledger(run)), L.ST_FORCED, "第二手失手：被抓")


static func run_miss(t: TestCase) -> void:
	t.begin("P07-L1-17 A2 · 失手：扣次、不拿本手的东西、先前所得保留、只能迎战（没有逃跑、偷袭、偷取）；胜利照样少先前拿走的")
	var c := _content()
	var many := ["knife", "knife", "ale", "ale", "ale", "ale", "knife", "gold_bar"]     # 池够大：失手前不会拿空
	var base := _at_point(c, many)
	var original := _win(base) if base != null else []
	var f := _at_point(c, many)
	if f == null:
		t.check(false, "到战点")
		return
	var run := f.run
	run.skills.raise_cap(P07EncounterActions.AMBUSH, 6)
	run.skills.uses_left[String(P07EncounterActions.AMBUSH)] = 9
	var first := f.steal(f.steal_view())
	var k1 := String((first["offer"] as Array)[0])
	var s1 := _locked_sig(run, k1)
	f.steal_pick(k1)
	f.take_all_loot()
	var taken: Array = [s1]
	var miss := {}
	for _i in 6:
		var v := f.steal_view()
		if String(v["why"]) != "":
			break
		var left := P07EncounterActions.chances(run).x
		var r := f.steal(v)
		if not bool(r.get("hit", true)):
			miss = r
			t.eq([int(r["cost"]), P07EncounterActions.chances(run).x], [1, left - 1], "失手也扣 1")
			break
		var k := String((r["offer"] as Array)[0])
		taken.append(_locked_sig(run, k))
		f.steal_pick(k)
		f.take_all_loot()
	t.check(not miss.is_empty(), "第 %d 手失手（成功率逐手下降）" % int(miss.get("hand", 0)))
	if miss.is_empty():
		return
	t.eq(f.screen, GameFlow.Screen.PREBATTLE, "仍在战前屏")
	t.eq([L.stage(P07EncounterActions.ledger(run)), bool(f.escape_view()["shown"])], [L.ST_FORCED, false], "被抓：没有逃跑")
	var back := E._back(run)
	t.check(back != null and L.stage(P07EncounterActions.ledger(back)) == L.ST_FORCED, "被抓读回：仍只能迎战")
	t.eq(String(f.steal_view()["why"]), P07TheftSettlement.tx("forced"), "偷取灰：被发现了，只能迎战")
	t.check(P07EncounterActions.ambush_why(run) != "", "偷袭灰")
	var won := _win(f)
	var expect := original.duplicate()
	for sig in taken:
		expect.erase(sig)
	t.eq(won, expect, "胜利：少的正好是先前拿走的 %d 件，失手那一手没拿东西" % taken.size())


static func run_drop(t: TestCase) -> void:
	t.begin("P07-L1-17 A2 · 整理时不要了：不回池、不退次数，已偷与原始格数照算；胜利不发回")
	var c := _content()
	var base := _at_point(c)
	var original := _win(base) if base != null else []
	var f := _at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var run := f.run
	var r := f.steal(f.steal_view())
	var k := String((r["offer"] as Array)[0])
	var sig := _locked_sig(run, k)
	f.steal_pick(k)
	t.eq(P07TheftSettlement.tidying(run), k, "正在整理这一件")
	f.discard_loot()
	t.eq([f.screen, L.stage(P07EncounterActions.ledger(run)), P07EncounterActions.chances(run)], [GameFlow.Screen.PREBATTLE, L.ST_BACK, Vector2i(2, 3)],
		"丢掉：回战前屏，次数不退")
	var snap := P07TheftSettlement.snapshot(run, _node(f))
	t.eq([(snap["dropped"] as Array).has(k), int(snap["cells"]) > 0, String(f.escape_view()["act"])], [true, true, L.A_SLIP],
		"记着丢过、原始格数照算、仍是「溜走」")
	t.eq([int(snap["load"]), int(snap["cap"])], [run.carry_weight(), run.carry_capacity()], "交 L1-18：实际负重与上限")
	var won := _win(f)
	var expect := original.duplicate()
	expect.erase(sig)
	t.eq(won, expect, "胜利：丢掉的那件不发回")


static func run_slip(t: TestCase) -> void:
	t.begin("P07-L1-17 A2 · 留点样例：首手拿一件后付 1 溜走，留在点上；再次挑战仍是第二手、池里少那一件；这次没偷 = 免费逃；胜利只少那一件")
	var c := _content()
	var base := _at_point(c)
	var original := _win(base) if base != null else []
	var f := _at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var run := f.run
	var r := f.steal(f.steal_view())
	var k := String((r["offer"] as Array)[0])
	var sig := _locked_sig(run, k)
	f.steal_pick(k)
	f.take_all_loot()
	var v := f.escape_view()
	t.eq([String(v["act"]), int(v["cost"])], [L.A_SLIP, 1], "偷过：逃跑换成溜走，耗 1")
	var left := P07EncounterActions.chances(run).x
	var out := f.escape_battle(v)
	t.eq([bool(out["ok"]), String(out["outcome"]), P07EncounterActions.chances(run).x], [true, L.O_STAY, left - 1], "溜走：留在点上，扣 1")
	t.eq(f.rechallenge(), "", "再次挑战")
	var sv := f.steal_view()
	var rem: Array = P07TheftSettlement.snapshot(run, _node(f))["remaining"]
	t.eq([int(sv["pct"]), rem.has(k)], [70, false], "仍按第二手（70%），偷走的那件不在池里")
	var v2 := f.escape_view()
	t.eq([String(v2["act"]), int(v2["cost"])], [L.A_FREE, 0], "这次接敌没偷：免费必逃")
	var won := _win(f)
	var expect := original.duplicate()
	expect.erase(sig)
	t.eq(won, expect, "胜利：只少先前偷走的那件")


static func run_saves(t: TestCase) -> void:
	t.begin("P07-L1-17 A2 · 各步存退：待选、整理中、回页、被抓读回都停在原处")
	var c := _content()
	var f := _at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var run := f.run
	var r := f.steal(f.steal_view())
	var k := String((r["offer"] as Array)[0])
	var b1 := E._back(run)
	t.check(b1 != null and L.stage(P07EncounterActions.ledger(b1)) == L.ST_PICK and P07TheftSettlement.open_offer(b1) == P07TheftSettlement.open_offer(run),
		"待选读回：同一手、同样的候选")
	f.steal_pick(k)
	var b2 := E._back(run)
	t.check(b2 != null and P07TheftSettlement.tidying(b2) == k and b2.pending_loot != null and b2.pending_loot.item_count() == 1,
		"整理中读回：还在整理这一件，战利品还在")
	f.take_all_loot()
	var b3 := E._back(run)
	t.check(b3 != null and L.stage(P07EncounterActions.ledger(b3)) == L.ST_BACK and int(P07TheftSettlement.view(b3)["pct"]) == 70,
		"回页读回：回到原页，下一手 70%")
	t.eq(f.screen, GameFlow.Screen.PREBATTLE, "收完回战前屏")
