## P05-3 标准制作（docs/collaboration/P05.md §2，Q42、Q43）：清单里开放的档，科技到了就能做；白绿不用先发现、不用真料首制，
## 蓝档还要在局里实际探索发现过这件（[method gate_why]）。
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

## P05-3c U2（Codex 答复）：自动配料不碰的东西 —— 锁住的、收藏的、危险确认类（独有、珍宝、信物、铸牌、封存、委托物、入场券）与手上委托要交的、
## 旧品质（D3：原倍率不转移，不能不提示就吃掉）、带永久词条的；玩家手挑另说（后置）
const HOLD_LOCKED := "locked"
const HOLD_FAVORITE := "favorite"
const HOLD_GUARDED := "guarded"
const HOLD_LEGACY := "legacy"
const HOLD_AFFIXED := "affixed"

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
	return gate_why(meta, items.get_def(recipe.output), String(row.get("gate", GATE_NONE)))


## P05-3 蓝档（Codex 执行单）：这一档放开的前提。discovered = 在局里实际探索发现过这个定义（[member MetaState.found_defs]；
## 图鉴、lore 都不算 —— 打造、摆进背包也会点亮）。extracted = 还要曾成功带出该定义：现在没有可靠的逐定义带出记录，按执行单「来源分不清就关」，一律关着
static func gate_why(meta: MetaState, out: ItemDef, gate: String) -> String:
	match gate:
		GATE_NONE, "":
			return ""
		GATE_DISCOVERED:
			return "" if meta.found_defs.has(String(out.id)) else UiText.t("craft.not_found")
		_:
			return UiText.t("craft.gate_closed")


## 报价（预览和提交共用，不滚随机、不改任何东西）。[param picks] 给了就按玩家挑的（键 → uid 数组），没给按价值最低补满。
## 返回 {why, mode, dust（键 → 件数）, picks（键 → uid 数组）, funds, dust_cost, full_real, roll（会不会送初始词条）, notice（说明一行）}
static func plan(meta: MetaState, recipe: SmithRecipeDef, mode: String, items: ItemDatabase, picks: Dictionary = {}) -> Dictionary:
	var out := {"why": "", "mode": mode, "dust": {}, "picks": {}, "funds": recipe.funds if recipe != null else 0, "dust_cost": 0,
		"full_real": false, "roll": false, "notice": "", "held": {}}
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
		var auto := auto_picks(meta, recipe, picks)     # 玩家点名的照用，其余自动补（同样不碰 held 的）
		chosen = auto["picks"]
		out["held"] = auto["held"]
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


## U2：这一件自动配料碰不碰：空串 = 能用；否则是 HOLD_* 之一
static func held_reason(meta: MetaState, inst: ItemInstance, hand_in: Dictionary = {}) -> String:
	if inst == null or inst.def == null:
		return HOLD_LOCKED
	if inst.is_locked_by_player():
		return HOLD_LOCKED
	if meta != null and meta.is_favorite(inst.def.id):
		return HOLD_FAVORITE
	if Alchemy.guarded(meta, inst, null, hand_in):
		return HOLD_GUARDED
	if inst.legacy_quality():
		return HOLD_LEGACY
	if inst.state.has(ItemAffixes.KEY):
		return HOLD_AFFIXED
	return ""


## U2：按价值最低自动配料（[param fixed] = 玩家点名的，照用、不重挑；[method Smithy.line_choices] 的顺序：价值、稀有度、uid 升序，同价稳定），跳过 [method held_reason] 不为空的。
## 门槛高的格先挑（同 [method Smithy.fill_picks]）。返回 {picks（键 → uid 数组）, held（原因 → 合格却没用的件数）}
static func auto_picks(meta: MetaState, recipe: SmithRecipeDef, fixed: Dictionary = {}) -> Dictionary:
	var out := {}
	var held := {}
	var used := {}
	for key in fixed:
		for u in fixed[key]:
			used[int(u)] = true
	var hand_in := Alchemy.hand_in_uids(meta)
	var order := Smithy.line_keys(recipe)
	var slots := recipe.slots() if recipe != null else [] as Array[Dictionary]
	order.sort_custom(func(a: String, b: String) -> bool:
		var ma := int(slots[int(a.substr(5))]["min"]) if a.begins_with("slot:") else 99
		var mb := int(slots[int(b.substr(5))]["min"]) if b.begins_with("slot:") else 99
		return ma > mb if ma != mb else a < b)
	var counted := {}
	for key in order:
		out[key] = (fixed.get(key, []) as Array).duplicate()
		var need := Smithy.line_need(recipe, key)
		for it in _choices(meta, recipe, key):
			if used.has(it.uid):
				continue
			var why := held_reason(meta, it, hand_in)
			if why != "":
				if not counted.has(it.uid):
					counted[it.uid] = true
					held[why] = int(held.get(why, 0)) + 1
				continue
			if (out[key] as Array).size() < need:
				(out[key] as Array).append(it.uid)
				used[it.uid] = true
	return {"picks": out, "held": held}


## 这一行合格的（锁住的也列，好记进 held），按 [method Smithy.line_choices] 同一顺序
static func _choices(meta: MetaState, recipe: SmithRecipeDef, key: String) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if meta == null or recipe == null:
		return out
	for inst in meta.warehouse.items():
		var it := inst as ItemInstance
		if it.is_locked_by_player():
			if not key.begins_with("slot:") and String(it.def.id) == key:
				out.append(it)
			continue
		if Smithy.line_fits(recipe, key, it):
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var va := ItemValue.of_instance(a)
		var vb := ItemValue.of_instance(b)
		if va != vb:
			return va < vb
		if a.def.rarity != b.def.rarity:
			return a.def.rarity < b.def.rarity
		return a.uid < b.uid)
	return out


## U2：报价说明后面跟的那一句「自动配料没用：锁住的 1 件、收藏的 2 件」；都没有给空串
static func held_text(held: Dictionary) -> String:
	var parts: Array[String] = []
	for k in [HOLD_LOCKED, HOLD_FAVORITE, HOLD_GUARDED, HOLD_LEGACY, HOLD_AFFIXED]:
		if int(held.get(k, 0)) > 0:
			parts.append(UiText.t("craft.held_" + k) % int(held[k]))
	return "" if parts.is_empty() else UiText.t("craft.held") % UiText.t("craft.held_sep").join(parts)


## U2 / U3：报价指纹 —— 会扣的每一件实物（uid）、每行尘补件数、工钱、尘、做法、送不送词条、能不能做。
## 提交时重读仓库报一次价，指纹和玩家看到的不一样就不提交，先刷新报价让玩家再看一眼
static func quote_key(p: Dictionary) -> String:
	var parts: Array[String] = [String(p.get("mode", "")), String(p.get("why", "")), str(int(p.get("funds", 0))), str(int(p.get("dust_cost", 0))),
		str(bool(p.get("roll", false)))]
	var picks: Dictionary = p.get("picks", {})
	var keys := picks.keys()
	keys.sort()
	for k in keys:
		var uids: Array = (picks[k] as Array).duplicate()
		uids.sort()
		parts.append("%s=%s" % [k, ",".join(uids.map(func(u: Variant) -> String: return str(int(u))))])
	var dust: Dictionary = p.get("dust", {})
	var dk := dust.keys()
	dk.sort()
	for k in dk:
		parts.append("%s~%d" % [k, int(dust[k])])
	return "|".join(parts)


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
