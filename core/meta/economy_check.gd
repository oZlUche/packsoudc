## P05-3b（作者转 Codex 修订方案 2026-12-14）：基地里「可无限重复、无风险」的经济闭环自动校验。导入时和测试里都跑，新增道具、配方不用再逐个手测。
## 原则：同物同价 —— 不看物品从哪来，只按游戏里真用的公式（集市价 [method Market.price_of]、卖价 [method MetaState.sell_price_of]、
## 炼化 [method Alchemy.yield_of] / [method Alchemy.dust_of_one]、尘补 [method Alchemy.line_cost]）算。加工可以有利润，资源之间可以互换，
## 只拦「回到起点、什么都没多投、资源却没少甚至多了」的循环。
##
## 资源只有两种可以无限来回的：金币 F、尘 D（物品都是中间态：买到 / 造出 → 卖掉 / 炼掉）。
## 一条「路线」= 拿到一件东西的一种做法（买、尘补、造，多级展开）+ 一种处理（卖或炼），记它投入和拿回的 (F, D)。
## 闭环回收率（以某一种资源 X 计）= 一组路线按倍数组合、另一种资源 Y 不亏的前提下，X 拿回 ÷ X 投入 的最大值。
## 这是线性分式规划，最优解至多用到两条路线（一条约束 + 归一化），所以「单条 + 两两组合」就是全部 —— 在下面路线集合之内一条不漏。
## 路线集合的边界（报告里照实写）：多级加工展开到 [member Inputs.depth] 层；每件东西只留 (F, D) 不被支配的几种做法；
## 炼化按单件和批量（[member Inputs.batch] 件）两种算；不在集合里的系统（食堂、苗圃、委托、局内熔合 / 铸牌 / 碎片、局内商店回购）另列未覆盖。
## 一次性的东西（科技、铁匠铺等级、首次真料打造后才开的尘补、集市等级）按「已解锁」算，不拿来抵后面的循环。
## 有限供给（散货摊：数量有限，每局免费换一批，在家换货要钱且越换越贵）单独一组算，标「有限」，不和无限的混判。
class_name EconomyCheck
extends RefCounted

const OK := "满足"
const OVER := "超标"
const EVEN := "无损"
const GAIN := "套利"

const SUPPLY_FIXED := "无限"
const SUPPLY_LOOSE := "有限"

const EPS := 0.000001
const KEEP := 6     # 每件东西留几种不被支配的做法


class Inputs:
	var items: ItemDatabase
	var recipes: Array = []
	var market: MarketRules
	var stalls: Array = []
	var alchemy: AlchemyRules
	var min_loss: float = 0.4
	var sell_ratio: float = 0.5
	var rho: float = 0.9
	var depth: int = 3
	var batch: int = 100
	var loose: bool = true     # 散货摊也算（单独一组）


## 从盘上的资产凑齐输入（测试、工具用；导入时由导入器另凑）
static func from_disk(items: ItemDatabase) -> Inputs:
	var inp := Inputs.new()
	inp.items = items
	inp.recipes = SmithRecipeDef.load_all()
	inp.market = Market.load_rules()
	inp.stalls = Market.stalls()
	inp.alchemy = Alchemy.load_rules()
	inp.min_loss = min_loss_of(inp.alchemy)
	inp.sell_ratio = GameFlow.load_meta_rules().sell_ratio
	inp.rho = target_of(StandardCraft.rules())
	return inp


## 首测目标回收率（craft_rules.json economy.max_recovery，没写 = 0.9）
static func target_of(r: Dictionary) -> float:
	var e: Variant = r.get("economy", {})
	return float((e as Dictionary).get("max_recovery", 0.9)) if e is Dictionary else 0.9


## 协会节点能把炼化折损降到的最低值（永久解锁，按最低算）
static func min_loss_of(ar: AlchemyRules) -> float:
	var out := ar.loss
	var f := Commissions.faction(ar.faction)
	if f != null:
		for n in Commissions.nodes_of(f):
			if String(n.get("effect", "")) == "alchemy_loss":
				out = minf(out, float(n.get("value", out)))
	return out


## 回收率 → 等级
static func grade(ratio: float, rho: float) -> String:
	if ratio > 1.0 + EPS:
		return GAIN
	if ratio >= 1.0 - EPS:
		return EVEN
	if ratio > rho + EPS:
		return OVER
	return OK


## 返回 {"ok"（无限供给里没有无损 / 套利）, "max", "path", "fixed": 结果, "loose": 结果（没算 = 空表）}
## 每个结果 = {"max", "grade", "loop"（最高的那个闭环，见 [method _loop]）, "loops"（所有算到的闭环）, "routes"（路线数）}
static func run(inp: Inputs) -> Dictionary:
	var fixed := _analyse(inp, false)
	var out := {"fixed": fixed, "loose": {}}
	if inp.loose:
		out["loose"] = _analyse(inp, true)
	var g := String(fixed["grade"])
	out["ok"] = g != GAIN and g != EVEN
	out["max"] = float(fixed["max"])
	out["path"] = String((fixed["loop"] as Dictionary).get("text", ""))
	return out


static func _analyse(inp: Inputs, with_loose: bool) -> Dictionary:
	var ways := _ways(inp, with_loose)
	var routes := _routes(inp, ways)
	var loops: Array = []
	for r in routes:
		var one := _single(r)
		if not one.is_empty():
			loops.append(one)
	for x in ["F", "D"]:
		var y := "D" if x == "F" else "F"
		var makers := _makers(routes, x, y)
		for c in routes:
			if _net(c, y) >= -EPS or _gross_out(c, x) <= 0.0:
				continue
			var need := -_net(c, y)
			var best := -1.0
			var best_p := {}
			for p in makers:
				# 补平要的倍数 = need ÷ p 的 Y 净产出；回收率 = (c 回 + 倍数·p 回) ÷ (c 投 + 倍数·p 投)
				var x_in := _gross_in(c, x) + need * float(p["a"])
				var x_out := _gross_out(c, x) + need * float(p["b"])
				var ratio := 2.0 if x_in <= EPS else x_out / x_in
				if ratio > best:
					best = ratio
					best_p = p
			if not best_p.is_empty():
				loops.append(_loop([c, best_p["r"]], [1.0, need / _net(best_p["r"], y)], x, best))
	var top := {"ratio": 0.0, "text": "", "routes": []}
	for lp in loops:
		var r := float(lp["ratio"])
		var t := float(top["ratio"])
		# 都已经 > 100% 时先报路线少的（根上那条），其余照回收率
		if (r > 1.0 + EPS and t > 1.0 + EPS and ((lp["routes"] as Array).size() < (top["routes"] as Array).size()
				or (lp["routes"] as Array).size() == (top["routes"] as Array).size() and r > t)) or (not (t > 1.0 + EPS and r > 1.0 + EPS) and r > t):
			top = lp
	# 金币换尘最好的比率（买来直接炼）：跨资源闭环的一半
	var f2d := {"rate": 0.0, "text": ""}
	for r in routes:
		if int(r["in_d"]) == 0 and float(r["out_f"]) == 0.0 and int(r["in_f"]) > 0 and float(r["out_d"]) / float(r["in_f"]) > float(f2d["rate"]):
			f2d = {"rate": float(r["out_d"]) / float(r["in_f"]), "text": " → ".join(r["steps"])}
	return {"max": float(top["ratio"]), "grade": grade(float(top["ratio"]), inp.rho), "loop": top, "loops": loops, "routes": routes.size(), "f2d": f2d}


# ---------- 做法：一件东西怎么无风险地拿到，(F, D) 各花多少 ----------

## id → [{f, d, steps: Array, supply, recipes: Array}]
static func _ways(inp: Inputs, with_loose: bool) -> Dictionary:
	var ways := {}
	var lv := inp.market.slots_per_level.size()
	for st in inp.stalls:
		if (st as StallDef).fixed:
			for id in Market.catalogue(inp.market, inp.items, st, lv):
				var p := Market.price_of(inp.market, inp.items.get_def(id))
				_add(ways, String(id), {"f": p, "d": 0, "steps": ["买 %s @%d（固定摊）" % [id, p]], "supply": SUPPLY_FIXED, "recipes": [],
					"ops": [{"op": "buy", "id": String(id), "stall": String((st as StallDef).id)}]})
	if with_loose:
		for id in Market.loose_candidates(inp.market, inp.items):
			var p := Market.price_of(inp.market, inp.items.get_def(id))
			_add(ways, String(id), {"f": p, "d": 0, "steps": ["买 %s @%d（散货摊）" % [id, p]], "supply": SUPPLY_LOOSE, "recipes": [],
				"ops": [{"op": "buy_loose", "id": String(id)}]})
	for _pass in inp.depth:
		for rec in inp.recipes:
			var r := rec as SmithRecipeDef
			if inp.items.get_def(r.output) == null:
				continue
			for w in _recipe_ways(r, inp, ways):
				if r.output_count > 1:     # MAP04-D：一次出好几件 → 摊到每件（往下取整：宁可算便宜，查得严）
					w["f"] = floori(float(w["f"]) / r.output_count)
					w["d"] = floori(float(w["d"]) / r.output_count)
				_add(ways, String(r.output), w)
	return ways


## 一张配方的几种无风险做法：每一行取尘补，或拿别的做法凑（买的 / 造的），工钱另加
static func _recipe_ways(r: SmithRecipeDef, inp: Inputs, ways: Dictionary) -> Array:
	var combos: Array = [{"f": r.funds, "d": 0, "steps": [], "supply": SUPPLY_FIXED, "recipes": [String(r.id)], "ops": []}]
	for key in Smithy.line_keys(r):
		var n := Smithy.line_need(r, key)
		var opts: Array = []
		var by_dust := Alchemy.line_cost(r, key, inp.items, inp.alchemy)
		if by_dust >= 0:
			opts.append({"f": 0, "d": by_dust * n, "steps": ["尘补 %s×%d @%d" % [key, n, by_dust]], "supply": SUPPLY_FIXED, "recipes": [],
				"ops": [{"op": "dust", "recipe": String(r.id), "key": key, "n": n}]})
		var ids: Array = []
		if key.begins_with("slot:"):
			var slot := r.slots()[int(key.substr(5))]
			for id in ways:
				if SmithRecipeDef.slot_fits(slot, inp.items.get_def(StringName(id))):
					ids.append(id)
		elif ways.has(key):
			ids.append(key)
		for id in ids:
			for w in ways[id]:
				if (w["recipes"] as Array).has(String(r.id)):
					continue     # 不拿自己的成品当自己的料
				var steps: Array = (w["steps"] as Array).duplicate() if n == 1 else ["（%s）×%d" % ["；".join(w["steps"]), n]]
				var ops: Array = []
				for i in n:
					ops.append_array(w["ops"])
				opts.append({"f": int(w["f"]) * n, "d": int(w["d"]) * n, "steps": steps, "supply": w["supply"], "recipes": w["recipes"], "ops": ops})
		opts = _front(opts)
		if opts.is_empty():
			return []
		var next: Array = []
		for c in combos:
			for o in opts:
				var steps: Array = (c["steps"] as Array).duplicate()
				steps.append_array(o["steps"])
				var recs: Array = (c["recipes"] as Array).duplicate()
				for id in o["recipes"]:
					if not recs.has(id):
						recs.append(id)
				var ops: Array = (c["ops"] as Array).duplicate()
				ops.append_array(o["ops"])
				next.append({"f": int(c["f"]) + int(o["f"]), "d": int(c["d"]) + int(o["d"]), "steps": steps,
					"supply": SUPPLY_LOOSE if c["supply"] == SUPPLY_LOOSE or o["supply"] == SUPPLY_LOOSE else SUPPLY_FIXED, "recipes": recs, "ops": ops})
		combos = _front(next)
	for c in combos:
		(c["steps"] as Array).append("造 %s（工钱 %d）" % [r.id, r.funds])
		(c["ops"] as Array).append({"op": "craft", "recipe": String(r.id)})
	return combos


static func _add(ways: Dictionary, id: String, w: Dictionary) -> void:
	var list: Array = ways.get(id, [])
	list.append(w)
	ways[id] = _front(list)


## 只留不被支配的（F 和 D 都不更省的去掉；一样省的留无限供给那种），最多 [constant KEEP] 种
static func _front(list: Array) -> Array:
	var out: Array = []
	for a in list:
		var beaten := false
		for b in list:
			if is_same(a, b):
				continue
			var le: bool = int(b["f"]) <= int(a["f"]) and int(b["d"]) <= int(a["d"])
			var lt: bool = int(b["f"]) < int(a["f"]) or int(b["d"]) < int(a["d"]) or (a["supply"] == SUPPLY_LOOSE and b["supply"] == SUPPLY_FIXED)
			if le and lt:
				beaten = true
				break
		if not beaten and not out.any(func(o: Dictionary) -> bool: return int(o["f"]) == int(a["f"]) and int(o["d"]) == int(a["d"])):
			out.append(a)
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return int(p["f"]) + int(p["d"]) < int(q["f"]) + int(q["d"]))
	return out.slice(0, KEEP)


# ---------- 路线：做法 + 处理 ----------

## 每件拿得到的东西 × 每种做法 × {卖（[method MetaState.sell_item] 收的才算）, 炼单件, 炼批量}。
## 每条路线带 ops（买 / 尘补 / 造 / 卖 / 炼），测试照着它用真实服务重放，核对算的和游戏里真发生的一样
static func _routes(inp: Inputs, ways: Dictionary) -> Array:
	var out: Array = []
	for id in ways:
		var def := inp.items.get_def(StringName(id))
		var inst := ItemInstance.create(def)
		var sold := MetaState.sell_price_of(inst, inp.sell_ratio)
		var can_sell := not (def.is_unique() or def.is_ticket() or def.is_commission())
		var can := Alchemy.can_dissolve(inst, inp.alchemy)
		var one := Alchemy.dust_of_one(inst, inp.min_loss, inp.items) if can else -1
		var many := _batch_dust(inst, inp) if can else -1.0
		for w in ways[id]:
			var base := {"id": id, "in_f": int(w["f"]), "in_d": int(w["d"]), "steps": w["steps"], "supply": w["supply"], "recipes": w["recipes"], "ops": w["ops"]}
			if can_sell:
				out.append(_route(base, "卖 %s → %d 金币" % [id, sold], float(sold), 0.0, {"op": "sell", "id": id}))
			if one >= 0:
				out.append(_route(base, "炼 %s（单件）→ %d 尘" % [id, one], 0.0, float(one), {"op": "dissolve", "id": id, "batch": 1}))
			if many > float(one) + EPS:
				out.append(_route(base, "炼 %s（%d 件一批，每件均摊）→ %.2f 尘" % [id, inp.batch, many], 0.0, many, {"op": "dissolve", "id": id, "batch": inp.batch}))
	return out


## 一批 [member Inputs.batch] 件一起炼，每件均摊几点尘（照 [method Alchemy.preview] 的分法：封顶的成品单算，其余合起来折）
static func _batch_dust(inst: ItemInstance, inp: Inputs) -> float:
	var v := Alchemy.dust_value_of(inst)
	var cap := Alchemy.forged_cap(inst.def, inp.items)
	if cap >= 0 and Alchemy.yield_of(v, 1, inp.min_loss) > cap:
		return float(cap)
	return float(Alchemy.yield_of(v * inp.batch, inp.batch, inp.min_loss)) / float(inp.batch)


static func _route(base: Dictionary, last: String, out_f: float, out_d: float, op: Dictionary) -> Dictionary:
	var r := base.duplicate()
	var steps: Array = (base["steps"] as Array).duplicate()
	steps.append(last)
	r["steps"] = steps
	r["exit"] = op
	r["out_f"] = out_f
	r["out_d"] = out_d
	return r


static func _gross_in(r: Dictionary, x: String) -> float:
	return float(r["in_f"]) if x == "F" else float(r["in_d"])


static func _gross_out(r: Dictionary, x: String) -> float:
	return float(r["out_f"]) if x == "F" else float(r["out_d"])


static func _net(r: Dictionary, x: String) -> float:
	return _gross_out(r, x) - _gross_in(r, x)


# ---------- 闭环 ----------

## 能净产出 Y 的路线，按「每净产出 1 个 Y：投多少 X（a）、回多少 X（b）」去掉被支配的（a 不更小、b 不更大）
static func _makers(routes: Array, x: String, y: String) -> Array:
	var all: Array = []
	for r in routes:
		var g := _net(r, y)
		if g > EPS:
			all.append({"r": r, "a": _gross_in(r, x) / g, "b": _gross_out(r, x) / g})
	all.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["a"]) < float(q["a"]) or (float(p["a"]) == float(q["a"]) and float(p["b"]) > float(q["b"])))
	var out: Array = []
	var top_b := -1.0
	for p in all:
		if float(p["b"]) > top_b + EPS:
			out.append(p)
			top_b = float(p["b"])
	return out


## 单条路线自己就回到起点：只花一种资源、只拿回同一种（另一种没亏）
static func _single(r: Dictionary) -> Dictionary:
	for x in ["F", "D"]:
		var y := "D" if x == "F" else "F"
		if _net(r, y) < -EPS or _gross_in(r, x) <= 0.0 or _gross_out(r, x) <= 0.0:
			continue
		var ratio := _gross_out(r, x) / _gross_in(r, x)
		if _net(r, y) > EPS and ratio >= 1.0 - EPS:
			ratio = 1.0 + EPS * 10.0     # 这一种不亏、另一种还多了 = 套利
		return _loop([r], [1.0], x, ratio)
	return {}


## 一个闭环的报告：每条路线、倍数、每步、两种资源的净变化、回收率、供给、用到的配方、建议先调的参数
static func _loop(rs: Array, mult: Array, x: String, ratio: float) -> Dictionary:
	var df := 0.0
	var dd := 0.0
	var parts: Array[String] = []
	var supply := SUPPLY_FIXED
	var recs: Array = []
	for i in rs.size():
		var r: Dictionary = rs[i]
		var m := float(mult[i])
		df += m * _net(r, "F")
		dd += m * _net(r, "D")
		parts.append("%s[×%.3f：投 %d 金币 + %d 尘，回 %.2f 金币 + %.2f 尘] %s" % ["" if i == 0 else "＋ ", m, int(r["in_f"]), int(r["in_d"]),
			float(r["out_f"]), float(r["out_d"]), " → ".join(r["steps"])])
		if r["supply"] == SUPPLY_LOOSE:
			supply = SUPPLY_LOOSE
		for id in r["recipes"]:
			if not recs.has(id):
				recs.append(id)
	var by := "金币" if x == "F" else "尘"
	return {"ratio": ratio, "by": by, "net_f": df, "net_d": dd, "supply": supply, "recipes": recs, "routes": rs, "mult": mult,
		"text": "以%s计 %.3f · 净变化 金币 %+.2f 尘 %+.2f · %s" % [by, ratio, df, dd, " ".join(parts)], "hint": _hint(rs)}


## 按 Codex 的排查顺序给第一个能动的参数：集市价 / 供给 → 炼化效率 → 尘补耗量 → 配方工钱和用料 → 物品价值
static func _hint(rs: Array) -> String:
	var all := " ".join(rs.map(func(r: Dictionary) -> String: return " ".join(r["steps"])))
	if all.contains("散货摊"):
		return "散货摊这件的价格倍率或供给（有限供给）"
	if all.contains("固定摊") and all.contains("炼 "):
		return "这件的集市价，或炼化折损"
	if all.contains("固定摊"):
		return "这件的集市价或卖价"
	if all.contains("尘补"):
		return "这张配方的尘补耗量，或工钱"
	return "这张配方的工钱、用料，或成品价值"
