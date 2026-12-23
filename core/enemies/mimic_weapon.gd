## 仿剑客学武器（ELITE-01，设计稿 docs/plans/2026-12-23-elites-and-matriarch.md「三名精英」）。
##
## 学玩家棋盘上最左上的那把武器：先取最靠上的，同一行取最靠左的。只学底子 —— 那把武器的冷却和 [constant DAMAGE_PCT]% 基础伤害，
## 写在它自己的长剑上；词条、附魔、邻接和武器自己的特效都不学。玩家没有武器，长剑就照原样。
##
## 学到什么记在**这一场的内容副本**里（长剑那一条的 [constant KEY] = 学来的道具 id）：战前提示、开战、回放都照同一份副本重建，
## 节点上的原内容不动，所以打赢后掉的还是它自己的长剑，玩家那把也没碰过。
class_name MimicWeapon
extends RefCounted

const ENEMY := &"mimic_duelist"
const OWN := &"longsword"
const WEAPON := &"weapon"
const KEY := "learned"
const DAMAGE_PCT := 80


## 会被学走的那把（没有武器 = null）。包、换下来的、展示柜里的、信仰不合而整件不参战的都不算
static func target_of(board: GridInventory, faith: StringName = &"") -> ItemInstance:
	var best: ItemInstance = null
	var at := Vector2i.ZERO
	for raw in (board.items() if board != null else []):
		var item := raw as ItemInstance
		if item.def == null or not item.def.has_tag(WEAPON) or cooldown_of(item.def) <= 0.0 or not _fights(board, item, faith):
			continue
		for c in item.cells():
			var p := item.origin + c
			if best == null or p.y < at.y or (p.y == at.y and p.x < at.x):
				best = item
				at = p
	return best


static func _fights(board: GridInventory, item: ItemInstance, faith: StringName) -> bool:
	if board.acts_as_bag(item.def) or item.is_benched() or Showcase.shown(board, item):
		return false
	return not FaithState.is_inert(item.def, faith) or FaithState.keeps_combat_when_dormant(item.def)


## 这一场的内容：仿剑客返回写着学到什么的副本，别的敌人原样返回
static func learn(content: Dictionary, board: GridInventory, faith: StringName = &"") -> Dictionary:
	if String(content.get("enemy", "")) != String(ENEMY):
		return content
	var out := content.duplicate(true)
	var target := target_of(board, faith)
	for raw in out.get("items", []):
		var entry := raw as Dictionary
		if String(entry.get("id", "")) == String(OWN):
			entry.erase(KEY)
			if target != null:
				entry[KEY] = String(target.def.id)
				entry.erase(ItemInstance.QUALITY_KEY)     # 品质是它给自己那把剑打的，学来的只有底子
			break
	return out


## 棋盘上该摆的定义：条目写了学到什么就换成仿制的那把，没写原样
static func def_of(own: ItemDef, entry: Dictionary, items: ItemDatabase) -> ItemDef:
	var source := items.get_def(StringName(String(entry.get(KEY, "")))) if entry.has(KEY) else null
	if source == null or own.combat == null or source.combat == null:
		return own
	var out := own.duplicate() as ItemDef
	out.display_name = "仿" + source.display_name
	out.display_names = {"en": "Copied " + String(source.display_names.get("en", source.display_name))}
	out.combat = own.combat.duplicate() as CombatProfile
	out.combat.base_stats = own.combat.base_stats.duplicate()
	out.combat.base_stats["damage"] = damage_of(source)
	out.combat.base_stats["cooldown"] = cooldown_of(source)
	return out


static func damage_of(source: ItemDef) -> float:
	return floorf(_stat(source, "damage") * DAMAGE_PCT / 100.0)


## 那把武器自己的冷却（秒）；不靠冷却出手的 = 0，学不了
static func cooldown_of(source: ItemDef) -> float:
	if source.combat == null:
		return 0.0
	var written := _stat(source, "cooldown")
	if written > 0.0:
		return written
	for rule in source.combat.rules:
		var cadence := rule.cadence as CooldownCadence
		if cadence != null and rule.trigger is OnSchedule:
			return cadence.seconds
	return 0.0


static func _stat(def: ItemDef, key: String) -> float:
	return float(def.combat.base_stats.get(key, def.combat.base_stats.get(StringName(key), 0.0)))


## 这份内容学到的那把（没学到 / 不是仿剑客 = null）
static func learned_in(content: Dictionary, items: ItemDatabase) -> ItemDef:
	for raw in content.get("items", []):
		if (raw as Dictionary).has(KEY):
			return items.get_def(StringName(String((raw as Dictionary)[KEY])))
	return null


## 战前敌情那一行：会学哪一把、一下多少；没得学就说用自己的长剑（不是仿剑客 = 空）
static func intel(spec: CombatantSpec) -> String:
	if spec == null or not spec.mimic:
		return ""
	if spec.mimic_of == null:
		return UiText.t("mimic.intel_own")
	return UiText.t("mimic.intel") % [Names.of(spec.mimic_of), String.num(cooldown_of(spec.mimic_of), 2), int(damage_of(spec.mimic_of))]
