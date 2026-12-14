## P05-3 标准制作（docs/collaboration/P05.md §2，Q42、Q43）：清单里开放的档，科技到了就能做，不用先发现、不用真料首制。
## 三种做法，各自报价、预览和提交共用 [method plan]，提交时重读仓库：
##   dust  尘制：每一行都用尘补，一件真料也不扣；产出标准版（没有随机词条），不记「真料打造过」
##   real  全真料：每一行都用仓库真料（玩家挑的或按价值最低补满）；有槽就从普通池送一次初始词条（不超上限、不出独占项）
##   mixed 混料：真料有几件用几件，缺的用尘补（只抵扣缺的）；不算全真料，不送词条；用了尘就不记「真料打造过」
## 原有铁匠铺「仅补缺料」那条路不动（[method Smithy.forge] 不带 standard），两边分开报价
class_name StandardCraft
extends RefCounted

const PATH := "res://data/authoring/balance/craft_rules.json"

const MODE_DUST := "dust"
const MODE_REAL := "real"
const MODE_MIXED := "mixed"
const MODES: Array[String] = [MODE_DUST, MODE_REAL, MODE_MIXED]

const GATE_NONE := "none"
const GATE_DISCOVERED := "discovered"
const GATE_EXTRACTED := "extracted"

static var _cached: Dictionary = {}


static func rules() -> Dictionary:
	if _cached.is_empty():
		_cached = load_rules(PATH)
	return _cached


static func set_rules_for_test(r: Dictionary) -> void:
	_cached = r


static func load_rules(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## 产物稀有度那一档的配置；没有 = 空表
static func tier_row(rarity: int, r: Dictionary = rules()) -> Dictionary:
	var tiers: Variant = r.get("tiers", {})
	if not (tiers is Dictionary):
		return {}
	var row: Variant = (tiers as Dictionary).get(str(rarity), {})
	return row if row is Dictionary else {}


## 这张配方在不在开放的档的白名单里
static func listed(recipe: SmithRecipeDef, items: ItemDatabase, r: Dictionary = rules()) -> bool:
	if recipe == null or items == null:
		return false
	var out := items.get_def(recipe.output)
	if out == null:
		return false
	var row := tier_row(out.rarity, r)
	return bool(row.get("on", false)) and (row.get("recipes", []) as Array).has(String(recipe.id))


## 这张能不能走标准制作：空串 = 能；否则给玩家看的理由（不在清单 / 这档没开 / 科技没到 / 铁匠铺级不够）
static func why_closed(meta: MetaState, recipe: SmithRecipeDef, items: ItemDatabase, r: Dictionary = rules()) -> String:
	if meta == null or recipe == null or items == null or items.get_def(recipe.output) == null:
		return UiText.t("smithy.no_recipe")
	var row := tier_row(items.get_def(recipe.output).rarity, r)
	if not (row.get("recipes", []) as Array).has(String(recipe.id)):
		return UiText.t("craft.not_listed")
	if not bool(row.get("on", false)):
		return UiText.t("craft.tier_off")
	if not Smithy.knows(meta, recipe):
		return Smithy.need_tech_text(recipe)
	if recipe.level > Smithy.level(meta):
		return UiText.t("smithy.need_level") % recipe.level
	return ""


## 报价（预览和提交共用，不滚随机、不改任何东西）。[param picks] 给了就按玩家挑的（键 → uid 数组），没给按价值最低补满。
## 返回 {why, mode, dust（键 → 件数）, picks（键 → uid 数组）, funds, dust_cost, full_real, roll（会不会送初始词条）, notice（说明一行）}
static func plan(meta: MetaState, recipe: SmithRecipeDef, mode: String, items: ItemDatabase, picks: Dictionary = {}) -> Dictionary:
	var out := {"why": "", "mode": mode, "dust": {}, "picks": {}, "funds": recipe.funds if recipe != null else 0, "dust_cost": 0,
		"full_real": false, "roll": false, "notice": ""}
	var closed := why_closed(meta, recipe, items)
	if closed != "":
		out["why"] = closed
		return out
	if not MODES.has(mode):
		out["why"] = UiText.t("craft.no_mode")
		return out
	var ar := Alchemy.load_rules()
	var dust := {}
	var chosen := {}
	var blocked: Array[String] = []
	if mode == MODE_DUST:
		for key in Smithy.line_keys(recipe):
			chosen[key] = []
			if Alchemy.line_cost(recipe, key, items, ar) < 0:
				blocked.append(_line_name(recipe, key, items))
			else:
				dust[key] = Smithy.line_need(recipe, key)
	else:
		chosen = Smithy.fill_picks(meta, recipe, picks)
		for key in Smithy.line_keys(recipe):
			var short := Smithy.line_need(recipe, key) - (chosen.get(key, []) as Array).size()
			if short <= 0:
				continue
			if mode == MODE_REAL:
				out["why"] = UiText.t("smithy.missing")
				return out
			if Alchemy.line_cost(recipe, key, items, ar) < 0:
				blocked.append(_line_name(recipe, key, items))
			else:
				dust[key] = short
	if not blocked.is_empty():
		out["why"] = UiText.t("craft.dust_blocked") % "、".join(blocked)
		return out
	out["dust"] = dust
	out["picks"] = chosen
	out["dust_cost"] = Alchemy.dust_cost(recipe, items, dust)
	out["full_real"] = dust.is_empty()
	var why := Smithy.can_forge(meta, recipe, items, dust, true)
	if why == "" and not Smithy.picks_ok(meta, recipe, chosen, dust):
		why = UiText.t("smithy.missing")
	out["why"] = why
	var def := items.get_def(recipe.output)
	if mode == MODE_DUST:
		out["notice"] = UiText.t("craft.dust_std")
	elif not bool(out["full_real"]):
		out["notice"] = UiText.t("craft.mixed")
	else:
		var excl := ItemAffixes.exclusion_for(def, ItemAffixes.SRC_REAL)
		if excl != "":
			out["notice"] = UiText.t("craft.no_roll") % excl
		elif ItemAffixes.initial_span(def, ItemAffixes.SRC_REAL).y <= 0:
			out["notice"] = UiText.t("craft.no_slot")
		else:
			out["roll"] = true
			out["notice"] = UiText.t("craft.real_roll")
	return out


## 提交：重读仓库再报一次价，不能做就什么也不动、返回 null。能做：扣料、扣钱、扣尘、产物进仓库（新品质），
## 全真料且有槽送一次初始词条（随机按 [member MetaState.craft_ops] 派生），提交次数 +1
static func craft(meta: MetaState, recipe: SmithRecipeDef, mode: String, items: ItemDatabase, picks: Dictionary = {}) -> ItemInstance:
	var p := plan(meta, recipe, mode, items, picks)
	if String(p["why"]) != "":
		return null
	var made := Smithy.forge(meta, recipe, items, p["dust"], p["picks"], true)
	if made == null:
		return null
	var op := meta.craft_ops + 1
	meta.craft_ops = op
	if bool(p["roll"]):
		var got := ItemAffixes.roll(made.def, seed_of(op), ItemAffixes.SRC_REAL, items)
		if not got.is_empty():
			made.state[ItemAffixes.KEY] = got
	meta.changed.emit()
	return made


## 第 [param op] 次标准制作的初始词条种子（只看提交次数：预览、排序、切语言都不推进它）
static func seed_of(op: int) -> int:
	return ItemAffixes.seed_of(0, ItemAffixes.SRC_REAL, 0, op, 0)


static func _line_name(recipe: SmithRecipeDef, key: String, items: ItemDatabase) -> String:
	if key.begins_with("slot:"):
		var slots := recipe.slots()
		var i := int(key.substr(5))
		return String(slots[i]["material"]) if i >= 0 and i < slots.size() else key
	var d := items.get_def(StringName(key))
	return Names.of(d) if d != null else key
