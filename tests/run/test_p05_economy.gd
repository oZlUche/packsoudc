## P05-3b（Codex 修订方案，作者 2026-12-14 转）：同物同价 + 无风险闭环自动校验。
## 不写死物品数、配方数、价格：校验器在当前数据上跑出的闭环，挑最高的几条用真实服务在同一份局外档里重放两遍，核对算的和真发生的一样；
## 人为改坏参数（卖价、炼化折损、集市价、工钱）要能报出来；探索料才做得出的高价成品不误报
extends RefCounted

const Ledger := preload("res://tests/run/p05_ledger.gd")
const REPLAY := 6     # 重放最高的几条闭环
const BATCH := 12     # 测试里批量炼化按几件一批（仓库放得下）


static func _items() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["faiths"]).items


static func _recipe(id: String) -> SmithRecipeDef:
	for rec in SmithRecipeDef.load_all():
		if String(rec.id) == id:
			return rec
	return null


## 一切一次性的都已解锁：科技、铁匠铺、集市满级、炼化协会声望满，每张配方都真料打造过（尘补开了），钱和尘管够
static func _unlocked() -> MetaState:
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.facility_levels[Smithy.ID] = 9
	m.facility_levels[Market.ID] = Market.load_rules().slots_per_level.size()
	for rec in SmithRecipeDef.load_all():
		if rec.tech != &"":
			m.tech_levels[String(rec.tech)] = maxi(int(m.tech_levels.get(String(rec.tech), 0)), rec.tech_level)
		m.mark_forged(rec.id)
	var ar := Alchemy.load_rules()
	var top := 0
	for n in Commissions.nodes_of(Commissions.faction(ar.faction)):
		top = maxi(top, int(n.get("rep", 0)))
	m.commissions.rep[String(ar.faction)] = top     # 协会节点全到（炼化折损最低）
	m.funds = 1000000
	m.dust = 1000000
	return m


static func _inputs(items: ItemDatabase) -> EconomyCheck.Inputs:
	var inp := EconomyCheck.from_disk(items)
	inp.batch = BATCH
	return inp


static func run_target(t: TestCase) -> void:
	t.begin("P05-3b · 等级：≤ 目标满足，目标～100% 超标，= 100% 无损，> 100% 套利；目标读 craft_rules 的 economy.max_recovery")
	var rho := EconomyCheck.target_of(StandardCraft.rules())
	t.check(rho > 0.0 and rho < 1.0, "首测目标 %.2f 在 (0, 1) 里" % rho)
	t.eq(EconomyCheck.grade(rho, rho), EconomyCheck.OK, "刚好到目标 = 满足")
	t.eq(EconomyCheck.grade((rho + 1.0) / 2.0, rho), EconomyCheck.OVER, "目标和 100% 之间 = 超标")
	t.eq(EconomyCheck.grade(1.0, rho), EconomyCheck.EVEN, "100% = 无损")
	t.eq(EconomyCheck.grade(1.01, rho), EconomyCheck.GAIN, "超过 100% = 套利")
	t.eq(EconomyCheck.target_of({}), 0.9, "没写 = 0.9")


static func run_current(t: TestCase) -> void:
	t.begin("P05-3b · 当前数据：无限供给里没有无损 / 套利闭环；最高那条报出路径、两种资源净变化和建议参数")
	var got := EconomyCheck.run(_inputs(_items()))
	var fixed: Dictionary = got["fixed"]
	t.check(bool(got["ok"]), "无限供给最高 %.3f（%s）" % [float(fixed["max"]), fixed["grade"]])
	t.check(int(fixed["routes"]) > 0 and not (fixed["loops"] as Array).is_empty(), "算到了路线（%d 条）和闭环" % int(fixed["routes"]))
	var top: Dictionary = fixed["loop"]
	t.check(String(top.get("text", "")).contains("→") and String(top.get("hint", "")) != "", "最高那条报了完整路径和建议先调的参数")
	t.check(top.has("net_f") and top.has("net_d"), "报了两种资源各自的净变化")
	var loose: Dictionary = got["loose"]
	t.check(not loose.is_empty() and float(loose["max"]) >= float(fixed["max"]) - EconomyCheck.EPS, "散货摊（有限供给）单独一组算，不会比只算固定摊的低")


static func run_same_price(t: TestCase) -> void:
	t.begin("P05-3b · 同物同价：集市买来的和探索得来的同一件东西，卖价、炼化、存档字段完全一样；尘制成品和掉落的同一件卖价一样")
	var items := _items()
	var m := _unlocked()
	var rules := Market.load_rules()
	var bought: ItemInstance = null
	for st in Market.stalls():
		if bought == null and st.fixed:
			for id in Market.catalogue(rules, items, st, Market.level(m)):
				bought = Market.buy_listed(m, rules, items, st, id)
				break
	t.not_null(bought, "固定摊买到一件")
	if bought == null:
		return
	var found := ItemInstance.create(bought.def)
	found.uid = bought.uid
	t.eq(MetaState.sell_price_of(bought), MetaState.sell_price_of(found), "卖价一样")
	t.eq(Alchemy.dust_of_one(bought, 0.25, items), Alchemy.dust_of_one(found, 0.25, items), "单件炼化一样")
	t.eq(bought.state, found.state, "实例状态一模一样（没有来源价格记号）")
	var made := StandardCraft.craft(m, _recipe("smith_cleaver"), StandardCraft.MODE_DUST, items)
	t.not_null(made, "尘制一把切肉刀")
	if made != null:
		var plain := ItemInstance.create(made.def)
		t.eq(MetaState.sell_price_of(made), MetaState.sell_price_of(plain), "尘制成品和掉落的同一件卖价一样")
		t.eq(Alchemy.dust_of_one(made, 0.25, items), Alchemy.dust_of_one(plain, 0.25, items), "炼化也一样")
		for k in made.state:
			t.check(String(k) != "bought" and String(k) != "recover_cap", "成品状态里没有来源价格 / 回收额度（%s）" % k)


static func run_mixed_sources(t: TestCase) -> void:
	t.begin("P05-3b · 同物同价（#1320）：撤离真带回的料和集市买的料混在一份档里，存档读档后卖价、炼化、制作报价、成品卖价都和全买的那份一样")
	var items := _items()
	var rules := Market.load_rules()
	var rec := _recipe("forge_flame_composite_bow")
	var metas := {}
	for k in ["mixed", "bought"]:
		var m := _unlocked()
		m.dust = 1000
		m.funds = 10000
		var buy_ids: Array[StringName] = [&"fire_gland", &"fire_gland", &"blood_tusk", &"blood_tusk"]
		if k == "mixed":     # 一半真撤离带回：走 absorb（结算）→ store_all（收进仓库）
			var res := RunResult.new()
			res.outcome = &"extracted"
			res.run_id = "p05_mixed"
			for id in [&"fire_gland", &"blood_tusk"]:
				res.carried.append(ItemInstance.create(items.get_def(id)))
			m.absorb(res)
			m.store_all()
			buy_ids = [&"fire_gland", &"blood_tusk"]
		for id in buy_ids:
			for st in Market.stalls():
				if st.fixed and Market.catalogue(rules, items, st, Market.level(m)).has(id):
					Market.buy_listed(m, rules, items, st, id)
					break
		var back := MetaSave.from_text(MetaSave.to_text(m), items, GameFlow.load_meta_rules(), [])
		t.not_null(back, "%s：存档读档" % k)
		if back == null:
			return
		back.facility_levels = m.facility_levels.duplicate()     # 设施等级不进存档（由科技推出），测试档直接给满
		metas[k] = back
	var a: MetaState = metas["mixed"]
	var b: MetaState = metas["bought"]
	for id in [&"fire_gland", &"blood_tusk"]:
		var la := a.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id)
		var lb := b.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id)
		t.eq([la.size(), lb.size()], [2, 2], "%s：两份档里各 2 件" % id)
		if la.size() < 2 or lb.size() < 2:
			return
		for x in la + lb:
			t.eq(MetaState.sell_price_of(x), MetaState.sell_price_of(lb[0]), "%s uid %d：卖价一样" % [id, (x as ItemInstance).uid])
			t.eq(Alchemy.dust_of_one(x, Alchemy.loss(a), items), Alchemy.dust_of_one(lb[0], Alchemy.loss(b), items), "%s uid %d：炼化一样" % [id, (x as ItemInstance).uid])
			t.eq(_bare_state(x), _bare_state(lb[0]), "%s uid %d：读档后实例状态一样（没有来源记号）" % [id, (x as ItemInstance).uid])
	var dust := {"slot:0": 1}     # 宝石格尘补（焰纹复合弓不在标准制作清单，走铁匠铺原路）
	t.eq([Smithy.can_forge(a, rec, items, dust), Smithy.can_forge(b, rec, items, dust)], ["", ""], "两份档都能造（宝石格尘补，其余用仓库里的料）")
	var fa := a.funds
	var fb := b.funds
	var da := a.dust
	var db := b.dust
	var ia := Smithy.forge(a, rec, items, dust)
	var ib := Smithy.forge(b, rec, items, dust)
	t.check(ia != null and ib != null, "两份档都造出焰纹复合弓")
	if ia == null or ib == null:
		return
	t.eq(da - a.dust, db - b.dust, "扣的尘一样（%d）" % (db - b.dust))
	for id in [&"fire_gland", &"blood_tusk"]:
		t.eq([a.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size(), b.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()], [0, 0], "%s：两份档的真料都用掉了（带回的和买的不分）" % id)
	t.eq(fa - a.funds, fb - b.funds, "扣的钱一样")
	t.eq(MetaState.sell_price_of(ia), MetaState.sell_price_of(ib), "成品卖价一样（%d）" % MetaState.sell_price_of(ib))
	t.eq(Alchemy.dust_of_one(ia, Alchemy.loss(a), items), Alchemy.dust_of_one(ib, Alchemy.loss(b), items), "成品炼化一样")


## 比较实例状态时去掉词条随机结果（同一配方两次掷骰本来就不同），只看有没有多出来源 / 价格类字段
static func _bare_state(inst: ItemInstance) -> Array:
	var keys: Array = inst.state.keys().filter(func(k: Variant) -> bool: return String(k) != "affix")
	keys.sort()
	return keys


static func run_replay(t: TestCase) -> void:
	t.begin("P05-3b · 重放：最高的几条无限供给闭环，每条路线用真实的集市、铁匠铺、炼化、出售在同一份档里连走两遍，资金和尘的变化与校验器算的一致，库存回到起点")
	var items := _items()
	var fixed: Dictionary = EconomyCheck.run(_inputs(items))["fixed"]
	var loops: Array = (fixed["loops"] as Array).duplicate()
	loops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ratio"]) > float(b["ratio"]))
	var done := {}
	var replayed := 0
	for lp in loops:
		if replayed >= REPLAY:
			break
		for r in lp["routes"]:
			var key := " → ".join(r["steps"])
			if done.has(key):
				continue
			done[key] = true
			var m := _unlocked()
			var start := Ledger.snapshot(m)
			for round_i in 2:
				var before := Ledger.snapshot(m)
				var why := _play(m, items, r)
				if why != "":
					t.check(false, "%s：第 %d 遍走不通（%s）" % [key, round_i + 1, why])
					break
				var d := Ledger.diff(before, Ledger.snapshot(m))
				var n := _times(r)
				var want_f := roundi((float(r["out_f"]) - float(r["in_f"])) * n)
				var want_d := roundi((float(r["out_d"]) - float(r["in_d"])) * n)
				t.eq([int(d["funds"]), int(d["dust"])], [want_f, want_d], "第 %d 遍 ×%d：资金 %+d、尘 %+d（%s）" % [round_i + 1, n, want_f, want_d, key])
			t.eq(Ledger.diff(start, Ledger.snapshot(m))["items"], {}, "两遍之后库存回到起点（%s）" % key)
		replayed += 1
	t.check(replayed > 0, "重放了 %d 条闭环" % replayed)


## 批量炼化的路线要走 batch 遍再一起炼
static func _times(r: Dictionary) -> int:
	return int((r["exit"] as Dictionary).get("batch", 1))


## 照路线的 ops 用真实服务走一遍：空串 = 走通
static func _play(m: MetaState, items: ItemDatabase, r: Dictionary) -> String:
	var rules := Market.load_rules()
	var made: Array[int] = []
	for i in _times(r):
		var pending := {}     # 配方 id → {行: 尘补件数}
		var last: ItemInstance = null
		for op in r["ops"]:
			match String(op["op"]):
				"buy":
					last = Market.buy_listed(m, rules, items, Market.stall(StringName(op["stall"])), StringName(op["id"]))
					if last == null:
						return "买不到 %s" % op["id"]
				"dust":
					var row: Dictionary = pending.get(op["recipe"], {})
					row[op["key"]] = int(row.get(op["key"], 0)) + int(op["n"])
					pending[op["recipe"]] = row
				"craft":
					var rec := _recipe(String(op["recipe"]))
					var dust: Dictionary = pending.get(op["recipe"], {})
					pending.erase(op["recipe"])
					var why := Smithy.can_forge(m, rec, items, dust)
					if why != "":
						return "造不了 %s：%s" % [op["recipe"], why]
					last = Smithy.forge(m, rec, items, dust)
					if last == null:
						return "造 %s 失败" % op["recipe"]
				_:
					return "不认识的步骤 %s" % op["op"]
		if last == null or String(last.def.id) != String(r["id"]):
			return "最后拿到的不是 %s" % r["id"]
		made.append(last.uid)
	var exit: Dictionary = r["exit"]
	if String(exit["op"]) == "sell":
		for u in made:
			if m.sell_item(u) < 0:
				return "卖不掉"
	else:
		Alchemy.dissolve(m, made, Alchemy.load_rules(), items)
	return ""


static func run_chain(t: TestCase) -> void:
	t.begin("P05-3b · 同一份档链式重放（#1320）：尘从 0 起；买 4 把角弓批量炼成尘，其余真料现买，造 3 把焰纹复合弓卖掉，连走两轮；调价前（工钱 300）每轮付 1860 回 1800，调价后（350）付 2010 回 1800；数全按游戏公式现算")
	var items := _items()
	var fixed: Dictionary = EconomyCheck.run(_inputs(items))["fixed"]
	var bow: Dictionary = {}
	var horn: Dictionary = {}
	var best := 0.0
	var loops: Array = (fixed["loops"] as Array).duplicate()
	loops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ratio"]) > float(b["ratio"]))
	for lp in loops:     # 无限供给里最高的那条：造弓卖 + 买角弓炼尘
		var b: Dictionary = {}
		var h: Dictionary = {}
		for r in lp["routes"]:
			if String(r["id"]) == "flame_composite_bow" and String((r["exit"] as Dictionary)["op"]) == "sell":
				b = r
			elif String((r["exit"] as Dictionary)["op"]) == "dissolve":
				h = r
		if not b.is_empty() and not h.is_empty():
			bow = b
			horn = h
			best = float(lp["ratio"])
			break
	t.check(not bow.is_empty() and not horn.is_empty(), "校验器最高的无限闭环就是这两条路线（造弓卖、买兵器炼尘）")
	if bow.is_empty() or horn.is_empty():
		return
	# 炼尘那头有好几样并列（角弓 4 把一批、骨巨斧 1 把一批，每点尘一个价），校验器报哪样随内容变；下面固定用角弓走
	horn = {"ops": [{"op": "buy", "id": "horn_bow", "stall": "arms"}]}
	t.check(is_equal_approx(best, 1800.0 / 2010.0), "角弓这条的回收率就是校验器报的最高值")
	t.check(is_equal_approx(best, float((loops[0] as Dictionary)["ratio"])), "造弓卖就在最高的那条里")
	var rules := Market.load_rules()
	var horn_op: Dictionary = (horn["ops"] as Array)[0]
	var horn_stall := Market.stall(StringName(horn_op["stall"]))
	var rec := _recipe("forge_flame_composite_bow")
	var dust_per_bow := 0
	var mats := 0
	for op in bow["ops"]:
		if op["op"] == "dust":
			dust_per_bow += int(op["n"]) * Alchemy.line_cost(rec, String(op["key"]), items, Alchemy.load_rules())
		elif op["op"] == "buy":
			mats += Market.price_of(rules, items.get_def(StringName(op["id"])))
	var horn_price := Market.price_of(rules, items.get_def(&"horn_bow"))
	var sell := MetaState.sell_price_of(ItemInstance.create(items.get_def(&"flame_composite_bow")), GameFlow.load_meta_rules().sell_ratio)
	t.eq(dust_per_bow, 150, "每把弓尘补 150")
	for fee: int in [300, 350]:
		var r := rec.duplicate() as SmithRecipeDef
		r.funds = fee
		var m := _unlocked()
		m.dust = 0
		m.funds = 100000
		var start := Ledger.snapshot(m)
		var want_spend := 4 * horn_price + 3 * (mats + fee)
		for round_i in 2:
			var tag := "工钱 %d 第 %d 轮" % [fee, round_i + 1]
			var f0 := m.funds
			var horns: Array = []
			for i in 4:
				var h := Market.buy_listed(m, rules, items, horn_stall, &"horn_bow")
				if h == null:
					t.check(false, "%s：买不到角弓" % tag)
					return
				horns.append(h.uid)
			var got := Alchemy.dissolve(m, horns, Alchemy.load_rules(), items)
			t.eq([int(got["count"]), m.dust], [4, 450], "%s：4 把角弓一批炼成 450 尘（尘从 0 起）" % tag)
			var made: Array = []
			for k in 3:
				var dust := {}
				var last: ItemInstance = null
				for op in bow["ops"]:
					if op["op"] == "buy":
						last = Market.buy_listed(m, rules, items, Market.stall(StringName(op["stall"])), StringName(op["id"]))
					elif op["op"] == "dust":
						dust[op["key"]] = int(dust.get(op["key"], 0)) + int(op["n"])
					elif op["op"] == "craft":
						var why := Smithy.can_forge(m, r, items, dust)
						if why != "":
							t.check(false, "%s：造不了（%s）" % [tag, why])
							return
						last = Smithy.forge(m, r, items, dust)
				if last == null or String(last.def.id) != "flame_composite_bow":
					t.check(false, "%s：第 %d 把没造出来" % [tag, k + 1])
					return
				made.append(last.uid)
			t.eq(m.dust, 0, "%s：3 把弓正好用完 450 尘，剩 0" % tag)
			var spent := f0 - m.funds
			var back := 0
			for u in made:
				back += m.sell_item(u)
			t.eq([spent, back], [want_spend, 3 * sell], "%s：付 %d（角弓 4×%d + 3×(料 %d + 工钱 %d)），回 %d（3×%d）" % [tag, want_spend, horn_price, mats, fee, 3 * sell, sell])
			t.eq(m.funds - f0, 3 * sell - want_spend, "%s：资金净变化 %+d" % [tag, 3 * sell - want_spend])
		var end := Ledger.diff(start, Ledger.snapshot(m))
		t.eq(end["items"], {}, "工钱 %d：两轮后仓库回到起点（没有剩料、没有剩弓）" % fee)
		t.eq(int(end["dust"]), 0, "工钱 %d：两轮后尘不多不少" % fee)
	t.eq(4 * horn_price + 3 * (mats + 300), 1860, "调价前每轮付 1860（Codex 预期）")
	t.eq(4 * horn_price + 3 * (mats + 350), 2010, "调价后每轮付 2010（Codex 预期）")
	t.eq(3 * sell, 1800, "每轮回 1800")
	t.eq(rec.funds, 350, "数据里工钱已调到 350")


static func run_counterexamples(t: TestCase) -> void:
	t.begin("P05-3b · 反例：人为改坏参数（卖价 1.05、炼化零折损、集市半价、最高闭环那张配方工钱归零），校验器拦下或升级并给路径")
	var items := _items()
	var cases := {
		"卖价 1.05": func(i: EconomyCheck.Inputs) -> void: i.sell_ratio = 1.05,
		"炼化零折损": func(i: EconomyCheck.Inputs) -> void: i.min_loss = 0.0,
		"集市半价": func(i: EconomyCheck.Inputs) -> void:
			var m := i.market.duplicate() as MarketRules
			m.price_mult = 0.5
			i.market = m,
	}
	for k in cases:
		var inp := _inputs(items)
		inp.loose = false
		(cases[k] as Callable).call(inp)
		var got := EconomyCheck.run(inp)
		var g := String((got["fixed"] as Dictionary)["grade"])
		t.check(not bool(got["ok"]) or g != EconomyCheck.OK, "%s：拦下或升级（%.3f %s）" % [k, float(got["max"]), g])
		t.check(String(got["path"]).contains("→"), "%s：报出路径 %s" % [k, String(got["path"]).left(120)])
	var base := _inputs(items)
	base.loose = false
	var top: Dictionary = (EconomyCheck.run(base)["fixed"] as Dictionary)["loop"]
	var recs: Array = top.get("recipes", [])
	t.check(not recs.is_empty(), "当前最高闭环里有配方（%s）" % ", ".join(recs))
	if recs.is_empty():
		return
	var zero := _inputs(items)
	zero.loose = false
	var list: Array = []
	for rec in zero.recipes:
		var r := rec as SmithRecipeDef
		if String(r.id) == String(recs[0]):
			r = r.duplicate() as SmithRecipeDef
			r.funds = 0
		list.append(r)
	zero.recipes = list
	var res := EconomyCheck.run(zero)
	t.check(float(res["max"]) > float(top["ratio"]) and (res["fixed"] as Dictionary)["grade"] != EconomyCheck.OK,
		"%s 工钱归零：回收率从 %.3f 升到 %.3f（%s）" % [recs[0], float(top["ratio"]), float(res["max"]), (res["fixed"] as Dictionary)["grade"]])


static func run_no_false_alarm(t: TestCase) -> void:
	t.begin("P05-3b · 不误报探索利润：只能靠探索料的配方（有一行既买不到也不能尘补），成品价值翻十倍也不进无风险闭环")
	var items := _items()
	var inp := _inputs(items)
	inp.loose = false
	var ways := EconomyCheck._ways(inp, false)
	var target: SmithRecipeDef = null
	for rec in inp.recipes:
		var r := rec as SmithRecipeDef
		if target == null and items.get_def(r.output) != null and not ways.has(String(r.output)):
			target = r
	t.not_null(target, "找到一张只能靠探索料的配方")
	if target == null:
		return
	var before := EconomyCheck.run(inp)
	var out := items.get_def(target.output)
	var old := out.value
	out.value = maxi(ItemValue.of(out), 1) * 10
	var after := EconomyCheck.run(inp)
	out.value = old
	t.eq(float(after["max"]), float(before["max"]), "%s 成品价值 ×10：最高回收率不变（%.3f）" % [target.id, float(after["max"])])
	var hit := ((after["fixed"] as Dictionary)["loops"] as Array).any(func(l: Dictionary) -> bool: return (l["recipes"] as Array).has(String(target.id)))
	t.check(not hit, "没有一条无风险闭环用到 %s" % target.id)
