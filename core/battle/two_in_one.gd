## FUSE-01：两件合一的几件里要看摆法的部分（设计稿 docs/plans/2026-12-24-two-become-one.md）。
##
## - 锚盾：背包里最重的一件（可以是它自己）每重 [constant ANCHOR_STEP]，格挡 +1，最多 +[constant ANCHOR_MOST]
## - 挂浆刀：贴得最长的那瓶药剂，每命中几下替它起一次作用（[SipRemedy]）
##
## 左右手在 [Gloves]，对镜在 [RuleBreakers]，踩水靴在 [Boots]，灯钩写在摆法条件里（[PlacementBonus]），报时锤和沙漏刃全写在道具的规则里
class_name TwoInOne
extends RefCounted

const ANCHOR := &"anchor_shield"
const SAP := &"sap_blade"

## [member CombatantSpec.breakers] 的键：{挂浆刀 uid: 药剂 uid}
const SIP := "sip"

const ANCHOR_STEP := 8
const ANCHOR_MOST := 4


## 背包里最重的那一件（包不算，一样重取先放的）；空背包 = null
static func heaviest(board: GridInventory) -> ItemInstance:
	var best: ItemInstance = null
	var most := -1
	for it: ItemInstance in board.items():
		if it.def == null or it.def.is_bag:
			continue
		var w := ItemWeight.of_in(it, board)
		if w > most:
			best = it
			most = w
	return best


## 锚盾现在多几点格挡
static func anchor_block(board: GridInventory) -> int:
	var it := heaviest(board)
	@warning_ignore("integer_division")
	return mini(ANCHOR_MOST, ItemWeight.of_in(it, board) / ANCHOR_STEP) if it != null else 0


## 挂浆刀挨着的那瓶；没有 = null
static func remedy_of(board: GridInventory, blade: ItemInstance) -> ItemInstance:
	return Gloves.closest(board, blade, func(it: ItemInstance) -> bool: return it.def.has_tag(&"remedy") and it.def.combat != null)


static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	if board == null:
		return
	var sips := {}
	for item in spec.items:
		if item.def_id == ANCHOR:
			StatModifier.make(BattleStats.BLOCK, StatModifier.Mode.ADD, float(anchor_block(board))).apply_to(item.stats, 1)
		elif item.def_id == SAP:
			var it := remedy_of(board, board.get_item(item.source_uid))
			if it != null and spec.item_of(it.uid) != null:
				sips[item.source_uid] = it.uid
	if not sips.is_empty():
		spec.breakers[SIP] = sips


## 悬浮窗：规则一行；摆在背包里时再写现在是多少、挨着哪瓶
static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if inst == null or inst.def == null or not inst.def.id in [ANCHOR, SAP]:
		return out
	var grid := board as GridInventory
	var placed := grid != null and grid.requires_bag and grid.has_item(inst.uid)
	if inst.def.id == ANCHOR:
		out.append(UiText.t("tip.anchor_shield") % [ANCHOR_STEP, ANCHOR_MOST])
		if placed:
			out.append("[color=@grant]%s[/color]" % (UiText.t("tip.anchor_now") % [Names.of_item(heaviest(grid)), anchor_block(grid)]))
	elif placed:
		var it := remedy_of(grid, inst)
		out.append("[color=@grant]%s[/color]" % (UiText.t("tip.breaker_now") % Names.of_item(it)) if it != null
			else "[color=@dim]%s[/color]" % UiText.t("tip.sap_idle"))
	return out
