## TECH-TREE-03【按需冶炼】：打造时差几块秘银锭，就在同一次打造里现炼几块。
##
## 只炼缺的；炼一块要的银锭和金币照原来那张冶炼配方。报价先在一份局外进度的副本里从头做一遍，做得成才算数，
## 所以任何一样不够都整笔不动（真正提交在 [method GameFlow.forge_smelting]）
class_name SmeltShort
extends RefCounted

const RECIPE := &"smith_mithril_ingot"


## 冶炼配方；还不会炼返回 null
static func ingot(meta: MetaState, recipes: Array) -> SmithRecipeDef:
	var r := SmithRecipeDef.find(recipes, RECIPE)
	return r if r != null and Smithy.knows(meta, r) and r.level <= Smithy.level(meta) else null


## 这一张差几块（0 = 不差、用不上、还不会炼）。[param mode] = 标准制作的做法：补缺看仓库有几块，真料、混料看自动配得到几块，尘制不用
static func count(meta: MetaState, recipe: SmithRecipeDef, recipes: Array, dust: Dictionary = {}, mode: String = "") -> int:
	var r := ingot(meta, recipes)
	if r == null or recipe == null or recipe.id == r.id or mode == StandardCraft.MODE_DUST:
		return 0
	var key := String(r.output)
	var need := Smithy.line_need(recipe, key, dust if mode == "" else {})
	if need <= 0:
		return 0
	var got: int = int(Smithy.have(meta, recipe).get(key, 0)) if mode == "" else (StandardCraft.auto_picks(meta, recipe)["picks"].get(key, []) as Array).size()
	return maxi(0, need - got)


## 报价：{n（炼几块）, silver（用几块银锭）, funds（炼的钱）, smelt_why（炼不成的原因）, why（整笔做不成的原因）, plan（标准制作炼完后的报价）,
## picks（补上新炼那几块的挑料表；没挑料为空）}。[param copy] 是只拿来试的副本，会被改掉
static func quote(copy: MetaState, recipe: SmithRecipeDef, recipes: Array, items: ItemDatabase, dust: Dictionary = {}, mode: String = "", picks: Dictionary = {}) -> Dictionary:
	var out := {"n": count(copy, recipe, recipes, dust, mode), "silver": 0, "funds": 0, "smelt_why": "", "why": "", "plan": {}, "picks": {}}
	if int(out["n"]) <= 0:
		return out
	var r := ingot(copy, recipes)
	for key in r.inputs:
		out["silver"] = int(out["silver"]) + int(r.inputs[key]) * int(out["n"])
	out["funds"] = r.funds * int(out["n"])
	var made := smelt(copy, r, items, int(out["n"]), picks)
	if made.size() < int(out["n"]):
		out["smelt_why"] = Smithy.can_forge(copy, r, items)
		if String(out["smelt_why"]) == "":
			out["smelt_why"] = UiText.t("smithy.missing")
		out["why"] = out["smelt_why"]
		return out
	if mode != "":
		out["plan"] = StandardCraft.plan(copy, recipe, mode, items)
		out["why"] = out["plan"]["why"]
		return out
	out["why"] = Smithy.can_forge(copy, recipe, items, dust)
	if not picks.is_empty():
		out["picks"] = with_made(picks, r, made)
		if String(out["why"]) == "" and not Smithy.picks_ok(copy, recipe, out["picks"], dust):
			out["why"] = UiText.t("smithy.missing")
	return out


## 炼 [param n] 块，避开 [param picks] 里已经挑去打造的料。返回炼出来的那几块，不够 [param n] 就是中途炼不成
static func smelt(meta: MetaState, r: SmithRecipeDef, items: ItemDatabase, n: int, picks: Dictionary = {}) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var taken := {}
	for key in picks:
		for uid in picks[key]:
			taken[int(uid)] = true
	for i in n:
		if Smithy.can_forge(meta, r, items) != "":
			break
		var use := {}
		for key in Smithy.line_keys(r):
			use[key] = Smithy.line_choices(meta, r, key).filter(func(it: ItemInstance) -> bool: return not taken.has(it.uid)) \
				.slice(0, Smithy.line_need(r, key)).map(func(it: ItemInstance) -> int: return it.uid)
		var made := Smithy.forge(meta, r, items, {}, use)
		if made == null:
			break
		out.append(made)
	return out


static func with_made(picks: Dictionary, r: SmithRecipeDef, made: Array[ItemInstance]) -> Dictionary:
	var out := picks.duplicate(true)
	var key := String(r.output)
	out[key] = (out.get(key, []) as Array) + made.map(func(it: ItemInstance) -> int: return it.uid)
	return out
