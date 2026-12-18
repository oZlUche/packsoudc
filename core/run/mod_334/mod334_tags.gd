## MOD-334 物品标签的父类推导与展示取舍。只读原 TagRegistry.implied / shown / first_per_category / is_internal / category_of / name_of
## 与 ItemDef.has_tag；不改注册表、词条或图标。
##
## 原规则：implied = 每个登记了的标签的直接上级（TagDef.parents，去重，不递归）；shown = 去掉内部标签（登记了且 internal 或类别 internal），
## 没登记的留着、重复的也留着；first_per_category = 跳过内部和没归类的，每个类别取道具里先写的那个，两个例外：类别轴上「食材」压过别的，
## 归属轴上 `faith:<神>` 压过非神的；最后按 类别 → 属性 → 本源 → 归属 排。玩法过滤（has_tag）只看 tags 本身和材质，不推上级。
## 这里按同样的规则独立再取一遍代表，与原结果逐类比，并给每个类别的选择依据。
class_name Mod334Tags
extends RefCounted


static func _faith(id: StringName) -> bool:
	return String(id).begins_with(FaithTags.PREFIX)


## 一组标签的明细：{orig, implied, missing_parents, hidden, unknown, dupes, shown, by_cat, picked, mine, why, same, order_ok, names, filter, untouched}
static func look(tags: Array, item: ItemDef = null) -> Dictionary:
	var before := tags.duplicate()
	var implied: Array = TagRegistry.implied(tags)
	var shown: Array = TagRegistry.shown(tags)
	var picked: Array = TagRegistry.first_per_category(tags)
	var missing: Array = []
	for p in implied:
		if not tags.has(p):
			missing.append(p)
	var hidden: Array = []
	var unknown: Array = []
	var dupes: Array = []
	var seen := {}
	var by_cat := {}
	for t in tags:
		var id := StringName(String(t))
		if seen.has(id) and not dupes.has(id):
			dupes.append(id)
		seen[id] = true
		if TagRegistry.is_internal(id):
			hidden.append(id)
			continue
		if TagRegistry.get_def(id) == null and not _faith(id):
			unknown.append(id)
		var cat := TagRegistry.category_of(id)
		if cat == "" or cat == "internal":
			continue
		if not by_cat.has(cat):
			by_cat[cat] = []
		(by_cat[cat] as Array).append(id)
	# 独立再取：每类第一个；类别轴有食材取食材；归属轴有神取第一个神
	var mine: Array = []
	var why := {}
	for cat in TagRegistry.CATEGORY_ORDER:
		if not by_cat.has(cat):
			continue
		var list: Array = by_cat[cat]
		var pick: StringName = list[0]
		var reason := "first" if list.size() == 1 else "first_of_%d" % list.size()
		if cat == TagRegistry.KIND and list.has(TagRegistry.INGREDIENT) and pick != TagRegistry.INGREDIENT:
			pick = TagRegistry.INGREDIENT
			reason = "ingredient_over_%s" % String(list[0])
		elif cat == "affiliation" and not _faith(pick):
			for x in list:
				if _faith(x):
					pick = x
					reason = "faith_over_%s" % String(list[0])
					break
		mine.append(pick)
		why[cat] = reason
	var same := picked.size() == mine.size()
	for i in mini(picked.size(), mine.size()):
		same = same and StringName(String(picked[i])) == mine[i]
	var order_ok := true
	var last := -1
	for t in picked:
		var r := TagRegistry.category_rank(StringName(String(t)))
		order_ok = order_ok and r >= last
		last = r
	# 展示集合与代表的差：给玩家看（shown）但悬浮窗不列的，依据
	var dropped := {}
	for t in shown:
		var id := StringName(String(t))
		if mine.has(id) or dropped.has(id):
			continue
		var cat := TagRegistry.category_of(id)
		dropped[id] = "no_category" if cat == "" else "same_category_%s" % cat
	var names := {}
	for t in tags:
		var id := StringName(String(t))
		names[id] = {"zh": TagRegistry.name_of(id, "zh"), "en": TagRegistry.name_of(id, "en"), "cat": TagRegistry.category_of(id), "rank": TagRegistry.category_rank(id)}
	var filter := {}
	if item != null:
		for p in implied:
			filter[p] = item.has_tag(p)
		for t in hidden:
			filter[t] = item.has_tag(t)
	return {"orig": tags.duplicate(), "implied": implied, "missing_parents": missing, "hidden": hidden, "unknown": unknown, "dupes": dupes,
		"shown": shown, "by_cat": by_cat, "picked": picked, "mine": mine, "why": why, "same": same, "order_ok": order_ok, "dropped": dropped,
		"names": names, "filter": filter, "untouched": tags == before}


## 一件实物：look(def.tags, def) + 原标签数组与注册表在看前看后一样
static func of_item(def: ItemDef) -> Dictionary:
	var keep := def.tags.duplicate()
	var reg := registry_print()
	var r := look(def.tags, def)
	var again := look(def.tags, def)
	r["id"] = String(def.id)
	r["stable"] = again["picked"] == r["picked"] and again["shown"] == r["shown"] and again["implied"] == r["implied"]
	r["def_untouched"] = def.tags == keep
	r["registry_untouched"] = registry_print() == reg
	return r


## 注册表的指纹：id → 类别、内部、上级（看前看后比）
static func registry_print() -> Dictionary:
	var out := {}
	for id in TagRegistry.ids():
		var d := TagRegistry.get_def(id)
		out[id] = [d.category, d.internal, d.parents.duplicate(), d.display_name]
	return out


## 隔离定义：临时登记 [param defs]，跑 [param fn]，再把注册表还原（被盖掉的放回、新加的拿掉）。返回 fn 的结果
static func with_defs(defs: Array, fn: Callable) -> Variant:
	TagRegistry.get_def(&"")     # 先装好原表
	var saved := {}
	for d in defs:
		var id: StringName = (d as TagDef).id
		saved[id] = TagRegistry._defs.get(id, null)
	for d in defs:
		TagRegistry.register(d)
	var out: Variant = fn.call()
	for id in saved:
		if saved[id] == null:
			TagRegistry._defs.erase(id)
		else:
			TagRegistry._defs[id] = saved[id]
	return out


## 全部实物逐件看：{items, mismatch, missing_parents, filter_gap, changed}
static func scan(db: ItemDatabase) -> Dictionary:
	var rows: Array = []
	var mismatch: Array = []
	var missing: Array = []
	var gap: Array = []
	var changed: Array = []
	for id in db.all_ids():
		var d := db.get_def(id)
		var r := of_item(d)
		rows.append(r)
		if not r["same"] or not r["order_ok"]:
			mismatch.append(String(id))
		if not (r["missing_parents"] as Array).is_empty():
			missing.append("%s %s" % [id, str(r["missing_parents"])])
		for k in r["filter"]:
			if (r["implied"] as Array).has(k) and not bool(r["filter"][k]):
				gap.append("%s:%s" % [id, k])
		if not (r["def_untouched"] and r["registry_untouched"] and r["stable"] and r["untouched"]):
			changed.append(String(id))
	return {"items": rows, "mismatch": mismatch, "missing_parents": missing, "filter_gap": gap, "changed": changed}
