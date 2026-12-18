## MOD-303 战利品装袋需求与实际抽包（[Mod303Config] [Mod303Bags] [Mod303Run]）：真实道具库、真实标准包池与 standard_ruins 敌人池 + 临时小包池，
## 原 DropResolver.bags_for / roll_bags、BagPool.candidates / pick；空掉落、只有包、恰好够装、差一格、无池、bagless、普通与首领上限、同包重复、max_bags 截断、
## 自带包加权；实池与固定清单逐抽、下一随机值对账，预览不改原掉落与调用方随机数。
extends RefCounted


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", [])


static func _rng(s: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = s
	return g


## 非包、格数为 [param cells] 的一件（按 id 排序）
static func _item(items: ItemDatabase, cells: int) -> StringName:
	var ids: Array = items.ids()
	ids.sort_custom(func(a, b): return String(a) < String(b))
	for id in ids:
		var d := items.get_def(id)
		if not d.is_bag and d.cell_count() == cells and DropResolver.is_droppable(d):
			return id
	return &""


## 真实标准池里的包（按格数从小到大）
static func _bags(items: ItemDatabase) -> Array:
	var out: Array = []
	for e in BagPool.standard().entries:
		if items.get_def(e.bag) != null:
			out.append(e.bag)
	out.sort_custom(func(a, b): return items.get_def(a).cell_count() < items.get_def(b).cell_count())
	return out


## standard_ruins 里一个不是 bagless 的、一个 bagless 的敌人
static func _enemies(c: TestSupport.Content) -> Dictionary:
	var pool := c.enemies.pool(&"standard_ruins")
	var out := {"pool": pool, "plain": &"", "bagless": &""}
	for e in pool.entries:
		var d := c.enemies.enemy(e.enemy)
		if d == null:
			continue
		if d.bagless and out["bagless"] == &"":
			out["bagless"] = e.enemy
		elif not d.bagless and out["plain"] == &"":
			out["plain"] = e.enemy
	return out


static func _tmp_pool(bags: Array, max_bags: int = 3, chance: float = 0.5, fill: float = 0.8) -> BagPool:
	var p := BagPool.new()
	p.id = &"t303"
	p.max_bags = max_bags
	p.extra_bag_chance = chance
	p.fill_target = fill
	for b in bags:
		var e := BagPoolEntry.new()
		e.bag = StringName(String(b[0]))
		e.weight = float(b[1])
		p.entries.append(e)
	return p


static func _ex(c: TestSupport.Content, rolled: Dictionary, content: Dictionary, pool: BagPool, seed_: int = 7, boss: bool = false) -> Dictionary:
	return Mod303Bags.explain(rolled, content, c.enemies, c.enemies.pool(&"standard_ruins"), pool, c.items, _rng(seed_), boss)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-303 · 开关：缺省开，关 / 非布尔只停明细（给原 bags_for），存读；没随机数")
	t.eq(Mod303Config.from({}).why(), "", "缺省开")
	t.eq(Mod303Config.from({"loot.bag_detail": false}).why(), "off", "关")
	t.eq(Mod303Config.from({"loot.bag_detail": 1}).why(), "invalid", "非布尔")
	t.eq(Mod303Run.restore(Mod303Run.save(Mod303Config.from({"loot.bag_detail": false}))).why(), "off", "存读")
	var c := _content()
	var en := _enemies(c)
	var big := _item(c.items, 6)
	var content := {"enemy": String(en["plain"]), "strength": 1, "items": []}
	var rolled := {"dropped": [String(big), String(big)], "treasure": []}
	var off := Mod303Bags.explain(rolled, content, c.enemies, en["pool"], BagPool.standard(), c.items, _rng(3), false, Mod303Config.from({"loot.bag_detail": false}))
	var orig := DropResolver.bags_for(rolled, content, c.enemies, en["pool"], BagPool.standard(), c.items, _rng(3))
	t.eq([String(off["why"]), off["bags"]], ["plain:off", orig.map(func(x): return String(x))], "关：原 bags_for")
	t.eq(Mod303Bags.explain(rolled, content, c.enemies, en["pool"], BagPool.standard(), c.items, null)["why"], "no_rng", "没随机数")


static func run_gaps(t: TestCase) -> void:
	t.begin("MOD-303 · 缺口：空掉落 / 只有包 → nothing；第一段已掉的包恰好够装 → enough、不抽；差一格 → 抽包；无池 → no_pool；bagless → bagless；都与原一致、不动随机数")
	var c := _content()
	var en := _enemies(c)
	t.check(en["plain"] != &"" and en["bagless"] != &"", "有普通与 bagless 敌人（%s / %s）" % [en["plain"], en["bagless"]])
	var content := {"enemy": String(en["plain"]), "strength": 1, "items": []}
	var bags := _bags(c.items)
	var bag: StringName = bags[0]
	var bag_cells := c.items.get_def(bag).cell_count()
	var std := BagPool.standard()
	# 恰好够装：要的格数 = ceil(物品格 / 0.8) = 包格数
	var exact_cells := int(floor(bag_cells * std.fill_target))
	var it := _item(c.items, exact_cells)
	t.check(it != &"", "有 %d 格的物品" % exact_cells)
	var e0 := _ex(c, {"dropped": [], "treasure": []}, content, std)
	var e1 := _ex(c, {"dropped": [String(bag)], "treasure": []}, content, std)
	var e2 := _ex(c, {"dropped": [String(bag), String(it)], "treasure": []}, content, std)
	t.eq([String(e0["why"]), String(e1["why"]), String(e2["why"]), e2["bags"]], ["nothing", "nothing", "enough", []], "空 / 只有包 / 恰好够")
	t.eq([int(e2["need"]["item_cells"]), int(e2["need"]["need"]), int(e2["need"]["room"]), int(e2["need"]["gap"])], [exact_cells, bag_cells, bag_cells, 0], "格数 %d ÷ %.1f → %d，包 %d" % [exact_cells, std.fill_target, bag_cells, bag_cells])
	var one := _item(c.items, 1)
	var e3 := _ex(c, {"dropped": [String(bag), String(it)], "treasure": [String(one)]}, content, std)
	t.check(int(e3["need"]["gap"]) >= 1 and (e3["bags"] as Array).size() >= 1, "多一格珍宝 → 差 %d 格、抽了 %d 个" % [int(e3["need"]["gap"]), (e3["bags"] as Array).size()])
	for e in [e0, e1, e2, e3]:
		t.check(bool(e["ok"]), "%s：同原、下一随机值同：%s" % [e["why"], str(e["diff"])])
	var e4 := _ex(c, {"dropped": [String(it)], "treasure": [String(one)]}, content, null)
	var e5 := _ex(c, {"dropped": [String(it), String(it)], "treasure": []}, {"enemy": String(en["bagless"]), "strength": 1, "items": []}, std)
	t.eq([String(e4["why"]), bool(e4["ok"]), String(e5["why"]), bool(e5["ok"]), e5["bags"]], ["no_pool", true, "bagless", true, []], "无池 / bagless")


static func run_caps(t: TestCase) -> void:
	t.begin("MOD-303 · 普通与首领上限：普通按敌人档位的稀有度上限筛候选，首领不限；候选概率含自带包 × own_bag_weight_mult；都与原一致")
	var c := _content()
	var en := _enemies(c)
	var std := BagPool.standard()
	var big := _item(c.items, 6)
	var rolled := {"dropped": [String(big), String(big), String(big)], "treasure": []}
	var pool: EnemyPool = en["pool"]
	var lo_s: int = pool.strengths()[0]
	var tier := pool.tier_of(lo_s)
	var content := {"enemy": String(en["plain"]), "strength": lo_s, "items": []}
	var n := _ex(c, rolled, content, std, 11, false)
	var b := _ex(c, rolled, content, std, 11, true)
	t.eq([int(n["cap"]), int(b["cap"]), bool(n["ok"]), bool(b["ok"])], [tier.rarity_cap, -1, true, true], "普通上限 %d、首领不限" % tier.rarity_cap)
	t.check((b["candidates"] as Array).size() >= (n["candidates"] as Array).size(), "首领候选 %d ≥ 普通 %d" % [(b["candidates"] as Array).size(), (n["candidates"] as Array).size()])
	var own_bag := String((n["candidates"] as Array)[0]["bag"])
	var carried := {"enemy": String(en["plain"]), "strength": lo_s, "items": [{"id": own_bag, "at": [0, 0], "rot": 0}]}
	var o := _ex(c, rolled, carried, std, 11, false)
	var row: Dictionary = o["candidates"][0]
	t.eq([bool(row["own"]), float(row["weight"]), bool(o["ok"])], [true, float(row["base"]) * std.own_bag_weight_mult, true], "自带的包权重 × %.1f" % std.own_bag_weight_mult)
	var sum := 0.0
	for r in o["candidates"]:
		sum += float(r["p"])
	t.check(is_equal_approx(sum, 1.0), "候选概率和为 1")


static func run_repeat_and_trunc(t: TestCase) -> void:
	t.begin("MOD-303 · 同包重复与 max_bags 截断：临时池只有一个小包、补抽必中、max 3 —— 抽 3 个同一个包，第 3 个按 max_bags 停、还差几格；补抽 0 → 只抽 1 个（chance 停）；无候选 → no_cands")
	var c := _content()
	var en := _enemies(c)
	var bag: StringName = _bags(c.items)[0]
	var big := _item(c.items, 6)
	var content := {"enemy": String(en["plain"]), "strength": 1, "items": []}
	var rolled := {"dropped": [String(big), String(big), String(big), String(big)], "treasure": []}
	var p := _tmp_pool([[bag, 1.0]], 3, 1.0)
	var e := _ex(c, rolled, content, p, 5, true)
	t.eq([e["bags"], String(e["draws"][-1]["stop"]), bool(e["ok"])], [[String(bag), String(bag), String(bag)], "max_bags", true], "3 个同包，max_bags 停")
	t.check(int(e["short"]) > 0, "截断后还差 %d 格" % int(e["short"]))
	var p0 := _tmp_pool([[bag, 1.0]], 3, 0.0)
	var e0 := _ex(c, rolled, content, p0, 5, true)
	t.eq([(e0["bags"] as Array).size(), String(e0["draws"][0]["stop"]), bool(e0["ok"])], [1, "chance", true], "补抽 0：1 个")
	var none := _tmp_pool([["no_such_bag", 1.0]])
	var en2 := _ex(c, rolled, content, none, 5, true)
	t.eq([String(en2["why"]), en2["bags"], bool(en2["ok"])], ["no_cands", [], true], "无候选")
	var zero := _tmp_pool([[bag, 1.0]], 2, 1.0)
	zero.own_bag_weight_mult = 0.0
	var carried := {"enemy": String(en["plain"]), "strength": 1, "items": [{"id": String(bag), "at": [0, 0], "rot": 0}]}
	var ez := _ex(c, rolled, carried, zero, 5, true)
	t.eq([(ez["bags"] as Array).size(), bool(ez["ok"])], [2, true], "自带倍率 0 把权重乘没了：照原掷一次落第一个，随机流同")


static func run_real_cross(t: TestCase) -> void:
	t.begin("MOD-303 · 实池与固定清单交叉：标准包池 × 6 种掉落清单 × 首领 / 普通 × 20 个随机数，每次抽包与下一随机值同原，原掉落与调用方随机数不动")
	var c := _content()
	var en := _enemies(c)
	var std := BagPool.standard()
	var lists := []
	for cells in [[1], [2, 3], [6, 6], [4, 4, 4, 6], [6, 6, 6, 6, 6], [3]]:
		var ids: Array = []
		for k in cells:
			ids.append(String(_item(c.items, k)))
		lists.append(ids)
	var bad := 0
	var runs := 0
	var drew := 0
	for li in lists.size():
		for boss in [false, true]:
			for s in 20:
				runs += 1
				var rolled := {"dropped": lists[li], "treasure": []}
				var g := _rng(1000 + s * 7 + li)
				var st := g.state
				var e := Mod303Bags.explain(rolled, {"enemy": String(en["plain"]), "strength": 2, "items": []}, c.enemies, en["pool"], std, c.items, g, boss)
				if not bool(e["ok"]) or g.state != st:
					bad += 1
				drew += (e["bags"] as Array).size()
	t.eq(bad, 0, "%d 次全部同原" % runs)
	t.check(drew > 0, "抽了 %d 个包" % drew)
