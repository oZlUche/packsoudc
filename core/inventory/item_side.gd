## 指着一边的道具（作者 2026-12-24）：不写死屏幕的上方或下方，每件有一个没转时的朝向，转了道具跟着转。
## 纸符朝下，瓶罐、矿灯、手炉、倒着点的灯、灯钩、军功牌的授勋位、空白铭牌朝上。各处只问这里「它指着哪几格」，不自己算方向
class_name ItemSide
extends RefCounted

## 军功牌的号写在这里：背包这一层不认识一局里的类（core/run），和 marcus_award.gd 的 PHALERA 是同一件
const UP_IDS: Array[StringName] = [Cursed.LAMP, &"legion_phalera", RuleBreakers.BLANK]
const UP_PLACES: Array[String] = [PlacementBonus.ABOVE_CLEAR, PlacementBonus.EACH_ABOVE]


## 没转时朝哪边；不指着哪边的 = ZERO
static func base(def: ItemDef) -> Vector2i:
	if def == null or def.shape == null:
		return Vector2i.ZERO
	if Charms.is_charm(def):
		return Vector2i.DOWN
	if def.needs_clear_above or def.needs_fuel_above or UP_IDS.has(def.id) or FlaskToss.follows(def) \
			or def.placement_bonuses.any(func(p: PlacementBonus) -> bool: return p != null and UP_PLACES.has(p.when)):
		return Vector2i.UP
	return Vector2i.ZERO


## 转到 [param rot] 时朝哪边（顺时针，和 [method ItemShape.cells_rotated] 同一套）
static func way(def: ItemDef, rot: int) -> Vector2i:
	var d := base(def)
	for i in posmod(rot, 4):
		d = Vector2i(-d.y, d.x)
	return d


## 指着的那几格（相对原点）：顺着朝向的每一行（列）最靠前那格的前一格，从上到下、从左到右
static func cells(def: ItemDef, rot: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var d := way(def, rot)
	if d == Vector2i.ZERO:
		return out
	var front := {}     # 第几行（列） → 最靠前那格
	for c in def.cells_rotated(rot):
		var lane := c.x if d.x == 0 else c.y
		if not front.has(lane) or (c.x - front[lane].x) * d.x + (c.y - front[lane].y) * d.y > 0:
			front[lane] = c
	var lanes := front.keys()
	lanes.sort()
	for lane: int in lanes:
		out.append(front[lane] + d)
	return out


## 摆在棋盘上的 [param inst] 指着的那几格（棋盘坐标，可能在棋盘外）
static func of(inst: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in cells(inst.def, inst.rotation):
		out.append(inst.origin + c)
	return out


## 方块转了占格不变，躺在地上看不出转过：从地上拿起来回到没转的朝向
static func resets_on_ground(def: ItemDef) -> bool:
	return base(def) != Vector2i.ZERO and def.shape.distinct_rotation_count() == 1
