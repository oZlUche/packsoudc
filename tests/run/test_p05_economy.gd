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
		t.check(not bool(got["ok"]), "%s：拦下（%.3f %s）" % [k, float(got["max"]), (got["fixed"] as Dictionary)["grade"]])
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
