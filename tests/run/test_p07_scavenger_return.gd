## P07-L2-08 A1 "pick it up on the way back" ([P07ScavengerReturn], [P07ScavengerReturnMaps],
## [P07ScavengerReturnPractice]) on the practice's sample map: when a return is judged and when not (the start, a
## first visit, a special node, a portal or forced move, waiting, judged already, full, the middle nodes of a walk,
## an interrupted walk), 35% / 50% with the pocket / 20% one more try and what they cost, three hits a chapter, the
## empty pool, 07P2 stores and redeems, 07P4 counts first returns, a forced encounter shows the same items later,
## the same path by hand and as one walk, save and load, and the practice leaving the uid counter, the global random
## stream and user:// alone.
extends RefCounted

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


## The first roll at [param id] in chapter [param c] for [param seed_base]
static func first(seed_base: int, id: int, c: int = 1) -> float:
	return R.stream(seed_base, c, id, "first").randf()


static func again_roll(seed_base: int, id: int, c: int = 1) -> float:
	return R.stream(seed_base, c, id, "again").randf()


## The first seed (from 1) whose first rolls hit ([code]true[/code]) or miss ([code]false[/code]) as [param want]
## ({id: hit}); [param extra] more conditions on the seed
static func seed_where(want: Dictionary, extra: Callable = Callable()) -> int:
	for s in range(1, 20000):
		var ok := true
		for id in want:
			if (first(s, int(id)) < R.CHANCE) != bool(want[id]):
				ok = false
				break
		if ok and (not extra.is_valid() or bool(extra.call(s))):
			return s
	return -1


static func walk(p: P, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append(p.step_to(int(id)))
	return out


static func _judges(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return String(r["judge"]))


static func run_pool(t: TestCase) -> void:
	t.begin("回头捡 · 物品池：只用本图普通点允许的非特殊品，按工料、食材、药品、矿物分，白绿两档；空池样本为空")
	var pool := M.pool_of(M.LOOP)
	var it := M.items()
	t.eq(M.exclude_tags(), ["treasure"], "样图的搜索剔除读自 standard.json：treasure")
	for c in R.CLASSES:
		for r in 2:
			for id in (pool[c] as Array)[r]:
				var d := it.get_def(StringName(id))
				if R.class_of(d) != c or d.rarity != r or d.has_tag(&"treasure"):
					t.check(false, "%s 不该在 %s 第 %d 档" % [id, c, r])
	t.eq([(pool[R.C_CRAFT][0] as Array).size() > 0, (pool[R.C_FOOD][0] as Array).size() > 0, (pool[R.C_REMEDY][1] as Array).size() > 0,
		(pool[R.C_ORE][0] as Array).size() > 0], [true, true, true, true], "四类都有物")
	t.eq(R.class_of(it.get_def(&"game_meat")), R.C_FOOD, "既是素材又是食材的肉只入食材一类")
	t.eq(R.class_of(it.get_def(&"oak_log")), R.C_CRAFT, "橡木是工料")
	var sourced := {}
	for id in it.ids():
		sourced[StringName(id)] = true
	var whys := {}
	for id in it.all_ids():
		var d := it.get_def(StringName(id))
		var w := R.pool_why(d, sourced.has(StringName(id)), ["treasure"])
		if w != R.P_OK and not whys.has(w):
			whys[w] = String(id)
	for w in [R.P_SOURCE, R.P_MAP, R.P_MONEY, R.P_GEAR, R.P_CLASS, R.P_QUALITY]:
		t.check(whys.has(w), "有被「%s」挡下的物（例：%s）" % [w, whys.get(w, "-")])
	for id in it.all_ids():
		var d := it.get_def(StringName(id))
		if d.is_commission() or d.is_unique() or d.is_signature() or d.is_bullion() or d.has_tag(&"weapon"):
			for c in R.CLASSES:
				if ((pool[c] as Array)[0] as Array).has(String(id)) or ((pool[c] as Array)[1] as Array).has(String(id)):
					t.check(false, "%s（任务 / 唯一 / 专属 / 钱 / 武器）进了池" % id)
	t.eq(R.pool_size(M.pool_of(M.EMPTY)), 0, "空池样本（构造）一件没有")
	t.eq(M.ground_cap(M.CROWDED), 2, "地上挤样本（构造）只放得下两件")


static func run_when(t: TestCase) -> void:
	t.begin("回头捡 · 什么时候判：本章步行回到到过的普通点、首次回访才判；起点、首访、特殊点、传送、强移、等待、已判都不判")
	var s := seed_where({1: false, 4: false, 5: false, 3: false})
	var p := P.open(M.LOOP, [], {"seed": s})
	t.eq(_judges(walk(p, [1, 0, 1])), [R.J_FIRST, R.J_START, R.J_OK], "去 1 号是首访，回起点不算，再到 1 号判一次")
	t.eq(String(p.judged_of(1).get("result", "")), "miss", "1 号这次落空，记已判")
	t.eq(_judges(walk(p, [0, 1])), [R.J_START, R.J_JUDGED], "反复走同一条边：1 号不再判")
	t.eq(_judges(walk(p, [0, 7, 0, 7])), [R.J_START, R.J_SPECIAL, R.J_START, R.J_SPECIAL], "固定商店是原有特殊点：首访、回访都不判")
	t.eq(_judges(walk(p, [8, 9, 5, 4, 0])), [R.J_FIRST, R.J_FIRST, R.J_FIRST, R.J_FIRST, R.J_START], "一路首访")
	var t0 := p.clock()
	var w := p.wait(2)
	t.eq([String(w["why"]), p.clock() - t0, p.here()], ["", 2, 0], "原地等 2：时间走了，人没动，不算回访")
	walk(p, [1, 2, 3])
	t.eq(String(p.look(9)["judge"]), R.J_NOT_WALK, "3 号到 9 号走的是传送路：不判")
	var j0: Dictionary = p.record["judged"].duplicate(true)
	t.eq(String(p.step_to(9)["judge"]), R.J_NOT_WALK, "传送到 9 号不判")
	t.eq(String(p.force_to(5)["judge"]), R.J_NOT_WALK, "被事件推到 5 号（强移）不判")
	t.eq(p.record["judged"], j0, "传送、强移都没留下判定")
	t.eq(String(p.step_to(4)["judge"]), R.J_OK, "从 5 号走回 4 号：判")
	t.eq(String(p.step_to(5)["judge"]), R.J_OK, "5 号先前是强移到的，这回步行回来：判")
	t.eq(String(p.look(3)["why"]), P.X_NO_ROAD, "5 号到 3 号没有路")
	t.eq(p.hits(), 0, "这几处都落空（种子 %d），没有成功次数" % s)
	var res := p.next_chapter()
	t.eq([String(res["why"]), p.chapter(), p.record["judged"].size()], ["", 2, 3], "下一章：另一张图，第 1 章的三处判定按章号留着")
	t.eq(_judges(walk(p, [1, 0, 1])), [R.J_FIRST, R.J_START, R.J_OK], "第 2 章：1 号又是新点，回访又判")


static func run_chances(t: TestCase) -> void:
	t.begin("回头捡 · 概率与代价：首判 35%；翻口袋先付 1 时间升到 50%；再找一遍判空后付 1 时间再判 20%，不递归，共用上限")
	var n := 4000
	var hit := [0, 0, 0]
	for s in n:
		var fa := R.stream(s, 1, 4, "first")
		if R.roll(fa, R.chance_of(false)):
			hit[0] += 1
		var b := R.stream(s, 1, 4, "first")
		if R.roll(b, R.chance_of(true)):
			hit[1] += 1
		if R.roll(R.stream(s, 1, 4, "again"), R.AGAIN_CHANCE):
			hit[2] += 1
	t.check(absf(hit[0] / float(n) - 0.35) < 0.025, "首判 %d / %d 约 35%%" % [hit[0], n])
	t.check(absf(hit[1] / float(n) - 0.50) < 0.025, "翻口袋 %d / %d 约 50%%" % [hit[1], n])
	t.check(absf(hit[2] / float(n) - 0.20) < 0.025, "再找一遍 %d / %d 约 20%%" % [hit[2], n])

	var s := seed_where({4: false}, func(x: int) -> bool: return first(x, 4) < R.POCKET_CHANCE)
	var p := P.open(M.LOOP, [K.S4], {"seed": s})
	walk(p, [4, 0])
	var t0 := p.clock()
	var r := p.step_to(4, {"pocket": true})
	t.eq([String(r["judge"]), p.clock() - t0, String(p.judged_of(4)["result"]), bool(p.judged_of(4)["pocket"])], [R.J_OK, 2, "hit", true],
		"翻口袋：4 号首判 %.2f，35%% 会落空、50%% 命中；这一步多花 1 时间（共 2）" % first(s, 4))
	t.eq(bool(p.record["pocket"]), false, "用过就收起")
	var q := P.open(M.LOOP, [], {"seed": s})
	walk(q, [4, 0, 4])
	t.eq(String(q.judged_of(4)["result"]), "miss", "同一种子无牌：落空")
	t.eq(q.arm_pocket(true), P.X_NOT_HELD, "无牌不能翻口袋")
	var u := P.open(M.LOOP, [K.S4], {"seed": s})
	walk(u, [4, 0])
	t.eq(String(u.step_to(1, {"pocket": true})["judge"]), R.J_FIRST, "带着翻口袋走到首访的 1 号：不判")
	t.eq([u.clock(), bool(u.record["pocket"])], [3, true], "没碰上要判的点：三步三时间，不付，口袋还备着")

	var s2 := seed_where({4: false}, func(x: int) -> bool: return again_roll(x, 4) < R.AGAIN_CHANCE)
	var a := P.open(M.LOOP, [K.S2], {"seed": s2})
	walk(a, [4, 0])
	var ar := a.step_to(4)
	t.eq([bool(ar["pending"]), String(a.pending().get("kind", ""))], [true, "again"], "持再找一遍：判空后等你决定")
	t.eq(String(a.step_to(0)["why"]), P.X_PENDING, "等着时不能走")
	var t1 := a.clock()
	var ag := a.again()
	t.eq([bool(ag["hit"]), a.clock() - t1, a.hits(), String(a.judged_of(4)["result"]), String(a.judged_of(4)["again"])], [true, 1, 1, "hit", "hit"],
		"再找一遍付 1 时间，20%% 命中（%.2f），算一次成功" % again_roll(s2, 4))
	t.eq(String(a.again()["why"]), P.X_NO_PENDING, "重复回调：再按一次被拒")
	var s3 := seed_where({4: false}, func(x: int) -> bool: return again_roll(x, 4) >= R.AGAIN_CHANCE)
	var b2 := P.open(M.LOOP, [K.S2], {"seed": s3})
	walk(b2, [4, 0, 4])
	var bg := b2.again()
	t.eq([bool(bg["hit"]), b2.pending(), String(b2.judged_of(4)["result"])], [false, {}, "miss"], "重判也空：不再给第三次，记落空")
	var c2 := P.open(M.LOOP, [K.S2], {"seed": s3})
	walk(c2, [4, 0, 4])
	var t2 := c2.clock()
	c2.pass_again()
	t.eq([c2.clock() - t2, String(c2.judged_of(4)["result"])], [0, "miss"], "不找了：不付时间，记落空")


static func run_full(t: TestCase) -> void:
	t.begin("回头捡 · 每章至多成功 3 次：满额后不再判，翻口袋也关；下一章重新算")
	var s := seed_where({4: true, 1: true, 5: true})
	var p := P.open(M.LOOP, [K.S4], {"seed": s})
	walk(p, [1, 4, 5, 4, 1, 0, 4, 5])
	t.eq(p.hits(), 3, "4、1、5 号三次成功（种子 %d）" % s)
	t.eq(p.arm_pocket(true), P.X_FULL, "满额：翻口袋不开")
	walk(p, [9, 8])
	var j0: int = p.record["judged"].size()
	t.eq(String(p.step_to(9)["judge"]), R.J_FULL, "再回 9 号：满额，不判")
	t.eq([p.record["judged"].size(), p.hits()], [j0, 3], "没有新判定，也没多出成功")
	p.next_chapter()
	t.eq([p.hits(), p.arm_pocket(true)], [0, ""], "下一章成功次数归零，翻口袋又能开")


static func run_empty(t: TestCase) -> void:
	t.begin("回头捡 · 空池：命中也找不到东西，不耗成功次数，这个点仍记已查")
	var s := seed_where({4: true})
	var p := P.open(M.EMPTY, [], {"seed": s})
	walk(p, [4, 0, 4])
	t.eq([String(p.judged_of(4)["result"]), p.hits(), p.record["batches"].size()], ["empty", 0, 0], "空池：结果是「空」，成功 0 次，没有一批")
	t.eq(_judges(walk(p, [0, 4])), [R.J_START, R.J_JUDGED], "再回来不再判")


static func run_p2(t: TestCase) -> void:
	t.begin("07P2 记路：本章两个不同点落空存一份，下次成功多给一件白色工料；最多存一份，每章兑两次")
	var s := seed_where({4: false, 1: false, 5: true})
	var p := P.open(M.LOOP, [K.P2], {"seed": s})
	walk(p, [1, 4, 5, 4])
	t.eq(int(p.record["p2"]["stored"]), 0, "一处落空：还没存")
	walk(p, [1])
	t.eq([int(p.record["p2"]["stored"]), int(p.record["p2"]["got"])], [1, 1], "两个不同点落空：存一份")
	walk(p, [0, 4, 5])
	var b: Dictionary = p.record["batches"][0]
	var last: Dictionary = p.record["trace"][str(int(b["uids"].back()))]
	t.eq([String(last["how"]), String(last["cls"]), int(last["rarity"])], ["reserve", R.C_CRAFT, 0], "5 号成功：多了一件白色工料（记路）")
	t.eq([int(p.record["p2"]["stored"]), int(p.record["p2"]["used"]), int(p.record["p2"]["redeemed"]["1"])], [0, 1, 1], "存的用掉，本章兑一次")
	var q := P.open(M.LOOP, [], {"seed": s})
	walk(q, [1, 4, 5, 4, 1, 0, 4, 5])
	t.eq([int(q.record["p2"]["stored"]), (q.record["batches"][0]["uids"] as Array).size() + 1], [0, (b["uids"] as Array).size()], "无牌：不存，同一批少那一件")
	var s4 := seed_where({4: false, 1: false, 5: false, 9: false, 8: true})
	var f := P.open(M.LOOP, [K.P2], {"seed": s4})
	walk(f, [1, 4, 5, 9, 8, 9, 5, 4, 1, 4, 8])
	t.eq([int(f.record["p2"]["stored"]), int(f.record["p2"]["full"])], [0, 1], "四处落空：只存一份（第二份记满了），8 号成功时用掉")
	var c := P.open(M.LOOP, [K.P2], {"seed": s})
	walk(c, [1, 4, 5, 4, 1])
	c.record["p2"]["redeemed"]["1"] = 2     # constructed: this chapter has redeemed twice already
	walk(c, [0, 4, 5])
	t.eq([int(c.record["p2"]["stored"]), String(c.record["trace"][str(int(c.record["batches"][0]["uids"].back()))]["how"])], [1, "found"],
		"构造本章已兑两次：这次成功不多给，存的留着")


static func run_p4(t: TestCase) -> void:
	t.begin("07P4 旧地：每个不同普通点本章首次步行回访 +2 开场盾，落空也算，最多六点；传送、特殊点、拿牌前的不算")
	var s := seed_where({4: false, 1: true})
	var p := P.open(M.LOOP, [K.P4], {"seed": s})
	walk(p, [1, 4, 0, 7, 0, 4, 1])
	t.eq([p.record["p4"]["1"], p.shield_now()], [[4, 1], 4], "回 4 号（落空）、1 号（成功）：两点，盾 4；回起点、商店不算")
	walk(p, [4, 1])
	t.eq(p.shield_now(), 4, "同点再回不加")
	walk(p, [2])
	t.eq(p.record["battles"].back(), {"chapter": 1, "id": 2, "shield": 4}, "之后首到 2 号（战斗）：开场盾 4")
	var full := P.open(M.LOOP, [K.P4], {"seed": s})
	walk(full, [1, 2, 3, 6, 5, 9, 8, 4, 5, 9, 8, 4, 1, 2, 3])
	t.eq([(full.record["p4"]["1"] as Array).size(), full.shield_now(), (full.record["returns"]["1"] as Array).size()], [6, 12, 7],
		"回访七个不同点：只记六点，盾 12（满额后不判也照算回访）")
	var late := P.open(M.LOOP, [], {"seed": s})
	walk(late, [1, 4, 0, 4])
	late.take(K.P4)
	walk(late, [0, 1])
	t.eq(late.record["p4"]["1"], [1], "拿牌前回的 4 号不补，之后回的 1 号算")
	var tp := P.open(M.LOOP, [K.P4], {"seed": s})
	walk(tp, [1, 2, 3, 6, 5, 9])
	tp.step_to(3)
	t.eq(tp.record["p4"].get("1", []), [], "传送回 3 号不算")
	tp.next_chapter()
	t.eq(tp.shield_now(), 0, "下一章从 0 算")


static func run_walk(t: TestCase) -> void:
	t.begin("回头捡 · 同一路径手走与连走一样；连走碰到落地停在那里、留着余下路线一键继续；关停步只记地点；打断后没到的点不判")
	var s := seed_where({4: true, 1: false})
	var hand := P.open(M.LOOP, [], {"seed": s})
	var auto := P.open(M.LOOP, [], {"seed": s})
	walk(hand, [1, 4, 5, 9, 8])
	walk(auto, [1, 4, 5, 9, 8])
	walk(hand, [4, 1])
	t.eq(auto.walk_path(1), [4, 1] as Array[int], "8 号到 1 号的连走路线：经 4 号")
	var w := auto.walk_to(1, false)
	t.eq([(w["steps"] as Array).size(), (w["left"] as Array).size(), auto.here()], [2, 0, 1], "关停步：一口气走到 1 号")
	t.eq([auto.record["judged"], auto.record["trace"], auto.clock()], [hand.record["judged"], hand.record["trace"], hand.clock()],
		"手走与连走：判定、找到的东西、时间都一样")
	t.eq(auto.record["marks"], [4], "关停步：只在 4 号记个地点")
	var stop := P.open(M.LOOP, [], {"seed": s})
	walk(stop, [1, 4, 5, 9, 8])
	var sw := stop.walk_to(1)
	t.eq([stop.here(), Array(sw["left"]), stop.walking()], [4, [1], true], "开停步：4 号落了东西，停在 4 号，余下 1 号留着")
	t.eq(stop.ground_of(4).item_count() > 0, true, "东西在 4 号地上，不在包里（包 %d 件）" % stop.bag.item_count())
	var go := stop.walk_on()
	t.eq([stop.here(), (go["left"] as Array).size(), stop.walking(), String(stop.judged_of(1)["result"])], [1, 0, false, "miss"], "一键继续走到 1 号，1 号照判")
	var cut := P.open(M.LOOP, [], {"seed": s})
	walk(cut, [1, 4, 5, 9, 8])
	cut.walk_to(1)
	t.eq(cut.stop_walk(), true, "停在 4 号时打断")
	t.eq([cut.here(), cut.walking(), cut.judged_of(1)], [4, false, {}], "1 号没走到：不判")
	t.eq(String(cut.walk_on()["why"]), P.X_NO_WALK, "打断后没有可继续的路线")


static func run_encounter(t: TestCase) -> void:
	t.begin("回头捡 · 强制遭遇先发生：先记这个点的实物，遭遇结束后再落地；同一批，不在下一点另生成")
	var s := seed_where({4: true})
	var p := P.open(M.LOOP, [], {"seed": s})
	walk(p, [4, 0])
	p.set_encounter(4)
	var r := p.step_to(4)
	t.eq([bool(r["held"]), String(p.judged_of(4)["result"]), p.ground_of(4).item_count()], [true, "hit", 0], "进 4 号先遭遇：已判成功，地上还没有")
	var b: Dictionary = p.record["batches"][0]
	t.eq(String(b["state"]), "held", "这一批记下了，等遭遇结束")
	var uids: Array = (b["uids"] as Array).duplicate()
	for u in uids:
		t.eq(String(p.record["trace"][str(int(u))]["where"]), "found:4", "%d 号物已记下身份与地点" % int(u))
	t.eq(String(p.step_to(5)["why"]), P.X_HELD, "遭遇中不能走")
	var e := p.end_encounter()
	t.eq([String(e["why"]), int(e["landed"]), p.record["batches"].size()], ["", uids.size(), 1], "遭遇结束：同一批落在 4 号地上，没有第二批")
	var on: Array = p.ground_of(4).items().map(func(i: ItemInstance) -> int: return i.uid)
	t.eq(on, uids, "地上的就是记下的那几件")
	walk(p, [5])
	t.eq(p.record["batches"].size(), 1, "走到下一点也不多生成")


static func run_save(t: TestCase) -> void:
	t.begin("回头捡 · 存退恢复：等再找一遍、遭遇中、地上与包里，过 JSON 读回一字不差，接着走的结果与不存档相同")
	var s := seed_where({4: false, 1: true}, func(x: int) -> bool: return again_roll(x, 4) < R.AGAIN_CHANCE)
	var p := P.open(M.LOOP, [K.S2, K.P2, K.P4], {"seed": s})
	walk(p, [1, 4, 0, 4])
	var d: Dictionary = JSON.parse_string(JSON.stringify(p.to_dict()))
	var q := P.restore(d)
	t.eq(JSON.stringify(q.to_dict()), JSON.stringify(p.to_dict()), "等再找一遍时存退：一字不差")
	p.again()
	q.again()
	walk(p, [0, 1])
	walk(q, [0, 1])
	t.eq(JSON.stringify(q.to_dict()), JSON.stringify(p.to_dict()), "读档后接着走：与不存档的一样")
	var on := p.ground_of(1).items()
	t.check(not on.is_empty(), "1 号地上有东西")
	if not on.is_empty():
		var u := (on[0] as ItemInstance).uid
		p.pick(u)
		var d2: Dictionary = JSON.parse_string(JSON.stringify(p.to_dict()))
		var q2 := P.restore(d2)
		t.eq([q2.bag.has_item(u), String(q2.record["trace"][str(u)]["where"]), q2.ground_of(1).has_item(u)], [true, "bag", false], "捡进包里后存退：还在包里")
		t.eq(JSON.stringify(q2.to_dict()), JSON.stringify(p.to_dict()), "包与地上读回一字不差")
	var e := P.open(M.LOOP, [], {"seed": seed_where({4: true})})
	walk(e, [4, 0])
	e.set_encounter(4)
	e.step_to(4)
	var e2 := P.restore(JSON.parse_string(JSON.stringify(e.to_dict())))
	t.eq(e2.travel().is_holding(), true, "遭遇中存退：仍在遭遇里")
	e.end_encounter()
	e2.end_encounter()
	t.eq(JSON.stringify(e2.to_dict()), JSON.stringify(e.to_dict()), "遭遇结束后落地的是同一批")


static func run_isolation(t: TestCase) -> void:
	t.begin("回头捡 · 旧路径对照与隔离：不判的路线与原样走法时间一样；拾荒不加步数；uid 计数、全局随机流、user:// 不动")
	var files := _user_files()
	seed(8208)
	var mark := randi()
	seed(8208)
	var uid := ItemInstance._next_uid
	var s := seed_where({4: true, 1: true})
	var p := P.open(M.LOOP, [K.P2, K.P4], {"seed": s})
	var route := [1, 4, 0, 4, 1, 2, 5, 9, 8]
	walk(p, route)
	var g := M.graph_of(1)
	var plain := MapTravel.new(g, ActionClock.new())
	plain.start_at(0)
	for id in route:
		plain.step_to(int(id))
	t.eq([p.clock(), p.travel().history], [plain.clock.total, plain.history], "走同一条路：时间、足迹与原样走法一样（拾荒不加步数）")
	t.check(p.hits() > 0, "这一趟有成功（%d 次）" % p.hits())
	t.eq(ItemInstance._next_uid, uid, "物品编号计数器没动")
	t.eq(randi(), mark, "全局随机流没动")
	t.eq(_user_files(), files, "user:// 没有写入或新增")
