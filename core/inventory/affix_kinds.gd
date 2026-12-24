## AFFIX-01 八条新词缀（docs/plans/2026-12-15-p05-p07-synergies.md 第二节）：联动五条、代价三条。
##
## 数值写在规则表里：`tiers` 按稀有度绿～金各一个（0 = 那一档没有），代价条另有 `price` 写要付多少。
## 全都只看开战前的摆法和这件自己，战斗中不再变。相邻 = 两件实际占的格四邻共边，斜着不算；对方要参战。
## 编译（[BuildLayers]、[BattleCompiler]）、负重（[ItemWeight]）、提示和加工页都读这里
class_name AffixKinds
extends RefCounted

const GRIP := &"grip"               # 护手：武器挨着盾 → 伤害
const ABREAST := &"abreast"         # 并肩：盾挨着另一面盾 → 格挡
const PHYSIC := &"physic"           # 药衬：甲挨着药 → 护甲
const COUNTER := &"counter"         # 配重：武器挨着金属零件 → 攻击少耗耐力
const SEAM := &"seam"               # 护缝：甲挨着另一只包里的甲或盾 → 护甲
const LADEN := &"laden"             # 坠铁：伤害，攻击多耗耐力
const BULKY := &"bulky"             # 笨重：格挡，更重
const THIN := &"thin"               # 薄内衬：耐力上限，护甲更少
const ALL: Array[StringName] = [GRIP, ABREAST, PHYSIC, COUNTER, SEAM, LADEN, BULKY, THIN]
const LINKED: Array[StringName] = [GRIP, ABREAST, PHYSIC, COUNTER, SEAM]

## 配重的值按百分之一点耐力存（词条的值都是整数）
const COST_UNIT := 100.0
## 配重减到最低还要耗几点
const COST_FLOOR := 1.0


#region 规则表
static func row_of(id: StringName, r: Dictionary) -> Dictionary:
	var row: Variant = (r.get("candidates", {}) as Dictionary).get(String(id), {})
	return row if row is Dictionary else {}


## 这一档给多少；[param rarity] 1～4（绿～金），别的档 0
static func tier_value(row: Dictionary, stat: StringName, rarity: int) -> int:
	return _at((row.get("tiers", {}) as Dictionary).get(String(stat), []), rarity)


## 代价条这一档要付多少（坠铁：耐力；笨重：重量；薄内衬：护甲）
static func price_of(id: StringName, def: ItemDef, r: Dictionary = ItemAffixes.rules()) -> int:
	return _at(row_of(id, r).get("price", []), def.rarity) if def != null else 0


static func _at(list: Variant, rarity: int) -> int:
	return int(list[rarity - 1]) if list is Array and rarity >= 1 and rarity <= (list as Array).size() else 0


## 这条为什么不能给这件；能给返回空串（诊断，不进玩家界面）
static func problem(id: StringName, row: Dictionary, def: ItemDef, stat: StringName) -> String:
	if tier_value(row, stat, def.rarity) <= 0:
		return "%s 这一档没有 %s 的数值" % [id, stat]
	match id:
		COUNTER:
			if attack_cost(def) <= COST_FLOOR:
				return "攻击耗耐不高于 %s，没得减" % COST_FLOOR
		LADEN:
			if attack_cost(def) <= 0.0:
				return "没有要付耐力的正常攻击"
		BULKY:
			if ItemWeight.of(def) <= 0:
				return "没有重量"
		THIN:
			if float(def.combat.base_stats.get(String(stat), 0)) <= _at(row.get("price", []), def.rarity):
				return "护甲不够扣"
	return ""
#endregion


#region 攻击耗耐
## 正常攻击 = 按时间自己出手、付耐力的那条规则；没有返回 null
static func attack_rule(rules: Array) -> AbilityRule:
	for raw in rules:
		var rule := raw as AbilityRule
		if rule != null and rule.trigger is OnSchedule and stamina_at(rule) >= 0:
			return rule
	return null


## 规则里付耐力的是第几笔；没有 -1
static func stamina_at(rule: AbilityRule) -> int:
	for i in rule.costs.size():
		var c := rule.costs[i] as ResourceCost
		if c != null and c.resource_key == BattleStats.RES_STAMINA and c.amount_stat == &"" and c.amount > 0.0:
			return i
	return -1


static func attack_cost(def: ItemDef) -> float:
	var rule := attack_rule(def.combat.rules) if def != null and def.combat != null else null
	return (rule.costs[stamina_at(rule)] as ResourceCost).amount if rule != null else 0.0


## 这件的词条让每次攻击多耗几点耐力（少耗为负）；没有 = 0
static func cost_shift(board: GridInventory, inst: ItemInstance, fighters: Array[int]) -> float:
	var out := 0.0
	for raw in MovedAffix.live(inst, board).get("rolls", []):
		var id := StringName(String((raw as Dictionary).get("id", "")))
		if id == LADEN:
			out += price_of(LADEN, inst.def)
		elif id == COUNTER and bool(link(board, inst.uid, id, fighters)["ok"]):
			out -= int(raw["value"]) / COST_UNIT
	return out


## 这件带不带改攻击耗耐的词条（提示要照编译后的规则写消耗）
static func moves_cost(inst: ItemInstance) -> bool:
	return (MovedAffix.live(inst).get("rolls", []) as Array).any(func(r: Variant) -> bool:
		return [COUNTER, LADEN].has(StringName(String((r as Dictionary).get("id", "")))))


## 把 [param shift] 加到正常攻击的耐力消耗上：只换那一条规则的副本，定义不碰
static func shift_cost(rules: Array[AbilityRule], shift: float) -> Array[AbilityRule]:
	var hit := attack_rule(rules)
	if shift == 0.0 or hit == null:
		return rules
	var out: Array[AbilityRule] = rules.duplicate()
	var rule := hit.duplicate(false) as AbilityRule
	var at := stamina_at(hit)
	rule.costs = hit.costs.duplicate()
	var cost := hit.costs[at].duplicate() as ResourceCost
	cost.amount = maxf(minf(COST_FLOOR, cost.amount), cost.amount + shift)
	rule.costs[at] = cost
	out[out.find(hit)] = rule
	return out
#endregion


#region 重量
## 【笨重】让这件重几
static func weight_add(inst: ItemInstance) -> int:
	for raw in MovedAffix.live(inst).get("rolls", []):
		if String((raw as Dictionary).get("id", "")) == String(BULKY):
			return price_of(BULKY, inst.def)
	return 0
#endregion


#region 相邻
## 四邻共边的参战件，按行、列、编号排（同一件只出现一次）
static func neighbours(board: GridInventory, uid: int, fighters: Array[int]) -> Array[ItemInstance]:
	var inst := board.get_item(uid)
	var seen := {}
	for local in inst.cells():
		for d in EarthHeaven.DIRS:
			var other := board.cell_uid(inst.origin + local + d)
			if other != GridInventory.EMPTY_UID and other != uid and fighters.has(other):
				seen[other] = true
	var out: Array[ItemInstance] = []
	for other in seen:
		out.append(board.get_item(other))
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return Vector3i(a.origin.y, a.origin.x, a.uid) < Vector3i(b.origin.y, b.origin.x, b.uid))
	return out


## 联动条现在成不成立：{ok, with 挨着的那一件的编号, why 差什么（`apart` 没挨着 / `loose` 自己不整个在一只包里 / `same` 挨着的在同一只包里 / `straddle` 挨着的不整个在一只包里）}
static func link(board: GridInventory, uid: int, id: StringName, fighters: Array[int]) -> Dictionary:
	var home := board.bag_of(uid)
	if id == SEAM and home == GridInventory.EMPTY_UID:
		return {"ok": false, "with": GridInventory.EMPTY_UID, "why": "loose"}
	var miss := {"ok": false, "with": GridInventory.EMPTY_UID, "why": "apart"}
	for other in neighbours(board, uid, fighters):
		if not _fits(id, other.def):
			continue
		if id != SEAM:
			return {"ok": true, "with": other.uid, "why": ""}
		var there := board.bag_of(other.uid)
		if there != GridInventory.EMPTY_UID and there != home:
			return {"ok": true, "with": other.uid, "why": ""}
		if miss["why"] == "apart":
			miss = {"ok": false, "with": other.uid, "why": "same" if there == home else "straddle"}
	return miss


## 这件东西能不能让 [param id] 成立
static func _fits(id: StringName, def: ItemDef) -> bool:
	match id:
		GRIP, ABREAST:
			return def.tags.has(&"shield")
		PHYSIC:
			return def.tags.has(&"remedy")
		COUNTER:
			return def.material == "metal" and def.tags.has(&"component") and not def.tags.has(&"weapon")
		SEAM:
			return def.tags.has(&"armor") or def.tags.has(&"shield")
	return false
#endregion


#region 编译
## 把 [param id] 加到这件的属性上（攻击耗耐另走 [method cost_shift]，重量另走 [method weight_add]）
static func apply(board: GridInventory, inst: ItemInstance, id: StringName, value: int, key: StringName, fighters: Array[int], into: StatSet) -> void:
	if LINKED.has(id) and not bool(link(board, inst.uid, id, fighters)["ok"]):
		return
	match id:
		GRIP, ABREAST, PHYSIC, SEAM, LADEN, BULKY:
			StatModifier.make(key, StatModifier.Mode.ADD, value).apply_to(into, 1)
		THIN:
			StatModifier.make(BattleStats.MAX_STAMINA, StatModifier.Mode.ADD, value).apply_to(into, 1)
			StatModifier.make(key, StatModifier.Mode.ADD, -price_of(THIN, inst.def)).apply_to(into, 1)
#endregion


#region 成文
## 一条的效果：「护手：伤害 +2」。[param word] 是主属性的名字
static func text(id: StringName, def: ItemDef, value: int, word: String, r: Dictionary = ItemAffixes.rules()) -> String:
	var key := "affix.%s" % id
	match id:
		COUNTER:
			return UiText.t(key) % TextTemplate.num(value / COST_UNIT)
		LADEN, BULKY:
			return UiText.t(key) % [word, value, price_of(id, def, r)]
		THIN:
			return UiText.t(key) % [Glossary.stat_name(BattleStats.MAX_STAMINA), value, word, price_of(id, def, r)]
	return UiText.t(key) % [word, value]


## 要什么条件；代价条没有条件，返回空串
static func need(id: StringName) -> String:
	return UiText.t("affix.%s_need" % id) if LINKED.has(id) else ""


## 不成立时差什么
static func why(board: GridInventory, id: StringName, got: Dictionary) -> String:
	if bool(got["ok"]):
		return ""
	match String(got["why"]):
		"loose":
			return UiText.t("affix.why_loose")
		"same", "straddle":
			return UiText.t("affix.why_%s" % got["why"]) % Names.of_item(board.get_item(int(got["with"])))
	return need(id)
#endregion
