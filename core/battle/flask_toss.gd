## FLASK-01 瓶罐（docs/plans/2026-12-24-shields-and-flasks.md 第二节）：自己不出手，指着的那件武器第一次出手时跟着扔出去。
##
## 效果都写在道具自己的规则里（[OnItemFired] 的 ABOVE 来源 + 每场一次），这里只放共用的三件事：
## 指着谁、没起作用时写一笔、战记和提示上的句子。
## 没转时朝上，跟着道具转（[ItemSide]），别的三边都不算。
class_name FlaskToss
extends RefCounted

const EFFECT := "flask"
const VOID_STATUS := "void_status"     # 对手免疫这个状态
const VOID_ARMOR := "void_armor"       # 对手没有护甲
const STRIP := "strip"                 # 打掉了多少护甲


## 这种东西是不是跟着指着的那件出手的
static func follows(def: ItemDef) -> bool:
	return def != null and def.combat != null and listens(def.combat.rules)


static func listens(rules: Array[AbilityRule]) -> bool:
	return rules.any(func(r: AbilityRule) -> bool: return r != null and r.trigger is OnItemFired and (r.trigger as OnItemFired).source == OnItemFired.Source.ABOVE)


## 指着的道具 uid，不重复
static func above(board: GridInventory, inst: ItemInstance) -> Array[int]:
	var out: Array[int] = []
	if board == null or inst == null or inst.def == null or not board.has_item(inst.uid):
		return out
	for c in ItemSide.of(inst):
		var uid := board.cell_uid(c)
		if uid != GridInventory.EMPTY_UID and uid != inst.uid and not out.has(uid):
			out.append(uid)
	return out


## 编译时记下每只瓶罐听谁：指着的那件这一场真的参战才算
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	for item in spec.items:
		if listens(item.rules):
			item.above = above(board, board.get_item(item.source_uid)).filter(func(uid: int) -> bool: return spec.item_of(uid) != null)


static func note(ctx: RuleContext, phase: String, more: Dictionary = {}) -> void:
	var row := {"effect": EFFECT, "phase": phase, "uid": ctx.source_uid()}
	row.merge(more)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, row)


## 战记一行：[param item] = 那只瓶罐，[param foe] = 对手，[param buff] = 没生效的那个状态
static func message(e: BattleEvent, item: String, foe: String, buff: String) -> String:
	match String(e.payload.get("phase", "")):
		VOID_STATUS:
			return UiText.t("log.flask_void") % [item, foe, buff]
		VOID_ARMOR:
			return UiText.t("log.flask_no_armor") % [item, foe]
		STRIP:
			return UiText.t("log.flask_strip") % [item, foe, str(StatMath.to_int(e.get_int(&"amount")))]
	return ""


## 回放里头顶飘的字；不用飘 = 空
static func popup(e: BattleEvent) -> String:
	return UiText.t("battle.flask_void") if String(e.payload.get("phase", "")) in [VOID_STATUS, VOID_ARMOR] else ""


## 悬浮窗：摆在棋盘上时写现在跟着谁
static func tip_line(inst: ItemInstance, board: GridInventory) -> String:
	if inst == null or not follows(inst.def) or board == null or not board.has_item(inst.uid):
		return ""
	for uid in above(board, inst):
		var it := board.get_item(uid)
		if it != null and it.def != null and it.def.has_tag(&"weapon") and not it.is_benched():
			return "[color=@grant]%s[/color]" % (UiText.t("tip.flask_with") % Names.of_item(it))
	return "[color=@dim]%s[/color]" % UiText.t("tip.flask_idle")
