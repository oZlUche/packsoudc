## LINE-01 流水线在一件东西身上留下的改动（docs/plans/2026-12-24-abandoned-line.md）：染过的换了颜色、轻一重；冲过孔的伤害少一点、出手快一点。
## 只记在这一件的 `state` 里，跟着它回营、进存档；定义不动
class_name LineMarks
extends RefCounted

const DYE := "line_dye"     # {"hue": 哪一种颜色, "n": 染过几次}
const PUNCH := "line_punch"
const PUNCH_DAMAGE := -5
const PUNCH_HASTE := 8
const HUES: Array[Color] = [Color("e88f7d"), Color("e9c25f"), Color("8fcf8a"), Color("7fb6ea"), Color("c39be6")]
## 染过一回减多少重；再怎么染也不低于这么重
const DYE_WEIGHT := 1
const MIN_WEIGHT := 1
const GEAR: Array[StringName] = [&"weapon", &"shield", &"armor", &"trinket"]


static func is_gear(def: ItemDef) -> bool:
	return def != null and not def.is_bag and not def.has_tag(&"material") and GEAR.any(def.has_tag)


static func dyed(inst: ItemInstance) -> bool:
	return inst != null and inst.state.get(DYE) is Dictionary


static func punched(inst: ItemInstance) -> bool:
	return inst != null and bool(inst.state.get(PUNCH, false))


## 图上乘的颜色；没染过是白
static func tint(inst: ItemInstance) -> Color:
	return HUES[posmod(int(inst.state[DYE].get("hue", 0)), HUES.size())] if dyed(inst) else Color.WHITE


## 染成 [param hue]；本来就是这个颜色的换成下一种
static func dye(inst: ItemInstance, hue: int) -> void:
	var was: Dictionary = inst.state.get(DYE, {})
	var next := posmod(hue, HUES.size())
	if not was.is_empty() and int(was["hue"]) == next:
		next = (next + 1) % HUES.size()
	inst.state[DYE] = {"hue": next, "n": int(was.get("n", 0)) + 1}


static func can_punch(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.has_tag(&"weapon") and not punched(inst)


static func punch(inst: ItemInstance) -> void:
	inst.state[PUNCH] = true


## 原来重 [param w] 的这一件，染过以后多重
static func weigh(inst: ItemInstance, w: int) -> int:
	return maxi(mini(w, MIN_WEIGHT), w - DYE_WEIGHT * int(inst.state[DYE].get("n", 1))) if dyed(inst) else w


static func apply(board: GridInventory, fighters: Array[int], stats: Dictionary) -> void:
	for uid in fighters:
		if punched(board.get_item(uid)):
			StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, PUNCH_DAMAGE).apply_to(stats[uid], 1)
			StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, PUNCH_HASTE).apply_to(stats[uid], 1)


## 说明里的几行：[[图标, 字]]
static func tip_rows(inst: ItemInstance) -> Array:
	var out := []
	if dyed(inst):
		out.append(["weight", UiText.t("line.tip_dye") % (DYE_WEIGHT * int(inst.state[DYE].get("n", 1)))])
	if punched(inst):
		out.append(["punch", UiText.t("line.tip_punch") % [PUNCH_DAMAGE, PUNCH_HASTE]])
	return out


## 读档：数还原成整数，读不懂的拿掉
static func normalize(inst: ItemInstance) -> void:
	if inst.state.has(DYE):
		var d: Variant = inst.state[DYE]
		if d is Dictionary and d.has("hue"):
			inst.state[DYE] = {"hue": int(d["hue"]), "n": maxi(1, int(d.get("n", 1)))}
		else:
			inst.state.erase(DYE)
