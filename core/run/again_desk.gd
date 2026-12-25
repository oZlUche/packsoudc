## AGAIN-01【照上回】：五处各自的报价和动手。记了什么在 [SameAgain]，这里算「照上回做一遍要什么、差几份、多少钱」，再照报价做。
## 报价带指纹（"key"）：交回来的和现在算的对不上（价钱、料、仓库变了）就一样不动，让玩家再看一眼。
## 铁匠铺和集市的报价在局外进度的副本里从头做一遍，所以料、钱、仓库放不放得下都和手动做一样
class_name AgainDesk
extends RefCounted

const EDITS := {SameAgain.BREW: "canteen.edit", SameAgain.POT: "canteen.edit", SameAgain.FORGE: "smithy.forge", SameAgain.MARKET: "market.buy"}
const PLENTY := 1 << 40


static func _stay(flow: GameFlow) -> int:
	return BrewBarrel.now(flow.meta)


## 出不出【照上回】
static func open(flow: GameFlow, place: StringName) -> bool:
	if flow.meta == null or not SameAgain.ready(flow.meta.same, place, _stay(flow)) or EDITS.has(place) and flow.camp_why(EDITS[place]) != "":
		return false
	match place:
		SameAgain.STALL:
			return flow.stall_open()
		SameAgain.BREW:
			return flow.canteen_open()
		SameAgain.POT:
			return flow.canteen_open() and not flow.meta.canteen.eaten \
				and SameAgain.cells_sig(cells(flow, place)) == String(flow.meta.same[String(place)]["sig"])
		SameAgain.FORGE:
			var r := recipe(flow)
			return flow.facility_open(&"smithy") and r != null and Smithy.revealed(flow.meta, r) and Smithy.knows(flow.meta, r)
	return flow.facility_open(Market.ID)


## 酿桶、锅、小摊上回的摆法
static func cells(flow: GameFlow, place: StringName) -> Array:
	return flow.meta.canteen.last.get("cells", []) if place == SameAgain.POT else SameAgain.seen(flow.meta.same, place).get("cells", [])


static func recipe(flow: GameFlow) -> SmithRecipeDef:
	return SmithRecipeDef.find(flow.smith_recipes, StringName(String(SameAgain.seen(flow.meta.same, SameAgain.FORGE).get("sig", ""))))


## 报价：{"rows": [{"id", "n": 要几份, "miss": 差几份}], "miss": 一共差几份, "cost": 做这一遍多少钱,
## "fill": {集市里补得上的 id: 几份}, "fill_cost": 补齐多少钱, "fill_why": 补不了的原因, "why": 现在做不了的原因, "out"/"count": 打出什么、几件, "key": 指纹}
static func plan(flow: GameFlow, place: StringName) -> Dictionary:
	var out := {"rows": [] as Array[Dictionary], "miss": 0, "cost": 0, "fill": {}, "fill_cost": 0, "fill_why": "", "why": "", "out": &"", "count": 0}
	if not open(flow, place):
		out["why"] = UiText.t("same.gone")
	else:
		match place:
			SameAgain.FORGE:
				_plan_forge(flow, out)
			SameAgain.MARKET:
				_plan_market(flow, out)
			_:
				_plan_cells(flow, place, out)
		for id: StringName in out["fill"]:
			out["fill_cost"] += Market.price_of(flow.market(), flow.items.get_def(id)) * int(out["fill"][id])
		if not (out["fill"] as Dictionary).is_empty():
			out["fill_why"] = _fill_why(flow, out)
	out["key"] = JSON.stringify([out, flow.meta.session_id()]).md5_text()
	return out


static func _row(out: Dictionary, id: StringName, n: int, miss: int) -> void:
	(out["rows"] as Array[Dictionary]).append({"id": id, "n": n, "miss": miss})
	out["miss"] += miss


static func _plan_cells(flow: GameFlow, place: StringName, out: Dictionary) -> void:
	var c := flow.meta.canteen
	var want := {}
	for cell: Dictionary in cells(flow, place):
		if not Cookware.SPECS.has(StringName(String(cell["id"]))):
			want[StringName(String(cell["id"]))] = int(want.get(StringName(String(cell["id"])), 0)) + 1
	var got := {}
	match place:
		SameAgain.POT: got = c.coverage(cells(flow, place))
		SameAgain.STALL: got = flow.meta.stall.supply(flow.meta, cells(flow, place))
		_: got = c.barrel.supply_cells(flow.meta, cells(flow, place))
	var lack := {}
	for cell: Dictionary in got["gaps"]:
		lack[StringName(String(cell["id"]))] = int(lack.get(StringName(String(cell["id"])), 0)) + 1
	for id: StringName in want:
		var miss := int(lack.get(id, 0))
		_row(out, id, want[id], miss)
		if miss > 0 and place != SameAgain.STALL and stall_of(flow, id) != null:     # 小摊不补：买来再摆，最多卖回本钱
			out["fill"][id] = miss
	if place == SameAgain.BREW and c.barrel.is_sealed():
		out["why"] = UiText.t("brew.why_%s" % BrewBarrel.WHY_SEALED)


static func _copy(flow: GameFlow) -> MetaState:
	var copy := MetaState.from_dict(flow.meta.to_dict(), flow.items, flow.meta_rules, flow.tech_defs)
	copy.save_id = flow.meta.session_id()
	return copy


## 在副本里照打 k 件：差的料先当作集市补上了，补不上就停
static func _plan_forge(flow: GameFlow, out: Dictionary) -> void:
	var r := recipe(flow)
	var rec := SameAgain.seen(flow.meta.same, SameAgain.FORGE)
	var copy := _copy(flow)
	copy.funds = PLENTY
	var had := _tally(copy)
	var lack := {}
	out["out"] = r.output
	out["count"] = SameAgain.forge_count(rec, _stay(flow))
	for i in int(out["count"]):
		var dust := dust_for(copy, r, rec["dust"])
		var short := false
		for key in Smithy.line_keys(r):
			for k in Smithy.line_need(r, key, dust) - int(Smithy.have(copy, r)[key]):
				var id := _seller(flow, r, key)
				lack[id] = int(lack.get(id, 0)) + 1
				if stall_of(flow, id) == null or not _hand(copy, flow.items.get_def(id)):
					short = true
				else:
					out["fill"][id] = int(out["fill"].get(id, 0)) + 1
					had[id] = int(had.get(id, 0)) + 1
		if short:
			break
		var why := Smithy.can_forge(copy, r, flow.items, dust)
		if why != "" or Smithy.forge(copy, r, flow.items, dust) == null:
			out["why"] = why if why != "" else UiText.t("smithy.full")
			break
	out["cost"] = PLENTY - copy.funds
	var left := _tally(copy)
	for id: StringName in had:
		var n := int(had[id]) - int(left.get(id, 0))
		if n > 0 or lack.has(id):
			_row(out, id, maxi(n, int(lack.get(id, 0))), int(lack.get(id, 0)))
			lack.erase(id)
	for id: StringName in lack:
		_row(out, id, int(lack[id]), int(lack[id]))
	if out["why"] == "" and int(out["miss"]) > 0:
		out["why"] = UiText.t("smithy.missing")
	elif out["why"] == "" and flow.meta.funds < int(out["cost"]):
		out["why"] = UiText.t("smithy.no_funds")


static func _tally(meta: MetaState) -> Dictionary:
	var out := {}
	for it: ItemInstance in meta.warehouse.items():
		out[it.def.id] = int(out.get(it.def.id, 0)) + 1
	return out


## 上回用尘补的那几样，这回还缺才补，最多补那么多
static func dust_for(meta: MetaState, r: SmithRecipeDef, was: Dictionary) -> Dictionary:
	var out := {}
	var got := Smithy.have(meta, r)
	for key: String in was:
		var n := mini(int(was[key]), Smithy.line_need(r, key) - int(got.get(key, 0)))
		if n > 0:
			out[key] = n
	return out


## 这一行缺了该买哪样：点名的就是它；材料格挑集市里合格的最便宜的
static func _seller(flow: GameFlow, r: SmithRecipeDef, key: String) -> StringName:
	if not key.begins_with("slot:"):
		return StringName(key)
	var best: ItemDef = null
	for st in Market.stalls():
		for id in Market.catalogue(flow.market(), flow.items, st, Market.level(flow.meta)):
			var def := flow.items.get_def(id)
			if Smithy.line_fits(r, key, ItemInstance.create_preview(def, 0, 1)) \
					and (best == null or Market.price_of(flow.market(), def) < Market.price_of(flow.market(), best)):
				best = def
	return best.id if best != null else StringName(key)


## 哪个固定摊在卖它（没有 = null）
static func stall_of(flow: GameFlow, id: StringName) -> StallDef:
	if flow.camp_why("market.buy") != "" or not flow.facility_open(Market.ID):
		return null
	for st in Market.stalls():
		if Market.catalogue(flow.market(), flow.items, st, Market.level(flow.meta)).has(id):
			return st
	return null


## 散货摊上摆着没卖的那几格
static func _loose(meta: MetaState, id: StringName) -> Array[int]:
	var out: Array[int] = []
	for i in meta.market_stock.size():
		if String(meta.market_stock[i].get("id", "")) == String(id) and not Market.is_sold(meta, i):
			out.append(i)
	return out


## 买来的一件放好：食材先进食材仓库，别的进仓库。放不下 = false
static func _hand(meta: MetaState, def: ItemDef) -> bool:
	var inst := ItemInstance.create(def, 0)
	inst.uid = meta.allocate_uid()
	ItemStory.begin(inst, ItemStory.MARKET)
	return meta.canteen_open() and meta.canteen.stash(inst) or meta.warehouse.try_add(inst, true)


## 上回那一篮，按现价、现在的钱和仓库买得到几件
static func _plan_market(flow: GameFlow, out: Dictionary) -> void:
	var copy := _copy(flow)
	var want: Dictionary = SameAgain.seen(flow.meta.same, SameAgain.MARKET, _stay(flow))["done"]
	for k: String in want:
		var got := _buy(flow, copy, StringName(k), int(want[k]))
		_row(out, StringName(k), int(want[k]), int(want[k]) - got)
		out["cost"] += got * Market.price_of(flow.market(), flow.items.get_def(StringName(k)))
	if (out["rows"] as Array).all(func(r: Dictionary) -> bool: return r["miss"] == r["n"]):
		var gone := (out["rows"] as Array).all(func(r: Dictionary) -> bool: return stall_of(flow, r["id"]) == null and _loose(flow.meta, r["id"]).is_empty())
		var poor := (out["rows"] as Array).all(func(r: Dictionary) -> bool: return flow.meta.funds < Market.price_of(flow.market(), flow.items.get_def(r["id"])))
		out["why"] = UiText.t("market.sold_out" if gone else "market.no_funds" if poor else "market.full")


## 固定摊有就在固定摊买，没有再看散货摊。返回买到几件
static func _buy(flow: GameFlow, meta: MetaState, id: StringName, n: int) -> int:
	var st := stall_of(flow, id)
	if st != null:
		return Market.buy_listed_n(meta, flow.market(), flow.items, st, id, n)
	var got := 0
	for i in _loose(meta, id).slice(0, n):
		if Market.buy(meta, flow.market(), flow.items, i) == null:
			break
		got += 1
	return got


static func _fill_why(flow: GameFlow, out: Dictionary) -> String:
	if flow.meta.funds < int(out["fill_cost"]):
		return UiText.t("market.no_funds")
	var copy := _copy(flow)
	for id: StringName in out["fill"]:
		for i in int(out["fill"][id]):
			if not _hand(copy, flow.items.get_def(id)):
				return UiText.t("market.full")
	return ""


## 【补齐】：照报价 [param key] 把集市里有的缺料买来。返回空串 = 买了（存盘），否则是原因，一样没动
static func fill(flow: GameFlow, place: StringName, key: String) -> String:
	var p := plan(flow, place)
	if p["key"] != key:
		return UiText.t("same.changed")
	if (p["fill"] as Dictionary).is_empty():
		return UiText.t("market.sold_out")
	if p["fill_why"] != "":
		return p["fill_why"]
	return flow.camp_step(func() -> bool:
		for id: StringName in p["fill"]:
			for i in int(p["fill"][id]):
				if not _hand(flow.meta, flow.items.get_def(id)):
					return false
		flow.meta.spend_funds(int(p["fill_cost"]))
		return true)


## 铁匠铺、集市再点一次：照报价 [param key] 打 / 买。返回空串 = 做了（存盘），否则是原因，一样没动
static func go(flow: GameFlow, place: StringName, key: String) -> String:
	var p := plan(flow, place)
	if p["key"] != key:
		return UiText.t("same.changed")
	if p["why"] != "":
		return p["why"]
	if place == SameAgain.FORGE:
		return flow.camp_step(func() -> bool:
			var r := recipe(flow)
			var was: Dictionary = SameAgain.seen(flow.meta.same, place)["dust"]
			for i in int(p["count"]):
				if flow.forge_one(r, dust_for(flow.meta, r, was)) != "":
					return false
			return true)
	return flow.camp_step(func() -> bool:
		for r: Dictionary in p["rows"]:
			var n := int(r["n"]) - int(r["miss"])
			if n > 0 and _buy(flow, flow.meta, r["id"], n) != n:
				return false
			if n > 0:
				SameAgain.note_buy(flow.meta.same, r["id"], n, _stay(flow), true)
		return true)
