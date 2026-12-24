## SCAV-MOVE-01（拾荒者【拆东补西】【物尽其用】）：放弃一件装备，把它的一条普通词条临时移到另一件上。
## 这里只算哪些移法合法，不改东西；真的移在 [ScavengerRun]。
##
## 能移什么看词条表：来源独占的（`exclusive` 或限定 `sources`）不算普通词条，不能取也不能盖住，其余都行；
## 目标移完要过 [method ItemAffixes.problems]（条数、复杂条上限、互斥、重复、数值）。两件的主属性要一样。
## 两边都读原有词条，所以移来的取不走，再移一次从原样算起（[MovedAffix]）
extends RefCounted


## 每种移法一行：{source_index, target_index, gain, covered, after, chance, parts}。
## gain / covered 是 {id, value, text}，covered 空 = 放进空位；after 是移完以后的词条。
## [param products] 是拆这件的产物表，里面的纯零件按 [param rank] 级【物尽其用】有机会留一件
static func preview(source: ItemInstance, target: ItemInstance, db: ItemDatabase, products: Array, rank: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if source == null or target == null or db == null or source == target or not usable(source, db) or not usable(target, db):
		return out
	var from := ItemAffixes.of(source)
	var base := ItemAffixes.of(target)
	var stat := ItemAffixes.stat_for(source.def, String(from.get("src", "")))
	if from.is_empty() or stat != ItemAffixes.stat_for(target.def, String(base.get("src", ItemAffixes.SRC_LEGACY))):
		return out
	var parts := pure_parts(products, db)
	var chance := clampi(rank, 0, 3) * 25 if not parts.is_empty() else 0
	var from_rolls: Array = from["rolls"]
	var rolls: Array = base.get("rolls", [])
	for i in from_rolls.size():
		var id := String(from_rolls[i]["id"])
		var value := int(from_rolls[i]["value"])
		if not is_ordinary(id):
			continue
		for at in rolls.size() + 1:
			if at < rolls.size() and (not is_ordinary(String(rolls[at]["id"])) or (String(rolls[at]["id"]) == id and int(rolls[at]["value"]) == value)):
				continue     # 盖不得，或者盖上去一模一样
			var after := MovedAffix.with_row(base, at, id, value)
			if not ItemAffixes.problems(target.def, after, db).is_empty():
				continue
			out.append({"source_index": i, "target_index": at, "gain": _view(target, base, id, value),
				"covered": _view(target, base, String(rolls[at]["id"]), int(rolls[at]["value"])) if at < rolls.size() else {},
				"after": after, "chance": chance, "parts": parts.duplicate()})
	return out


## 不是包，词条读得懂、合规则（没有词条也行）
static func usable(inst: ItemInstance, db: ItemDatabase) -> bool:
	if inst.def == null or inst.def.is_bag:
		return false
	if not inst.state.has(ItemAffixes.KEY):
		return true
	return ItemAffixes.malformed(inst.state[ItemAffixes.KEY]).is_empty() and ItemAffixes.problems(inst.def, ItemAffixes.of(inst), db).is_empty()


static func is_ordinary(id: String) -> bool:
	var row: Variant = (ItemAffixes.rules().get("candidates", {}) as Dictionary).get(id)
	return row is Dictionary and not bool((row as Dictionary).get("exclusive", false)) and not (row as Dictionary).has("sources")


## 产物里的纯零件，几份算几份（材料不算）
static func pure_parts(products: Array, db: ItemDatabase) -> Array:
	return products.filter(func(id: Variant) -> bool: return _is_pure_component(db.get_def(StringName(String(id)))))


static func _is_pure_component(def: ItemDef) -> bool:
	return def != null and def.has_tag(&"component") and not def.has_tag(&"material")


static func _view(target: ItemInstance, base: Dictionary, id: String, value: int) -> Dictionary:
	return {"id": id, "value": value, "text": AffixRefresh.line_text(target.def, String(base.get("src", ItemAffixes.SRC_LEGACY)), id, value)}
