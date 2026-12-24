## TECH-LAB-01【拆样制模】Ⅱ、Ⅲ：缺一份普通辅料时，用两份同档、同材质的真料抵上。Ⅱ级一次抵一份，Ⅲ级能在两样辅料上各抵一份。
##
## 能抵什么只认 data/authoring/balance/craft_swaps.json。抵上的那份身上有记号：不算全真料，没有初始词条，也不算真料打造过
class_name CraftSwap
extends RefCounted

const PATH := "res://data/authoring/balance/craft_swaps.json"
const COST := 2

static var _cached: Dictionary = {}


static func table() -> Dictionary:
	if _cached.is_empty():
		_cached = StandardCraft.load_rules(PATH)
	return _cached.get("swaps", {})


## 一次能在几样辅料上抵
static func limit(meta: MetaState) -> int:
	return clampi(TechService.level(meta, PrepList.TECH) - 1, 0, 2)


## 这张现在能抵的几样：[{"key", "alt", "uids"（会用掉的两件，不够就少）, "why"（空 = 能抵）}]。只列缺的；[param taken] = 已经挑去打造的
static func options(meta: MetaState, recipe: SmithRecipeDef, mode: String = "", taken: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if recipe == null or limit(meta) <= 0 or mode == StandardCraft.MODE_DUST or not Smithy.knows(meta, recipe):
		return out
	var row: Dictionary = table().get(String(recipe.id), {})
	var real := StandardCraft.real_keys(recipe)
	var hand_in := Alchemy.hand_in_uids(meta)
	var own := {}     # 这张自己要用的不拿去抵
	var picks: Dictionary = StandardCraft.auto_picks(meta, recipe)["picks"]
	if taken.is_empty():     # 玩家自己挑了料：只避开挑走的
		for key in picks:
			for uid in picks[key]:
				own[int(uid)] = true
	for key in Smithy.line_keys(recipe):
		if not row.has(key) or real.has(key) or (picks.get(key, []) as Array).size() >= Smithy.line_need(recipe, key):
			continue
		var alt := StringName(String(row[key]))
		var uids: Array[int] = []
		for raw in meta.warehouse.items():
			var it := raw as ItemInstance
			if uids.size() < COST and it.def.id == alt and not own.has(it.uid) and not taken.has(it.uid) and StandardCraft.held_reason(meta, it, hand_in) == "":
				uids.append(it.uid)
		out.append({"key": key, "alt": alt, "uids": uids, "why": "" if uids.size() == COST else UiText.t("swap.short")})
	return out


## 抵上 [param keys] 那几样：拿走替代料，换成一份带记号的。返回 键 → 新的那份；有一样抵不成返回空（调用的地方整笔撤回）
static func apply(meta: MetaState, recipe: SmithRecipeDef, items: ItemDatabase, keys: Array[String], mode: String = "", picks: Dictionary = {}) -> Dictionary:
	var out := {}
	if keys.size() > limit(meta):
		return out
	var taken := {}
	for key in picks:
		for uid in picks[key]:
			taken[int(uid)] = true
	var rows := {}
	for o in options(meta, recipe, mode, taken):
		rows[o["key"]] = o
	for key in keys:
		if not rows.has(key) or String(rows[key]["why"]) != "" or out.has(key):
			return {}
		for uid in rows[key]["uids"]:
			if meta.warehouse.remove(int(uid)) == null:
				return {}
		var made := ItemInstance.create(items.get_def(StringName(key)), 0)
		made.uid = meta.allocate_uid()
		made.state[ItemInstance.SWAPPED_KEY] = true
		if not meta.warehouse.try_add(made, true):
			return {}
		out[key] = made
	return out


## 挑料表补上抵的那几份（没挑料 = 空，按默认挑法）
static func with_made(picks: Dictionary, made: Dictionary) -> Dictionary:
	var out := picks.duplicate(true)
	if not picks.is_empty():
		for key in made:
			out[key] = (out.get(key, []) as Array) + [(made[key] as ItemInstance).uid]
	return out


## 表对不对：配方、材料都在，点名的真是这张要的，同档同材质的普通素材，两份不比一份便宜。返回错误句子
static func validate(recipes: Array, items: ItemDatabase, swaps: Dictionary = table()) -> Array[String]:
	var errs: Array[String] = []
	for rid: String in swaps:
		var r := SmithRecipeDef.find(recipes, StringName(rid))
		if r == null:
			errs.append("替代表里的配方 %s 不存在" % rid)
			continue
		for key: String in swaps[rid]:
			var a := items.get_def(StringName(key))
			var b := items.get_def(StringName(String(swaps[rid][key])))
			if a == null or b == null or a == b or not (r.inputs.has(key) or r.inputs.has(StringName(key))):
				errs.append("%s 的 %s 写错了" % [rid, key])
			elif a.rarity != b.rarity or a.material != b.material or not a.has_tag(&"material") or not b.has_tag(&"material"):
				errs.append("%s：%s 和 %s 不是同档同材质的素材" % [rid, key, b.id])
			elif StandardCraft.real_keys(r).has(key) or rid.begins_with("forge_"):
				errs.append("%s 的 %s 必须用实物" % [rid, key])
			elif ItemValue.of(b) * COST < ItemValue.of(a):
				errs.append("%s：两份 %s 比一份 %s 便宜" % [rid, b.id, key])
	return errs
