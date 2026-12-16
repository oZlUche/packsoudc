## P07-L2-08 A2 "what is picked up" ([P07ScavengerReturn], [P07ScavengerReturnCards], [P07ScavengerReturnPractice]):
## the five qual slots (explicit faithless, one card a slot, no repeats, generic picks mixed in, 07P1 needs a class),
## the count / class / quality odds and 07P1's x2 with empty classes and tiers left out, 07S1 trades the whole batch
## for one common material of its highest tier, 07S3 one green find for two whites of its class at no higher sell
## price (the two exclusive, a replacement not changed again), 07P3 lightens own finds still carried, where each
## item lands (the node's ground, middle first then left / right, reduced motion), a crowded ground that makes the
## same items wait, picking and putting, one record per item with no duplicate identity, no extra search, save and
## load in the middle of a choice, and for each of the eight cards: no card / held but unused / used.
extends RefCounted

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")

## The node the samples come back to: 0 → 4 → 0 → 4 judges 4 once
const AT := 4


static func first(seed_base: int, id: int, c: int = 1) -> float:
	return R.stream(seed_base, c, id, "first").randf()


## The batch the practice will draw at [param id] for [param seed_base] (chapter 1)
static func drawn(seed_base: int, id: int, prefer: String = "", key: String = M.LOOP) -> Array:
	return R.draw_batch(M.pool_of(key), R.stream(seed_base, 1, id, "batch"), prefer)


## The first seed (from 1) whose first roll at [constant AT] hits and whose batch passes [param ok] (Array → bool)
static func hit_seed(ok: Callable = Callable(), prefer: String = "", key: String = M.LOOP) -> int:
	for s in range(1, 30000):
		if first(s, AT) >= R.CHANCE:
			continue
		if not ok.is_valid() or bool(ok.call(drawn(s, AT, prefer, key))):
			return s
	return -1


static func miss_seed() -> int:
	for s in range(1, 30000):
		if first(s, AT) >= R.CHANCE:
			return s
	return -1


## The first seed whose batch at [constant AT] has a green with two whites to split into
static func split_seed() -> int:
	var pool := M.pool_of(M.LOOP)
	for x in range(1, 30000):
		if first(x, AT) >= R.CHANCE:
			continue
		for row in drawn(x, AT):
			if int(row["rarity"]) == 1 and not R.split_for(row["cls"], sell(row["id"]), pool, M.items(), M.econ(), RandomNumberGenerator.new()).is_empty():
				return x
	return -1


static func back(p: P) -> Array:
	return [p.step_to(AT), p.step_to(0), p.step_to(AT)]


static func ids_on(g: ItemStash) -> Array:
	return g.items().map(func(i: ItemInstance) -> String: return String(i.def.id))


static func uids_on(g: ItemStash) -> Array:
	return g.items().map(func(i: ItemInstance) -> int: return i.uid)


static func sell(id: String) -> int:
	return R.sell_of(M.items().get_def(StringName(id)), M.econ())


## What a player could see after a trip: time, hits, judged results, what lies where, the bag, the opening shield
static func view(p: P) -> Dictionary:
	var grounds := {}
	for node in p.grounds:
		var on := ids_on(p.grounds[node])
		if not on.is_empty():
			grounds[str(node)] = on
	var judged := {}
	for k in p.record["judged"]:
		judged[k] = String(p.record["judged"][k]["result"])
	return {"clock": p.clock(), "hits": p.hits(), "judged": judged, "grounds": grounds,
		"bag": p.bag.items().map(func(i: ItemInstance) -> String: return String(i.def.id)),
		"shield": p.shield_now(), "weight": p.move_weight(), "here": p.here()}


static func run_slots(t: TestCase) -> void:
	t.begin("取牌：明确无信才有；五个正常质变位，每位一张，可混通用，不重复；07P1 要先定一类")
	var picks: Array = []
	t.eq([K.take(picks, K.S1, false), K.offer(picks, false).size()], [K.T_NOT_FAITHLESS, 0], "选了神：不给这八张，原路径照旧")
	t.eq(K.offer(picks).size(), 9, "第一位：八张加一个通用")
	t.eq(K.take(picks, K.P1), K.T_PREFER, "07P1 不定类别拿不了")
	t.eq(K.take(picks, K.P1, true, "gems"), K.T_PREFER, "07P1 只认四类")
	t.eq(K.take(picks, K.P1, true, R.C_FOOD), K.T_OK, "07P1 定食材")
	t.eq(K.take(picks, K.P1, true, R.C_ORE), K.T_TAKEN, "同一张不能拿两次")
	t.eq(K.take(picks, K.GENERIC), K.T_OK, "第二位拿通用")
	t.eq(K.take(picks, K.GENERIC), K.T_OK, "通用可以再拿")
	t.eq(K.take(picks, "07X9"), K.T_UNKNOWN, "不是这八张")
	t.eq(K.take(picks, K.S3), K.T_OK, "第四位拿 07S3")
	t.check(not K.offer(picks).has(K.S3) and not K.offer(picks).has(K.P1), "已拿的不再出现")
	t.eq(K.take(picks, K.S4), K.T_OK, "第五位拿 07S4")
	t.eq([K.take(picks, K.S1), K.next_slot(picks), K.offer(picks).size()], [K.T_NO_SLOT, -1, 0], "五位用完")
	t.eq(picks.map(func(r: Dictionary) -> int: return int(r["slot"])), [6, 12, 18, 24, 30], "五个等级位")
	t.eq([K.held_of(picks), K.prefer_of(picks)], [[K.P1, K.S3, K.S4], R.C_FOOD], "持有三张角色牌，07P1 偏食材")
	for card in K.ALL:
		var p := P.open(M.LOOP, [{"card": card, "prefer": R.C_CRAFT}])
		t.eq(p.held(), [card], "%s 单拿可用" % card)
	var god := P.open(M.LOOP, [K.S1, K.P4], {"faithless": false})
	t.eq([god.held().size(), god.shield_now()], [0, 0], "非无信开局：一张都不持有")


static func run_odds(t: TestCase) -> void:
	t.begin("捡什么 · 件数 75/20/5，类别 45/25/15/15，品质 85/15；07P1 那一类 ×2；空类、空档去掉后重算")
	var pool := M.pool_of(M.LOOP)
	for c in R.CLASSES:
		t.check(not (pool[c][0] as Array).is_empty() and not (pool[c][1] as Array).is_empty(), "%s 白绿两档都有" % c)
	var n := 6000
	var counts := [0, 0, 0]
	var cls := {}
	var green := 0
	var items := 0
	var pref := {}
	var pref_items := 0
	var dup_bad := 0
	for s in n:
		var b := R.draw_batch(pool, R.stream(s, 1, AT, "batch"))
		counts[b.size() - 1] += 1
		var seen := {}
		for row in b:
			cls[row["cls"]] = int(cls.get(row["cls"], 0)) + 1
			green += int(row["rarity"])
			items += 1
			seen[row["id"]] = int(seen.get(row["id"], 0)) + 1
		for id in seen:
			if int(seen[id]) > 1:
				var row: Dictionary = b.filter(func(x: Dictionary) -> bool: return x["id"] == id)[0]
				if (pool[row["cls"]][int(row["rarity"])] as Array).size() >= int(seen[id]):
					dup_bad += 1
		for row in R.draw_batch(pool, R.stream(s, 1, AT, "batch"), R.C_FOOD):
			pref[row["cls"]] = int(pref.get(row["cls"], 0)) + 1
			pref_items += 1
	for i in 3:
		var want: float = R.COUNT_WEIGHTS[i] / 100.0
		t.check(absf(counts[i] / float(n) - want) < 0.02, "%d 件：%d / %d 约 %d%%" % [i + 1, counts[i], n, R.COUNT_WEIGHTS[i]])
	for c in R.CLASSES:
		var want: float = R.CLASS_WEIGHTS[c] / 100.0
		t.check(absf(int(cls.get(c, 0)) / float(items) - want) < 0.02, "%s：%d / %d 约 %d%%" % [c, int(cls.get(c, 0)), items, R.CLASS_WEIGHTS[c]])
	t.check(absf(green / float(items) - 0.15) < 0.02, "绿色 %d / %d 约 15%%" % [green, items])
	t.eq(dup_bad, 0, "同一批不重复（那一档候选不够时才会重）")
	var wants := {R.C_CRAFT: 45.0 / 125.0, R.C_FOOD: 50.0 / 125.0, R.C_REMEDY: 15.0 / 125.0, R.C_ORE: 15.0 / 125.0}
	for c in wants:
		t.check(absf(int(pref.get(c, 0)) / float(pref_items) - float(wants[c])) < 0.02, "07P1 偏食材：%s %d / %d 约 %.1f%%" % [c, int(pref.get(c, 0)), pref_items, float(wants[c]) * 100.0])
	t.eq(R.class_weights(pool, R.C_FOOD), {R.C_CRAFT: 45, R.C_FOOD: 50, R.C_REMEDY: 15, R.C_ORE: 15}, "07P1 只翻倍那一类，其余不变")
	var no_ore := pool.duplicate(true)
	no_ore[R.C_ORE] = [[], []]
	no_ore[R.C_FOOD] = [no_ore[R.C_FOOD][0], []]
	t.eq(R.class_weights(no_ore, R.C_ORE), {R.C_CRAFT: 45, R.C_FOOD: 25, R.C_REMEDY: 15}, "矿物空了：去掉后按剩下的算，偏它也不起作用")
	t.eq(R.quality_weights(no_ore, R.C_FOOD), [85, 0], "食材没有绿档：只出白")
	var ore := 0
	var food_green := 0
	for s in 2000:
		for row in R.draw_batch(no_ore, R.stream(s, 1, AT, "batch"), R.C_ORE):
			ore += int(row["cls"] == R.C_ORE)
			food_green += int(row["cls"] == R.C_FOOD and int(row["rarity"]) == 1)
	t.eq([ore, food_green], [0, 0], "空类空档一件不出")
	var one := R.empty_pool()
	one[R.C_CRAFT] = [["only"], []]
	var three: Array = []
	for s in 400:
		var b := R.draw_batch(one, R.stream(s, 1, AT, "batch"))
		if b.size() == 3:
			three = b
			break
	t.eq(three.map(func(x: Dictionary) -> String: return x["id"]), ["only", "only", "only"], "候选只有一件：才允许重复")
	t.eq(R.draw_batch(R.empty_pool(), R.stream(1, 1, AT, "batch")), [], "空池：一件不出")


static func run_swap(t: TestCase) -> void:
	t.begin("07S1 换一包：落地前看两边再选；整批换一件本批最高档的普通工料；换来的不再换；与拆件互斥；不花时间")
	var s := hit_seed(func(b: Array) -> bool: return b.size() >= 2 and b.any(func(x: Dictionary) -> bool: return int(x["rarity"]) == 1))
	t.check(s > 0, "找到一批两件以上且有绿色的种子 %d" % s)
	var keep := P.open(M.LOOP, [K.S1], {"seed": s})
	var swap := P.open(M.LOOP, [K.S1], {"seed": s})
	back(keep)
	var r: Dictionary = back(swap)[2]
	t.eq([bool(r["pending"]), int(r["landed"]), swap.ground_of(AT).item_count()], [true, 0, 0], "成功后先等选择：地上还没有")
	var b0 := swap.batch(0)
	var offer := swap.swap_offer(0)
	var def := M.items().get_def(StringName(offer))
	t.eq([R.class_of(def), def.rarity], [R.C_CRAFT, 1], "可换的是绿档普通工料（本批最高是绿）")
	t.eq(String(swap.step_to(0)["why"]), P.X_PENDING, "没选完不能走")
	var gave: Array = (b0["uids"] as Array).duplicate()
	var k := keep.keep_batch()
	var w := swap.swap_batch()
	t.eq([int(k["landed"]), int(w["landed"])], [gave.size(), 1], "保留：整批落地；换：落一件")
	t.eq(ids_on(swap.ground_of(AT)), [offer], "地上就是看到的那件")
	for u in gave:
		t.eq(String(swap.record["trace"][str(int(u))]["where"]), "gone:swapped", "%d 号换掉了" % int(u))
	var nu := int(w["uid"])
	t.eq([String(swap.record["trace"][str(nu)]["how"]), String(swap.batch(0)["choice"])], ["swap", "swapped"], "换来的记为 swap")
	t.eq([String(swap.swap_batch()["why"]), String(swap.split_item(nu)["why"])], [P.X_NO_PENDING, P.X_NO_PENDING], "换来的不再换，也不能再拆")
	t.eq(swap.clock(), keep.clock(), "换与不换花的时间一样")
	var white := hit_seed(func(b: Array) -> bool: return b.all(func(x: Dictionary) -> bool: return int(x["rarity"]) == 0))
	var wp := P.open(M.LOOP, [K.S1], {"seed": white})
	back(wp)
	t.eq(M.items().get_def(StringName(wp.swap_offer(0))).rarity, 0, "全白的一批只换白色工料")
	var sp := split_seed()
	var s3 := P.open(M.LOOP, [K.S3], {"seed": sp})
	back(s3)
	t.eq([String(s3.pending().get("kind", "")), String(s3.swap_batch()["why"])], ["batch", P.X_NOT_HELD], "只拿 07S3：等拆件时不能整批换")
	var both := P.open(M.LOOP, [K.S1, K.S3], {"seed": sp})
	back(both)
	var offers := both.split_offers(0)
	t.check(not offers.is_empty() and both.swap_offer(0) != "", "两张都拿：可拆也可换（种子 %d）" % sp)
	t.eq(String(both.split_item(int(offers.keys()[0]))["why"]) if not offers.is_empty() else "none", "", "两张都拿：拆了一件")
	t.eq(String(both.swap_batch()["why"]), P.X_NO_PENDING, "拆过就不能再整批换")


static func run_split(t: TestCase) -> void:
	t.begin("07S3 拆件：一件绿色换同类白色两件，两件普通卖价合计不超过原物；白件不能拆；拆完不能再换；不花时间")
	var pool := M.pool_of(M.LOOP)
	var s := -1
	for x in range(1, 30000):
		if first(x, AT) >= R.CHANCE:
			continue
		for row in drawn(x, AT):
			if int(row["rarity"]) == 1 and not R.split_for(row["cls"], sell(row["id"]), pool, M.items(), M.econ(), RandomNumberGenerator.new()).is_empty():
				s = x
		if s > 0:
			break
	t.check(s > 0, "找到能拆的种子 %d" % s)
	var p := P.open(M.LOOP, [K.S3], {"seed": s})
	var keep := P.open(M.LOOP, [K.S3], {"seed": s})
	back(p)
	back(keep)
	var offers := p.split_offers(0)
	t.check(not offers.is_empty(), "有可拆的绿件")
	for u in offers:
		var row: Dictionary = p.record["trace"][str(int(u))]
		var pair: Array = offers[u]
		t.eq(int(row["rarity"]), 1, "%d 号是绿件" % int(u))
		for id in pair:
			var d := M.items().get_def(StringName(String(id)))
			t.eq([R.class_of(d), d.rarity], [String(row["cls"]), 0], "%s 同类白件" % String(id))
		t.check(sell(pair[0]) + sell(pair[1]) <= sell(row["id"]), "卖价 %d + %d ≤ %d" % [sell(pair[0]), sell(pair[1]), sell(row["id"])])
		t.check(pair[0] != pair[1] or (pool[row["cls"]][0] as Array).size() < 2, "先给两件不同的")
	var whites: Array = (p.batch(0)["uids"] as Array).filter(func(x: int) -> bool: return int(p.record["trace"][str(x)]["rarity"]) == 0)
	if not whites.is_empty():
		t.eq(String(p.split_item(int(whites[0]))["why"]), P.X_NO_SPLIT, "白件不能拆")
	var g := int(offers.keys()[0])
	var before := (p.batch(0)["uids"] as Array).size()
	var r := p.split_item(g)
	t.eq([String(r["why"]), int(r["landed"]), (p.batch(0)["uids"] as Array).size()], ["", before + 1, before + 1], "拆完整批落地，多一件")
	t.eq(String(p.record["trace"][str(g)]["where"]), "gone:split", "绿件拆掉了")
	for u in r["uids"]:
		var row: Dictionary = p.record["trace"][str(int(u))]
		t.eq([String(row["how"]), int(row["from"]), String(row["where"])], ["split", g, "ground:%d" % AT], "%d 号拆来，落在地上" % int(u))
	t.eq(String(p.split_item(int(r["uids"][0]))["why"]), P.X_NO_PENDING, "拆来的不再拆")
	keep.keep_batch()
	t.eq(p.clock(), keep.clock(), "拆与不拆花的时间一样")
	var lone := R.empty_pool()
	lone[R.C_FOOD] = [[pool[R.C_FOOD][0][0]], []]
	t.eq(R.split_for(R.C_FOOD, 0, lone, M.items(), M.econ(), RandomNumberGenerator.new()), [], "卖价放不下：没有可拆")


static func run_light(t: TestCase) -> void:
	t.begin("07P3 拆零：自己捡来仍带着的普通物，原重高者先减，每件减 1，最低 0，最多四件；放下就不算，换来拆来的也算")
	var cut := R.light_cuts([{"uid": 1, "weight": 5}, {"uid": 2, "weight": 1}, {"uid": 3, "weight": 0}, {"uid": 4, "weight": 3},
		{"uid": 5, "weight": 3}, {"uid": 6, "weight": 2}])
	t.eq(cut, {1: 1, 4: 1, 5: 1, 6: 1}, "六件里减最重的四件")
	t.eq(R.light_cuts([{"uid": 9, "weight": 0}, {"uid": 8, "weight": 0}]), {8: 0, 9: 0}, "原重 0 的不会变负")
	var s := hit_seed(func(b: Array) -> bool: return b.size() >= 2)
	var p := P.open(M.LOOP, [K.P3], {"seed": s})
	var plain := P.open(M.LOOP, [], {"seed": s})
	back(p)
	back(plain)
	for q in [p, plain]:
		for u in uids_on(q.ground_of(AT)):
			q.pick(u)
	var raw := 0
	for inst in p.bag.items():
		raw += ItemWeight.of(inst.def)
	var n_cut := 0
	for u in p.cuts():
		n_cut += int(p.cuts()[u])
	t.eq([plain.move_weight(), p.move_weight()], [raw, raw - n_cut], "带着：拆零减 %d，没拿牌不减" % n_cut)
	t.check(p.cuts().size() <= 4 and p.cuts().size() == p.bag.item_count() or p.cuts().size() == 4, "至多四件")
	var u0 := int(p.bag.items()[0].uid)
	t.eq(p.put(u0), "", "放回地上")
	t.check(not p.cuts().has(u0), "放下的不再减")
	t.eq(p.pick(u0), "", "再捡起")
	t.check(p.cuts().has(u0) or p.cuts().size() == 4, "重新带上又算")
	var sw := hit_seed(func(b: Array) -> bool: return b.size() >= 1)
	var q := P.open(M.LOOP, [K.P3, K.S1], {"seed": sw})
	back(q)
	var nu := int(q.swap_batch()["uid"])
	q.pick(nu)
	t.check(q.cuts().has(nu) or ItemWeight.of(q.things[nu].def) == 0, "换来的也算自己捡的")


static func run_land(t: TestCase) -> void:
	t.begin("落地：落在触发点地上不进包；中间高度，第一件近中间，之后左右交替约一格，间隔 0.12 秒；减少动态只放不掉")
	var c := 0.0375
	var plan := R.land_plan(5, c, false)
	t.eq(plan.map(func(x: Dictionary) -> float: return snappedf((x["spot"] as Vector2).x, 0.0001)),
		[0.5, snappedf(0.5 - c, 0.0001), snappedf(0.5 + c, 0.0001), snappedf(0.5 - 2 * c, 0.0001), snappedf(0.5 + 2 * c, 0.0001)], "中、左、右、左、右")
	t.eq(plan.map(func(x: Dictionary) -> float: return (x["spot"] as Vector2).y), [0.5, 0.5, 0.5, 0.5, 0.5], "都在中间高度")
	t.eq(plan.map(func(x: Dictionary) -> float: return snappedf(float(x["delay"]), 0.01)), [0.0, 0.12, 0.24, 0.36, 0.48], "间隔 0.12 秒")
	var calm := R.land_plan(3, c, true)
	t.eq([calm.map(func(x: Dictionary) -> float: return float(x["delay"])), calm.map(func(x: Dictionary) -> bool: return bool(x["fall"]))],
		[[0.0, 0.0, 0.0], [false, false, false]], "减少动态：同时放下，不掉落")
	var s := hit_seed(func(x: Array) -> bool: return x.size() >= 2)
	var p := P.open(M.LOOP, [], {"seed": s})
	back(p)
	var b := p.batch(0)
	t.eq([p.bag.item_count(), p.ground_of(AT).item_count(), p.ground_of(0).item_count()], [0, (b["uids"] as Array).size(), 0], "落在 4 号地上，不进包，也不在别处")
	var landed: Array = b["landed"]
	t.eq(landed.map(func(x: Dictionary) -> bool: return bool(x["fall"])), landed.map(func(_x: Dictionary) -> bool: return true), "平常掉落")
	t.eq(p.record["marks"], [AT], "记一个地点标记")
	var q := P.open(M.LOOP, [], {"seed": s, "reduced": true})
	back(q)
	t.eq((q.batch(0)["landed"] as Array).map(func(x: Dictionary) -> bool: return bool(x["fall"])), landed.map(func(_x: Dictionary) -> bool: return false), "减少动态：只放下")
	t.eq(uids_on(q.ground_of(AT)), uids_on(p.ground_of(AT)), "同一批同样几件")
	p.step_to(0)
	t.eq(p.pick(int(b["uids"][0])), P.X_NOT_HERE, "离开后不能隔空捡")


static func run_crowded(t: TestCase) -> void:
	t.begin("挤满：地上只剩两格时第三件等位置（同一件），捡走一件就落下；存退后仍是同一件")
	var s := hit_seed(func(b: Array) -> bool: return b.size() == 3, "", M.CROWDED)
	t.check(s > 0, "找到三件一批的种子 %d" % s)
	var p := P.open(M.CROWDED, [], {"seed": s})
	back(p)
	var uids: Array = p.batch(0)["uids"]
	var u3 := int(uids[2])
	t.eq([p.ground_of(AT).item_count(), String(p.record["trace"][str(u3)]["where"])], [2, "waiting:%d" % AT], "两件落地，第三件等位置")
	var q := P.restore(JSON.parse_string(JSON.stringify(p.to_dict())))
	t.eq([q.ground_of(AT).item_count(), String(q.record["trace"][str(u3)]["where"])], [2, "waiting:%d" % AT], "存退：仍在等")
	t.eq(p.pick(int(uids[0])), "", "捡走一件")
	t.eq([p.ground_of(AT).has_item(u3), String(p.record["trace"][str(u3)]["where"])], [true, "ground:%d" % AT], "等着的那件落下")
	t.eq(p.put(int(uids[0])), P.X_NO_ROOM, "地上又满：放不下")
	q.pick(int(uids[0]))
	t.eq(JSON.stringify(q.to_dict()), JSON.stringify(p.to_dict()), "读档后同样操作，结果一样")
	t.eq(p.record["batches"].size(), 1, "等位置不会多生一批")


static func run_trace(t: TestCase) -> void:
	t.begin("逐件去向：两章多趟里每件只有一个身份，路径从发现地开始，现在在哪与地上、包里一致；成功次数就是批数，不变成额外搜索")
	var s := 0
	for x in range(1, 30000):
		if first(x, 4) < R.CHANCE and first(x, 1) < R.CHANCE and first(x, 5) < R.CHANCE:
			s = x
			break
	var p := P.open(M.LOOP, [{"card": K.P1, "prefer": R.C_ORE}, K.P2, K.P3, K.S1, K.S3], {"seed": s})
	var uid0 := ItemInstance._next_uid
	var route := [1, 4, 0, 4, 5, 2, 1, 4, 8, 9, 5, 4]
	var turn := 0
	for id in route:
		p.step_to(int(id))
		if String(p.pending().get("kind", "")) == "batch":
			var n := int(p.pending()["batch"])
			var offers := p.split_offers(n)
			if turn % 3 == 1 and p.swap_offer(n) != "":
				p.swap_batch()
			elif turn % 3 == 2 and not offers.is_empty():
				p.split_item(int(offers.keys()[0]))
			else:
				p.keep_batch()
			turn += 1
		for u in uids_on(p.ground_of(p.here())):
			if p.bag.item_count() < 3:
				p.pick(u)
	t.check(p.hits() >= 2, "第 1 章成功 %d 次" % p.hits())
	p.next_chapter()
	for id in [1, 4, 0, 4, 0, 1]:
		p.step_to(int(id))
		if not p.pending().is_empty():
			p.keep_batch()
	var trace: Dictionary = p.record["trace"]
	var seen := {}
	var bad := 0
	for k in trace:
		var row: Dictionary = trace[k]
		var u := int(row["uid"])
		bad += int(seen.has(u) or u < P.UID_BASE or str(u) != String(k))
		seen[u] = true
		bad += int(String(row["path"][0]) != "found:%d" % int(row["node"]))
		bad += int(String(row["path"].back()) != String(row["where"]))
		var at := String(row["where"])
		if at == "bag":
			bad += int(not p.bag.has_item(u))
		elif at.begins_with("ground:"):
			bad += int(not p.ground_of(int(at.get_slice(":", 1))).has_item(u))
		elif at.begins_with("gone:") or at.begins_with("left:"):
			bad += int(p.things.has(u))
		elif not at.begins_with("waiting:"):
			bad += 1
	t.eq(bad, 0, "%d 件逐件去向一致，没有重复身份" % trace.size())
	var all_on := 0
	for node in p.grounds:
		all_on += (p.grounds[node] as ItemStash).item_count()
	t.eq(all_on + p.bag.item_count(), p.things.size(), "还在的每件都有记录")
	var batches := 0
	var hits := 0
	var bad_node := 0
	for b in p.record["batches"]:
		batches += 1
		var k := "%d:%d" % [int(b["chapter"]), int(b["node"])]
		bad_node += int(String(p.record["judged"].get(k, {}).get("result", "")) != "hit")
	for c in p.record["hits"]:
		hits += int(p.record["hits"][c])
		t.check(int(p.record["hits"][c]) <= R.MAX_HITS, "第 %s 章成功 %d 次，不过三次" % [c, int(p.record["hits"][c])])
	t.eq([batches, bad_node], [hits, 0], "一次成功一批，批都在判过成功的点上")
	var plain := MapTravel.new(M.graph_of(1), ActionClock.new())
	plain.start_at(0)
	for id in route:
		plain.step_to(int(id))
	var ch1 := 0
	for line in p.record["log"]:
		if int(line["chapter"]) == 1 and String(line["act"]) == "step":
			ch1 += int(line["time"])
	t.eq(ch1, plain.clock.total, "第 1 章走路时间与原样走法一样：捡东西不花时间")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器没动")


static func run_save(t: TestCase) -> void:
	t.begin("存退：等换一包 / 拆件选择时存退一字不差；读回后选同样的结果一样；减少动态设置跟着存；强制遭遇时换不换、再找一遍都等遭遇结束")
	var s := hit_seed(func(b: Array) -> bool: return b.any(func(x: Dictionary) -> bool: return int(x["rarity"]) == 1))
	var p := P.open(M.LOOP, [K.S1, K.S3], {"seed": s, "reduced": true})
	back(p)
	t.eq(String(p.pending().get("kind", "")), "batch", "等选择")
	var q := P.restore(JSON.parse_string(JSON.stringify(p.to_dict())))
	t.eq([JSON.stringify(q.to_dict()) == JSON.stringify(p.to_dict()), q.reduced, q.swap_offer(0) == p.swap_offer(0)], [true, true, true], "读回一字不差，可换的那件也一样")
	p.swap_batch()
	q.swap_batch()
	t.eq(JSON.stringify(q.to_dict()), JSON.stringify(p.to_dict()), "读回后换：结果一样")
	var held := P.open(M.LOOP, [K.S1], {"seed": s})
	held.step_to(AT)
	held.step_to(0)
	held.set_encounter(AT)
	held.step_to(AT)
	t.eq([held.pending(), String(held.batch(0)["state"]), held.ground_of(AT).item_count()], [{}, "held", 0], "遭遇中不先选：这一批记下，等遭遇结束")
	var h2 := P.restore(JSON.parse_string(JSON.stringify(held.to_dict())))
	held.end_encounter()
	h2.end_encounter()
	t.eq([String(held.pending().get("kind", "")), String(held.batch(0)["state"]), held.ground_of(AT).item_count()], ["batch", "choose", 0], "遭遇结束才选换不换")
	held.keep_batch()
	h2.keep_batch()
	t.eq([JSON.stringify(h2.to_dict()) == JSON.stringify(held.to_dict()), held.ground_of(AT).item_count() > 0], [true, true], "选完落地，存退的一样")
	var s2 := 0
	for x in range(1, 30000):
		if first(x, AT) >= R.CHANCE:
			s2 = x
			break
	var again := P.open(M.LOOP, [K.S2], {"seed": s2})
	again.step_to(AT)
	again.step_to(0)
	again.set_encounter(AT)
	again.step_to(AT)
	t.eq([again.pending(), String(again.record["after"].get("kind", ""))], [{}, "again"], "遭遇中没找到：再找一遍也等遭遇结束")
	var a2 := P.restore(JSON.parse_string(JSON.stringify(again.to_dict())))
	again.end_encounter()
	a2.end_encounter()
	t.eq([String(again.pending().get("kind", "")), String(a2.pending().get("kind", ""))], ["again", "again"], "遭遇结束后才问再找一遍，存退的一样")


## One card: what a trip with no card, the card held but not used, and the card used come to
static func _three(card: String, t: TestCase) -> bool:
	var f0 := t.failures.size()
	match card:
		K.P1:
			var s := -1
			for x in range(1, 30000):
				if first(x, AT) < R.CHANCE and JSON.stringify(drawn(x, AT)) != JSON.stringify(drawn(x, AT, R.C_FOOD)):
					s = x
					break
			var m := miss_seed()
			var none := P.open(M.LOOP, [], {"seed": m})
			var idle := P.open(M.LOOP, [{"card": K.P1, "prefer": R.C_FOOD}], {"seed": m})
			back(none)
			back(idle)
			t.eq(view(idle), view(none), "07P1 持牌未用（没成功）：与无牌一样")
			var a := P.open(M.LOOP, [], {"seed": s})
			var b := P.open(M.LOOP, [{"card": K.P1, "prefer": R.C_FOOD}], {"seed": s})
			back(a)
			back(b)
			t.eq(ids_on(b.ground_of(AT)), drawn(s, AT, R.C_FOOD).map(func(x: Dictionary) -> String: return x["id"]), "07P1 用上：按偏食材的权重抽")
			t.check(ids_on(a.ground_of(AT)) != ids_on(b.ground_of(AT)), "07P1 用上：与无牌这一批不同")
		K.P2:
			var s := 0
			for x in range(1, 30000):
				if first(x, 1) >= R.CHANCE and first(x, 4) >= R.CHANCE and first(x, 5) < R.CHANCE:
					s = x
					break
			var a := P.open(M.LOOP, [], {"seed": s})
			var idle := P.open(M.LOOP, [K.P2], {"seed": s})
			var b := P.open(M.LOOP, [K.P2], {"seed": s})
			for q in [a, idle, b]:
				walk_ids(q, [1, 4, 0, 4])
			t.eq(view(idle), view(a), "07P2 持牌未用（只落空一次）：与无牌一样")
			walk_ids(b, [0, 1, 4, 5, 4, 5])
			walk_ids(a, [0, 1, 4, 5, 4, 5])
			t.eq(ids_on(b.ground_of(5)).size(), ids_on(a.ground_of(5)).size() + 1, "07P2 用上：两处落空后下一次多一件白色工料")
		K.P3:
			var s := hit_seed()
			var a := P.open(M.LOOP, [], {"seed": s})
			var idle := P.open(M.LOOP, [K.P3], {"seed": s})
			back(a)
			back(idle)
			t.eq(view(idle), view(a), "07P3 持牌未用（什么都没带）：与无牌一样")
			for q in [a, idle]:
				for u in uids_on(q.ground_of(AT)):
					q.pick(u)
			var w0 := 0
			for inst in idle.bag.items():
				w0 += mini(1, ItemWeight.of(inst.def))
			t.eq(idle.move_weight(), a.move_weight() - w0, "07P3 用上：带着的减重")
		K.P4:
			var a := P.open(M.LOOP, [], {"seed": 1})
			var idle := P.open(M.LOOP, [K.P4], {"seed": 1})
			var b := P.open(M.LOOP, [K.P4], {"seed": 1})
			walk_ids(a, [1, 2, 3])
			walk_ids(idle, [1, 2, 3])
			t.eq(view(idle), view(a), "07P4 持牌未用（没有回访）：与无牌一样")
			walk_ids(b, [1, 4, 1, 2])
			t.eq([b.shield_now(), int(b.record["battles"].back()["shield"])], [2, 2], "07P4 用上：回访一次，之后的战斗开场盾 +2")
		K.S1, K.S3:
			var s := hit_seed(func(x: Array) -> bool: return x.any(func(y: Dictionary) -> bool: return int(y["rarity"]) == 1) and x.size() >= 2)
			if card == K.S3:
				var pool := M.pool_of(M.LOOP)
				for x in range(1, 30000):
					if first(x, AT) < R.CHANCE and drawn(x, AT).any(func(y: Dictionary) -> bool: return int(y["rarity"]) == 1 and not R.split_for(y["cls"], sell(y["id"]), pool, M.items(), M.econ(), RandomNumberGenerator.new()).is_empty()):
						s = x
						break
			var a := P.open(M.LOOP, [], {"seed": s})
			var idle := P.open(M.LOOP, [card], {"seed": s})
			var b := P.open(M.LOOP, [card], {"seed": s})
			for q in [a, idle, b]:
				back(q)
			idle.keep_batch()
			t.eq(view(idle), view(a), "%s 持牌未用（选保留）：与无牌一样" % card)
			if card == K.S1:
				b.swap_batch()
			else:
				b.split_item(int(b.split_offers(0).keys()[0]))
			t.check(view(b)["grounds"] != view(a)["grounds"], "%s 用上：地上的不一样" % card)
		K.S2:
			var s := 0
			for x in range(1, 30000):
				if first(x, AT) >= R.CHANCE and R.stream(x, 1, AT, "again").randf() < R.AGAIN_CHANCE:
					s = x
					break
			var a := P.open(M.LOOP, [], {"seed": s})
			var idle := P.open(M.LOOP, [K.S2], {"seed": s})
			var b := P.open(M.LOOP, [K.S2], {"seed": s})
			for q in [a, idle, b]:
				back(q)
			idle.pass_again()
			t.eq(view(idle), view(a), "07S2 持牌未用（不再找）：与无牌一样")
			b.again()
			t.eq([b.clock() - a.clock(), b.hits(), a.hits()], [1, 1, 0], "07S2 用上：多花 1 时间，成功一次")
		K.S4:
			var s := 0
			for x in range(1, 30000):
				if first(x, AT) >= R.CHANCE and first(x, AT) < R.POCKET_CHANCE:
					s = x
					break
			var a := P.open(M.LOOP, [], {"seed": s})
			var idle := P.open(M.LOOP, [K.S4], {"seed": s})
			var b := P.open(M.LOOP, [K.S4], {"seed": s})
			for q in [a, idle, b]:
				walk_ids(q, [AT, 0])
			idle.step_to(AT)
			a.step_to(AT)
			t.eq(view(idle), view(a), "07S4 持牌未用（不翻）：与无牌一样")
			b.step_to(AT, {"pocket": true})
			t.eq([b.clock() - a.clock(), b.hits(), a.hits()], [1, 1, 0], "07S4 用上：先付 1 时间，50% 判中")
	return t.failures.size() == f0


static func walk_ids(p: P, ids: Array) -> void:
	for id in ids:
		p.step_to(int(id))


static func run_three(t: TestCase) -> void:
	t.begin("八张牌逐张对照：无牌、持牌未用、使用；应测与实测差集为空")
	var tested: Array = []
	for card in K.ALL:
		if _three(card, t):
			tested.append(card)
	var missing: Array = K.ALL.filter(func(c: String) -> bool: return not tested.has(c))
	t.eq(missing, [], "应测八张，实测 %d 张，差集为空" % tested.size())
