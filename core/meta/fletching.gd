## 453（作者 2026-12-05「在基地里加补箭途径，可以是铁匠铺再加个子条目」）：铁匠铺左列【补箭】。
## 仓库里**没满**的箭捆（`ammo` 标签、有耐久）一捆一格；补一捆 = 补满，钱 = 这捆在集市的价 × 缺的比例（向上取整，至少 1）。
## 「全部补满」按列表顺序补，钱不够的那捆起停下（不透支、不补半捆）。补完的箭照旧在仓库原位，只是次数回满
class_name Fletching
extends RefCounted

const TAG := &"ammo"


## 这件是不是箭捆（有耐久的弹药）
static func is_bundle(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.wear != null and inst.def.has_tag(TAG)


## 这捆缺几支（不是箭捆 0）
static func short_of(inst: ItemInstance) -> int:
	if not is_bundle(inst):
		return 0
	return maxi(0, inst.def.wear.max_charges - inst.charges())


## 补满这捆要几枚金币：集市价 × 缺的比例，向上取整，至少 1；不缺 0
static func cost_of(rules: MarketRules, inst: ItemInstance) -> int:
	var short := short_of(inst)
	if short <= 0:
		return 0
	var full := Market.price_of(rules, inst.def)
	return maxi(1, ceili(float(full) * short / float(inst.def.wear.max_charges)))


## 现在补这一捆要几枚：NPC-01 铁匠那三段办完后，每次回来头一捆不收钱
static func price_of(meta: MetaState, rules: MarketRules, inst: ItemInstance) -> int:
	return 0 if short_of(inst) > 0 and Regulars.free_arrows(meta) else cost_of(rules, inst)


## 仓库里没满的箭捆：先按 id、再按剩得少的在前（同一种挨着）
static func bundles(meta: MetaState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if meta == null or meta.warehouse == null:
		return out
	for raw in meta.warehouse.items():
		var inst := raw as ItemInstance
		if short_of(inst) > 0:
			out.append(inst)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		if a.def.id != b.def.id:
			return String(a.def.id) < String(b.def.id)
		if a.charges() != b.charges():
			return a.charges() < b.charges()
		return a.uid < b.uid)
	return out


## 全部补满一共要几枚
static func total_cost(meta: MetaState, rules: MarketRules) -> int:
	var sum := 0
	var list := bundles(meta)
	for inst in list:
		sum += cost_of(rules, inst)
	return sum if list.is_empty() else sum - cost_of(rules, list[0]) + price_of(meta, rules, list[0])


## 这捆能不能补：空串 = 行；否则是说给玩家听的一句
static func can_refill(meta: MetaState, rules: MarketRules, inst: ItemInstance) -> String:
	if short_of(inst) <= 0:
		return UiText.t("fletch.full")
	if meta.funds < price_of(meta, rules, inst):
		return UiText.t("smithy.no_funds")
	return ""


## 补满一捆（仓库里的 [param uid]）；返回空串 = 补了，否则是原因。钱、次数一起动，不会只动一样
static func refill(meta: MetaState, rules: MarketRules, uid: int) -> String:
	var inst := meta.warehouse.get_item(uid) if meta != null and meta.warehouse != null else null
	if inst == null:
		return UiText.t("fletch.full")
	var why := can_refill(meta, rules, inst)
	if why != "":
		return why
	meta.spend_funds(price_of(meta, rules, inst))
	Regulars.use_free_arrows(meta)
	_fill(inst)
	_touch(meta, [inst])
	return ""


## 全部补满：按 [method bundles] 的顺序一捆一捆补，钱不够那捆起停。返回 {"count": 补了几捆, "spent": 花了几枚, "left": 还剩几捆没补}
static func refill_all(meta: MetaState, rules: MarketRules) -> Dictionary:
	var out := {"count": 0, "spent": 0, "left": 0}
	var list := bundles(meta)
	var done: Array[ItemInstance] = []
	for inst in list:
		var c := price_of(meta, rules, inst) if done.is_empty() else cost_of(rules, inst)
		if c > meta.funds - int(out["spent"]):
			break
		out["spent"] = int(out["spent"]) + c
		out["count"] = int(out["count"]) + 1
		_fill(inst)
		done.append(inst)
	out["left"] = list.size() - int(out["count"])
	if int(out["count"]) > 0:
		meta.spend_funds(int(out["spent"]))
		Regulars.use_free_arrows(meta)
		_touch(meta, done)
	return out


static func _fill(inst: ItemInstance) -> void:
	inst.state.erase(WearProfile.CHARGES_KEY)     # 没写 = 满捆（[method ItemInstance.charges]）


## 名字前缀（将尽的 / 半捆 / 满捆）变了：箭所在的那几页各刷一次（页的 changed 连着仓库的）
static func _touch(meta: MetaState, list: Array) -> void:
	var seen := {}
	for raw in list:
		var i := meta.warehouse.page_of((raw as ItemInstance).uid)
		if i >= 0 and not seen.has(i):
			seen[i] = true
			meta.warehouse.pages[i].touch()
