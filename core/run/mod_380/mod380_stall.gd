## MOD-380：固定摊位货单与不足时的补货顺序（只读核查）。
## 逐件列出能不能卖（原 _sellable 的每个关口）、摊位排除、常备、额外指定、标签、等级上限的命中原因；
## 独立复算上限内排序（稀有度 → 售价 → ID 文本）和 stall_min_listed 不足时从更高档补位，再与原 Market.catalogue 对照。
## 不刷新、不买卖，不改规则或货单。
class_name Mod380Stall
extends RefCounted


## 原 _sellable 的第一个不通过的关口；通过 = ""
static func unsellable_why(rules: MarketRules, d: ItemDef) -> String:
	if d == null:
		return "no_def"
	if d.is_bag:
		return "bag"
	if d.is_bullion():
		return "bullion"
	if d.is_valuable():
		return "valuable"
	if d.is_token():
		return "token"
	if d.is_sealed():
		return "sealed"
	if d.has_faith():
		return "faith"
	if not rules.allowed_ids.is_empty() and not rules.allowed_ids.has(d.id):
		return "not_allowed"
	for t in d.tags:
		if rules.excluded_tags.has(t):
			return "excluded_tag:" + String(t)
	if rules.excluded_ids.has(d.id):
		return "excluded_id"
	return ""


## 排序键：稀有度、售价、ID 文本（与原顺序同）
static func key_of(rules: MarketRules, d: ItemDef) -> Array:
	return [d.rarity, Market.price_of(rules, d), String(d.id)]


static func _before(a: Array, b: Array) -> bool:
	if a[0] != b[0]:
		return a[0] < b[0]
	if a[1] != b[1]:
		return a[1] < b[1]
	return String(a[2]) < String(b[2])


## 一个摊在一级上的逐件明细。只列和这个摊有关的件（带它的标签、额外指定、常备或摊位排除），其余只计数
static func explain(rules: MarketRules, items: ItemDatabase, st: StallDef, lv: int) -> Dictionary:
	var out := {
		"stall": String(st.id) if st != null else "", "level": lv, "skip": "", "cap": -1,
		"rows": [], "list": [], "orig": [], "same": true, "fills": [], "short_by": 0,
		"staple_excluded": [], "staple_over_cap": [], "double_hit": [], "ties": [], "unrelated": 0,
	}
	if rules == null or items == null or st == null:
		out["skip"] = "no_input"
	elif not st.fixed:
		out["skip"] = "not_fixed"
	elif lv <= 0:
		out["skip"] = "zero_level"
	var orig := Market.catalogue(rules, items, st, lv)
	out["orig"] = Array(orig).map(func(x: StringName) -> String: return String(x))
	if out["skip"] != "":
		out["same"] = (out["orig"] as Array).is_empty()
		return out
	var slice := not rules.allowed_ids.is_empty()
	var cap := 99 if slice else rules.rarity_cap_at(lv)
	out["cap"] = cap
	var listed: Array = []
	var above: Array = []
	var rows: Array = []
	var ids: Array = Array(items.ids()).map(func(x: StringName) -> String: return String(x))
	ids.sort()
	for sid in ids:
		var d := items.get_def(StringName(sid))
		if d == null:
			continue
		var tag_hits: Array = []
		for t in d.tags:
			if st.tags.has(t):
				tag_hits.append(String(t))
		var extra := st.extra_ids.has(d.id)
		var staple := st.staple_ids.has(d.id)
		var stall_out := st.excluded_ids.has(d.id)
		if tag_hits.is_empty() and not extra and not staple and not stall_out:
			out["unrelated"] = int(out["unrelated"]) + 1
			continue
		var line := {
			"id": sid, "rarity": d.rarity, "price": Market.price_of(rules, d),
			"unsellable": unsellable_why(rules, d), "stall_excluded": stall_out,
			"staple": staple, "extra": extra, "tags": tag_hits, "over_cap": d.rarity > cap,
			"verdict": "", "rank": -1,
		}
		if staple and stall_out:
			(out["staple_excluded"] as Array).append(sid)
		if extra and not tag_hits.is_empty():
			(out["double_hit"] as Array).append(sid)
		if line["unsellable"] != "":
			line["verdict"] = "unsellable"
		elif stall_out:
			line["verdict"] = "stall_excluded"
		elif staple:
			line["verdict"] = "staple"
			if d.rarity > cap:
				(out["staple_over_cap"] as Array).append(sid)
			listed.append(d)
		elif d.rarity <= cap:
			line["verdict"] = "in_cap"
			listed.append(d)
		else:
			line["verdict"] = "above_cap"
			above.append(d)
		rows.append(line)
	var by := func(a: ItemDef, b: ItemDef) -> bool: return _before(key_of(rules, a), key_of(rules, b))
	listed.sort_custom(by)
	above.sort_custom(by)
	var fills: Array = []
	while listed.size() < rules.stall_min_listed and not above.is_empty():
		var f: ItemDef = above.pop_front()
		listed.append(f)
		fills.append(String(f.id))
	var mine: Array = listed.map(func(x: ItemDef) -> String: return String(x.id))
	var rank := {}
	for k in mine.size():
		rank[mine[k]] = k
	for it in rows:
		var r: Dictionary = it
		if rank.has(r["id"]):
			r["rank"] = rank[r["id"]]
			if fills.has(r["id"]):
				r["verdict"] = "fill"
	for k in mine.size() - 1:
		var a := items.get_def(StringName(mine[k]))
		var b := items.get_def(StringName(mine[k + 1]))
		if a.rarity == b.rarity and Market.price_of(rules, a) == Market.price_of(rules, b):
			(out["ties"] as Array).append([mine[k], mine[k + 1]])
	out["rows"] = rows
	out["list"] = mine
	out["fills"] = fills
	out["short_by"] = maxi(0, rules.stall_min_listed - mine.size())
	out["same"] = mine == out["orig"]
	out["unique"] = _unique(mine)
	return out


static func _unique(a: Array) -> bool:
	var seen := {}
	for x in a:
		if seen.has(x):
			return false
		seen[x] = true
	return true


## 某一件的明细行（没有 = {}）
static func row_for(e: Dictionary, id: String) -> Dictionary:
	for r in e.get("rows", []):
		if (r as Dictionary)["id"] == id:
			return r
	return {}


## 开关入口：关了（或值不对）只给开关结果
static func detail(rules: MarketRules, items: ItemDatabase, st: StallDef, lv: int, raw: Variant = {}) -> Dictionary:
	var k := Mod380Keys.resolve(raw)
	if not bool(k["on"]):
		return k
	var out := explain(rules, items, st, lv)
	out["on"] = true
	return out
