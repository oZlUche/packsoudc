## P05-3b 全局买卖价差校验（docs/collaboration/P05.md「全局买卖价差校验」，用户 2026-12-14 确认）：
## 所有能买、又能直接卖掉的东西逐项独立查（不走 [EconomyCheck] 的多级路线，不受它的深度、裁剪、有限供给警告影响）。
## 按玩家实际付出的总额 B、实际到手的总额 S（整数）比：
##   B ≤ 0 = 非正买价；S > B = 倒挂；S = B = 等价 —— 三种都是错，导入不产出（限量的也一样）
##   能无限重复的（固定摊买 → 基地卖）还要 S ÷ B ≤ 首测上限（craft_rules economy.max_recovery），按整数比 1000×S ≤ 千分比×B；超了 = 超标（警告，B10 不过）
##   有限供给（散货摊、局内商店）超过上限：列出库存、补货和换货代价，不判通过（待验）
## 价钱全用游戏里真用的函数：集市 [method Market.price_of]、基地回收 [method MetaState.sell_price_of]、局内商店 [method ShopSession.price_for] / [method ShopSession.sell_price_for]。
## 局内商店的买价按能同时叠上的最大折扣算（所有带 [ShopPriceMult] 的局外 buff 连乘，只取 < 1 的）。可叠的东西多了自动纳入，不维护 id 名单。
## 第二轮（Codex 168a7dc8f）：补基地散货摊包位（[method Market._draw_bag]，按满级稀有度上限）、局内包位（[method ShopSession._roll_bag]，包池全部）、
## 地图写死的货架（data/maps/*.json 节点内容的 shop_stock，每套局内规则各算一遍）；可堆叠的除 1、2、3、10、11 件外再比一行「上界」（见 [constant STACK_BOUND]）。
## 第三轮（Codex 49a9235cb）：上界不再取百万件样本，改为未取整的精确比（见 [method _bound_rows]）；超标时给出一个可证超标的数量并用游戏函数实算核对。
## 不覆盖（报告照写）：随身技能（不是物品）、局内商店回购自己卖掉的那件（原价撤销，另有测试）
class_name SpreadCheck
extends RefCounted

const PASS := "通过"
const OVER := "超标"
const EVEN := "等价"
const INVERT := "倒挂"
const NON_POSITIVE := "非正买价"
const ERRORS: Array[String] = [EVEN, INVERT, NON_POSITIVE]

const BUY_FIXED := "固定摊"
const BUY_LOOSE := "散货摊"
const BUY_RUN := "局内商店"
const BUY_BAG := "包位"
const BUY_SHELF := "货架"
const BUY_WEIGH := "论斤"
const BUY_GUESS := "猜价"
const BUY_BACK := "离店再来买回"
const SELL_BASE := "基地出售"
const SELL_RUN := "局内商人"

## 可堆叠的按这几个数量各比一次（整批与拆批取整），再加一行「上界」（n 记作 [constant STACK_BOUND]，不是样本）：
## 一摞 n 件卖 floor(n·c)（c = 每件未取整的回收，基地是 V·r，贵重品 / 金银是 V），买 n·p（p 整数单价）；比值 ≤ c/p，n 越大越逼近，摞数在代码里没有上限。
## 所以「有没有哪个合法数量超标」当且仅当 c/p > 上限，按有理数精确比：c = 分子/分母（r 取能还原同一个浮点数的最短小数，至多 9 位），1000·分子 > 千分比·p·分母。
## 精度超过 9 位小数的回收比判不了，记进 "inexact"，导入报错。
## 等价 / 倒挂不会只在某个数量出现：c ≥ p 时 floor(c) ≥ p（p 是整数），n = 1 那一行就判出来
## 局内商人收整摞 = floor(一件定价 × 件数 × 出售比例)（Codex 74fd078e8 返修后），c = 一件定价 × 出售比例，同样出上界行
const STACK_BOUND := -1
const MAX_DECIMALS := 9
const STACK_NS: Array[int] = [1, 2, 3, 10, 11]


class Inputs:
	var items: ItemDatabase
	var market: MarketRules
	var stalls: Array = []
	var sell_ratio: float = 0.5
	var economies: Array = []     # EconomyRules
	var shop_mult: float = 1.0     # 局内商店能叠到的最低买价倍数
	var rho: float = 0.9
	var bag_pool: BagPool = null     # 基地散货摊包位、局内包位抽的包池；null = 不比包位
	var shelves: Array = []     # 地图写死的货架：{"where": 地图#节点, "ids": [道具 id]}
	var buy_back: bool = true     # 比不比「离店再来买回」（测试隔离别的渠道时关掉；导入和工具一直开）


static func from_disk(items: ItemDatabase) -> Inputs:
	var inp := Inputs.new()
	inp.items = items
	inp.market = Market.load_rules()
	inp.stalls = Market.stalls()
	inp.sell_ratio = GameFlow.load_meta_rules().sell_ratio
	inp.economies = load_economies()
	inp.shop_mult = best_shop_mult(RunBuffs.load_all().values())
	inp.rho = EconomyCheck.target_of(StandardCraft.rules())
	inp.bag_pool = BagPool.standard()
	inp.shelves = load_shelves()
	return inp


## 地图文件里写死的货架（节点内容 shop_stock）
static func load_shelves(dir_path: String = "res://data/maps") -> Array:
	var out: Array = []
	var files := Array(DirAccess.get_files_at(dir_path))
	files.sort()
	for f in files:
		if not String(f).ends_with(".json"):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir_path.path_join(f)))
		if not (parsed is Dictionary):
			continue
		for n in (parsed as Dictionary).get("nodes", []):
			if not (n is Dictionary):
				continue
			var content: Variant = (n as Dictionary).get("content", {})
			if content is Dictionary and (content as Dictionary).has(ShopSession.FIXED_KEY):
				var nid: Variant = (n as Dictionary).get("id", "?")
				out.append({"where": "%s#%s" % [String(f).get_basename(), str(int(nid)) if (nid is float or nid is int) else str(nid)], "ids": (content as Dictionary)[ShopSession.FIXED_KEY]})
	return out


static func load_economies(dir_path: String = "res://data/economy_rules") -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir_path):
		if f.ends_with(".tres") or f.ends_with(".res"):
			var r := load(dir_path.path_join(f)) as EconomyRules
			if r != null:
				out.append(r)
	out.sort_custom(func(a: EconomyRules, b: EconomyRules) -> bool: return String(a.id) < String(b.id))
	return out


## 所有 buff 里 < 1 的商店买价倍数连乘（能同时叠上的最低买价）
static func best_shop_mult(buffs: Array) -> float:
	var m := 1.0
	for b in buffs:
		var def := b as RunBuffDef
		if def == null:
			continue
		for e in def.effects:
			if e is ShopPriceMult and (e as ShopPriceMult).factor < 1.0:
				m *= maxf(0.0, (e as ShopPriceMult).factor)
	return m


## 判级（整数比）：[param repeatable] 假的超上限也记「超标」，由调用方按有限供给另列
static func grade(b: int, s: int, rho: float) -> String:
	if b <= 0:
		return NON_POSITIVE
	if s > b:
		return INVERT
	if s == b:
		return EVEN
	var permille := roundi(rho * 1000.0)
	return OVER if 1000 * s > permille * b else PASS


## 返回 {"ok"（没有错、上界都判得了）, "inexact"（上界判不了的说明）, "errors", "over"（可重复的超标）, "limited"（有限供给超上限，待验）, "rows", "channels", "uncovered"}
static func run(inp: Inputs) -> Dictionary:
	var buys := _buys(inp)
	var rows: Array = []
	var inexact: Array[String] = []
	for key in buys:
		var b: Dictionary = buys[key]
		var def: ItemDef = b["def"]
		for sell in _sells(inp, def, String(b["channel"])):
			for n in (STACK_NS if def.stackable else [1] as Array[int]):
				rows.append(_row(def, b, sell, n, inp.rho))
			if def.stackable and bool(sell["linear"]):
				if (sell["unit"] as Array).is_empty():
					inexact.append("%s：%s → %s 回收比不是至多 %d 位的小数，上界判不了" % [def.id, b["channel"], sell["channel"], MAX_DECIMALS])
				else:
					var more := _bound_rows(def, b, sell, inp.rho)
					rows.append_array(more)
					if more.size() > 1 and String(more[1]["grade"]) != OVER:
						inexact.append("%s：%s → %s 上界超标，但 ×%d 实算是 %s（浮点与精确比不符）" % [def.id, b["channel"], sell["channel"], int(more[1]["n"]), more[1]["grade"]])
	var errors := rows.filter(func(r: Dictionary) -> bool: return ERRORS.has(String(r["grade"])))
	var over := rows.filter(func(r: Dictionary) -> bool: return r["grade"] == OVER and bool(r["repeatable"]))
	var limited := rows.filter(func(r: Dictionary) -> bool: return r["grade"] == OVER and not bool(r["repeatable"]))
	var channels := {}
	for k in buys:
		var c := String(buys[k]["channel"])
		channels[c] = int(channels.get(c, 0)) + 1
	return {"ok": errors.is_empty() and inexact.is_empty(), "errors": errors, "over": over, "limited": limited, "rows": rows, "channels": channels, "inexact": inexact,
		"uncovered": ["随身技能（不是物品）", "局内商店回购自己卖掉的那件（原价撤销，见 test_p05_spread）"]}


static func _row(def: ItemDef, b: Dictionary, sell: Dictionary, n: int, rho: float) -> Dictionary:
	var inst := ItemInstance.create(def)
	if n > 1:
		inst.set_stack(n)
	var bb := int(b["price"]) * n
	var ss := int((sell["price"] as Callable).call(inst))
	return {"id": String(def.id), "buy": b["channel"], "sell": sell["channel"], "n": n, "B": bb, "S": ss, "grade": grade(bb, ss, rho),
		"repeatable": bool(b["repeatable"]) and bool(sell["repeatable"]), "supply": b["supply"], "ratio": float(ss) / float(bb) if bb > 0 else INF}


## 上界行：B = p·分母、S = 分子（c/p 的精确比，同一个 [method grade] 判）；超标时再加一行见证：
## 差 D = 1000·分子 − 千分比·p·分母 > 0，取 n = floor(1000·分母 / D) + 1，则 n·c − 1 > 千分比·n·p / 1000，floor(n·c) 必超；用游戏函数实算这一摞核对
static func _bound_rows(def: ItemDef, b: Dictionary, sell: Dictionary, rho: float) -> Array:
	var num := int(sell["unit"][0])
	var den := int(sell["unit"][1])
	var p := int(b["price"])
	var bound := {"id": String(def.id), "buy": b["channel"], "sell": sell["channel"], "n": STACK_BOUND, "B": p * den, "S": num, "grade": grade(p * den, num, rho),
		"repeatable": bool(b["repeatable"]) and bool(sell["repeatable"]), "supply": b["supply"], "ratio": float(num) / float(p * den) if p > 0 else INF}
	var out: Array = [bound]
	if bound["grade"] == OVER:
		var d := num * 1000 - roundi(rho * 1000.0) * p * den
		@warning_ignore("integer_division")
		var w := _row(def, b, sell, (1000 * den) / d + 1, rho)     # 整数除法就是要的 floor
		w["witness"] = true
		out.append(w)
	return out


## 回收比 r 写成最短的十进制小数（能还原同一个浮点数，至多 [constant MAX_DECIMALS] 位）乘面值 v：[分子, 分母]；还原不了返回 []
static func _scaled(v: int, r: float) -> Array:
	var den := 1
	for d in MAX_DECIMALS + 1:
		var num := roundi(r * float(den))
		if float(num) / float(den) == r:
			return [v * num, den]
		den *= 10
	return []


## 一行说明（导入报错、工具、测试共用）
static func describe(r: Dictionary) -> String:
	var n := "上界（未取整精确比）" if int(r["n"]) == STACK_BOUND else ("×%d（上界见证）" % int(r["n"]) if bool(r.get("witness", false)) else "×%d" % int(r["n"]))
	return "%s：%s %s 实付 %d → %s 到手 %d（%s，%.3f；%s）" % [r["grade"], r["id"], n, int(r["B"]), r["sell"], int(r["S"]), r["buy"], float(r["ratio"]), r["supply"]]


## 买得到的：渠道 + id → {def, channel, price（单件实付）, repeatable, supply}
static func _buys(inp: Inputs) -> Dictionary:
	var out := {}
	var lv := inp.market.slots_per_level.size()
	for st in inp.stalls:
		var sd := st as StallDef
		if not sd.fixed:
			continue
		for id in Market.catalogue(inp.market, inp.items, sd, lv):
			var d := inp.items.get_def(id)
			out["%s/%s/%s" % [BUY_FIXED, sd.id, id]] = {"def": d, "channel": "%s·%s" % [BUY_FIXED, sd.id], "price": Market.price_of(inp.market, d),
				"repeatable": true, "supply": "无限"}
	var slots := inp.market.slots_per_level[lv - 1] if lv > 0 else 0
	for id in Market.loose_candidates(inp.market, inp.items):
		var d := inp.items.get_def(id)
		out["%s/%s" % [BUY_LOOSE, id]] = {"def": d, "channel": BUY_LOOSE, "price": Market.price_of(inp.market, d), "repeatable": false,
			"supply": "散货摊每批 %d 格各 1 件，每局免费换一批，在家换货 %d 金币起每次 +%d" % [slots, inp.market.refresh_cost, inp.market.refresh_step]}
	for e in inp.economies:
		var er := e as EconomyRules
		var ids: Array = ShopSession.candidates(er, inp.items)
		for id in er.bullion_shallow.keys() + er.bullion_deep.keys():
			if inp.items.get_def(StringName(String(id))) != null and not ids.has(StringName(String(id))):
				ids.append(StringName(String(id)))
		for id in ids:
			var d := inp.items.get_def(StringName(String(id)))
			out["%s/%s/%s" % [BUY_RUN, er.id, id]] = {"def": d, "channel": "%s·%s" % [BUY_RUN, er.id], "price": ShopSession.price_for(d, er, inp.shop_mult),
				"repeatable": false, "supply": "局内每家店 %d 件（另有包架和一格金银），换货 %d 金币，买价按最大折扣 ×%.3f" % [er.shop_stock, er.shop_refresh_price, inp.shop_mult]}
		# SHOP-KIND-01 三种怪店：论斤的按重量，另两种按能谈到的最低价（猜价的底价下限也低过整板的七折）
		for wd in OddShop.weigh_pool(er, inp.items):
			out["%s/%s/%s/%s" % [BUY_RUN, BUY_WEIGH, er.id, wd.id]] = {"def": wd, "channel": "%s·%s·%s" % [BUY_RUN, BUY_WEIGH, er.id], "price": OddShop.weigh_price(wd),
				"repeatable": false, "supply": "论斤的店每家 %d 件，换货 %d 金币" % [OddShop.WEIGH_STOCK, er.shop_refresh_price]}
		for gd in OddShop.plain(er, inp.items):
			out["%s/%s/%s/%s" % [BUY_RUN, BUY_GUESS, er.id, gd.id]] = {"def": gd, "channel": "%s·%s·%s" % [BUY_RUN, BUY_GUESS, er.id],
				"price": maxi(1, ceili(ShopSession.price_for(gd, er) * OddShop.FLOOR_LOW - 0.000001)), "repeatable": false, "supply": "猜价的店每家 %d 件，不换货" % OddShop.GUESSES}
		if inp.bag_pool != null and er.shop_bag_slot_chance > 0.0:
			for be in inp.bag_pool.candidates(inp.items):
				var bd := inp.items.get_def((be as BagPoolEntry).bag)
				if bd != null:
					out["%s/%s/%s/%s" % [BUY_RUN, BUY_BAG, er.id, bd.id]] = {"def": bd, "channel": "%s·%s·%s" % [BUY_RUN, BUY_BAG, er.id],
						"price": ShopSession.price_for(bd, er, inp.shop_mult), "repeatable": false,
						"supply": "局内每家店包架两只，%.0f%% 概率再加一只，不随换货重抽" % (er.shop_bag_slot_chance * 100.0)}
		for sh in inp.shelves:
			for raw in (sh as Dictionary).get("ids", []):
				var fd := inp.items.get_def(StringName(String(raw)))
				if fd != null:
					out["%s/%s/%s/%s/%s" % [BUY_RUN, BUY_SHELF, sh["where"], er.id, fd.id]] = {"def": fd, "channel": "%s·%s %s·%s" % [BUY_RUN, BUY_SHELF, sh["where"], er.id],
						"price": ShopSession.price_for(fd, er, inp.shop_mult), "repeatable": false, "supply": "地图 %s 写死的货架，开张摆一次、不刷新" % sh["where"]}
	# Codex 74fd078e8：你卖给商人的东西留在他棋盘上，离店再来按他的要价（[method ShopSession.goods_price]，一件定价 × 件数）买回 ——
	# 任何商人肯收的东西都能这样「买到」（结晶这类买不到的也是），逐件按局内买价和各处卖价比
	for e in (inp.economies if inp.buy_back else []):
		var er := e as EconomyRules
		for id in inp.items.all_ids():
			var bd := inp.items.get_def(id)
			if bd == null or bd.is_unique() or bd.is_ticket() or bd.is_commission() or bd.is_keepsake():
				continue
			out["%s/%s/%s" % [BUY_BACK, er.id, bd.id]] = {"def": bd, "channel": "%s·%s·%s" % [BUY_RUN, BUY_BACK, er.id],
				"price": ShopSession.price_for(bd, er, inp.shop_mult), "repeatable": false,
				"supply": "只能买回自己先前以 %.0f%% 卖给这家店的（离店再来，原单回购价作废）" % (er.shop_sell_ratio * 100.0)}
	if inp.bag_pool != null and inp.market.bag_slot_from_level > 0 and lv >= inp.market.bag_slot_from_level:
		for be in inp.bag_pool.candidates(inp.items, inp.market.rarity_cap_at(lv)):
			var bd := inp.items.get_def((be as BagPoolEntry).bag)
			if bd != null:
				out["%s/%s/%s" % [BUY_LOOSE, BUY_BAG, bd.id]] = {"def": bd, "channel": "%s·%s" % [BUY_LOOSE, BUY_BAG], "price": Market.price_of(inp.market, bd),
					"repeatable": false, "supply": "散货摊 %d 级起最后一格是空包，每批一个，换货同散货摊" % inp.market.bag_slot_from_level}
	return out


## 能卖到哪：基地出售（独一、券、委托物不收）；局内商人（每种经济规则一家，带进局里的也能卖）
static func _sells(inp: Inputs, def: ItemDef, buy_channel: String) -> Array:
	var out: Array = []
	if not (def.is_unique() or def.is_ticket() or def.is_commission()):
		var ratio := inp.sell_ratio
		var v := ItemValue.of(def)
		var unit: Array = [v, 1] if def.is_valuable() or def.is_bullion() else _scaled(v, ratio)
		out.append({"channel": SELL_BASE, "repeatable": true, "price": func(i: ItemInstance) -> int: return MetaState.sell_price_of(i, ratio), "unit": unit, "linear": true})
	for e in inp.economies:
		var er := e as EconomyRules
		if buy_channel.begins_with(BUY_RUN) and not buy_channel.ends_with(String(er.id)):
			continue     # 局内买的只卖回同一种规则的商人（一局一套规则）
		out.append({"channel": "%s·%s" % [SELL_RUN, er.id], "repeatable": false, "price": func(i: ItemInstance) -> int: return ShopSession.sell_price_for(i.def, i, er),
			"unit": _scaled(ShopSession.price_for(def, er), er.shop_sell_ratio), "linear": true})
	return out
