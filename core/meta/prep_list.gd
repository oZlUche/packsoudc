## TECH-LAB-01【拆样制模】Ⅰ：备料单。挑一张配方，仓库里的料给它留出来，卖东西、交委托、做别的配方、别的自动取料都碰不到。
##
## 留着的那几件身上记着配方 id（[constant ItemInstance.PREP_KEY]，[method ItemInstance.is_locked_by_player] 认它），打那一张时照用、排在最前。
## 同时只留一张（[member MetaState.prep]）；打成了、换一张、点掉就都放开
class_name PrepList
extends RefCounted

const TECH := &"pattern_lab"


static func open_in(meta: MetaState) -> bool:
	return TechService.level(meta, TECH) >= 1


static func is_on(meta: MetaState, recipe: SmithRecipeDef) -> bool:
	return meta != null and recipe != null and meta.prep != &"" and meta.prep == recipe.id


## 给这一张留料；原来留着别的就先放开。没研究、还不会打返回 false
static func start(meta: MetaState, recipe: SmithRecipeDef) -> bool:
	if not open_in(meta) or recipe == null or not Smithy.knows(meta, recipe):
		return false
	clear(meta)
	meta.prep = recipe.id
	top_up(meta, recipe)
	return true


## 仓库里又有合用的就补留，补了几件。锁着、收藏、委托要交的都不拿（[method StandardCraft.auto_picks]）
static func top_up(meta: MetaState, recipe: SmithRecipeDef) -> int:
	if not is_on(meta, recipe):
		return 0
	var n := 0
	var picks: Dictionary = StandardCraft.auto_picks(meta, recipe)["picks"]
	for key in picks:
		for uid in picks[key]:
			var it := meta.warehouse.get_item(int(uid))
			if it != null and not it.is_prepped():
				it.state[ItemInstance.PREP_KEY] = String(recipe.id)
				n += 1
	return n


static func clear(meta: MetaState) -> void:
	if meta == null:
		return
	meta.prep = &""
	for raw in meta.warehouse.items():
		(raw as ItemInstance).state.erase(ItemInstance.PREP_KEY)


## 打成了一张：正是留料的那张就收单，多留的放开
static func on_forged(meta: MetaState, recipe: SmithRecipeDef) -> void:
	if is_on(meta, recipe):
		clear(meta)


## 单独放开一件（玩家要拿去用）
static func let_go(inst: ItemInstance) -> void:
	if inst != null:
		inst.state.erase(ItemInstance.PREP_KEY)


## 每一行要几件、留了几件、差的一件原价多少：[{"key", "def"（材料格 = 够格里最便宜的）, "need", "have", "price"}]
static func rows(meta: MetaState, recipe: SmithRecipeDef, items: ItemDatabase) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if meta == null or recipe == null:
		return out
	var got: Dictionary = StandardCraft.auto_picks(meta, recipe)["picks"]
	var slots := recipe.slots()
	for key in Smithy.line_keys(recipe):
		var def: ItemDef = SmithRecipeDef.slot_sample(slots[int(key.substr(5))], items) if key.begins_with("slot:") else items.get_def(StringName(key))
		var have := (got.get(key, []) as Array).filter(func(u: int) -> bool: return meta.warehouse.get_item(u).is_prepped()).size()
		out.append({"key": key, "def": def, "need": Smithy.line_need(recipe, key), "have": have, "price": ItemValue.of(def) if def != null else 0})
	return out


## 「铁矿石 ×1（原价 24）、……」；一件不差 = 空
static func short_text(rows_: Array[Dictionary]) -> String:
	var parts: Array[String] = []
	for r in rows_:
		var n := int(r["need"]) - int(r["have"])
		if n > 0 and r["def"] != null:
			parts.append(UiText.t("prep.short_one") % [Names.of(r["def"]), n, int(r["price"]) * n])
	return UiText.t("tip.list_sep").join(parts)


## 留着的那件是留给哪张配方的成品（给玩家看的名字）
static func label_of(inst: ItemInstance) -> String:
	var path := ContentPaths.asset_file("smith_recipes", String(inst.prep_for()))
	var r := ResourceLoader.load(path) as SmithRecipeDef if ResourceLoader.exists(path) else null
	return Names.of(ContentPaths.load_asset("items", String(r.output)) as ItemDef) if r != null else ""
