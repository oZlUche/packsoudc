## UNIQUE-01：四件打破规则的装备（设计稿 docs/plans/2026-12-23-rule-breakers.md）。每件只打破一条，同名多带一件没有第二份效果。
##
## - 断弦：贴着它的武器自主出手而耐力不足，差的部分改扣生命（[ResourceCost]）
## - 搭桥镜：贴着它的道具彼此都算相邻（[method BattleCompiler._lit_neighbors]）
## - 空心环：正中那一格里的道具，每次发动结算两次（[method RuleEngine._settle]）
## - 逆秤：超重不减耐力回复；开战负重每超出额定 10%，自己的直接伤害 +3%（[DamageResolver]）
##
## 摆法在编译那一刻读成 [member CombatantSpec.breakers]，战斗里不回看背包
class_name RuleBreakers
extends RefCounted

const STRING := &"snapped_string"
const MIRROR := &"bridge_mirror"
const RING := &"hollow_ring"
const SCALE := &"false_scale"
const IDS: Array[StringName] = [STRING, MIRROR, RING, SCALE]

## [member CombatantSpec.breakers] 的键
const SNAPPED := "snapped"     # {武器 uid: true}
const HOLLOW := "hollow"       # 环心那件的 uid
const HEAVY := "heavy_pct"     # 直接伤害加百分之几

const HEAVY_STEP_PCT := 3
const RING_CENTER := Vector2i(1, 1)
## 授勋位、伙伴格是指定的位置，搭桥镜不替它们搭桥
const FIXED_SEATS: Array[StringName] = [&"legion_phalera"]
const DIRS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


#region 摆法
## 棋盘上起作用的那一件（同名取 uid 最小的）；不参战、当展品摆着的不算
static func active(board: GridInventory, id: StringName) -> ItemInstance:
	var best: ItemInstance = null
	if board == null:
		return best
	for it: ItemInstance in board.items():
		if it.def == null or it.def.id != id or it.is_benched() or Showcase.shown(board, it):
			continue
		if best == null or it.uid < best.uid:
			best = it
	return best


## 和 [param inst] 有边相贴的道具 uid，升序（包不算）
static func touching(board: GridInventory, inst: ItemInstance) -> Array[int]:
	return _around(board, _cells_of(inst.def, inst.rotation, inst.origin), inst.uid) if inst != null else ([] as Array[int])


static func _cells_of(def: ItemDef, rot: int, origin: Vector2i) -> Dictionary:
	var out := {}
	for c in def.cells_rotated(rot):
		out[origin + c] = true
	return out


static func _around(board: GridInventory, mine: Dictionary, self_uid: int) -> Array[int]:
	var out: Array[int] = []
	for c: Vector2i in mine:
		for d in DIRS:
			var uid := board.cell_uid(c + d) if not mine.has(c + d) else GridInventory.EMPTY_UID
			if uid != GridInventory.EMPTY_UID and uid != self_uid and not out.has(uid):
				out.append(uid)
	out.sort()
	return out


## 因为搭桥镜而和 [param uid] 算相邻的道具；它没贴着镜子就是空。镜子自己不传
static func peers(board: GridInventory, uid: int) -> Array[int]:
	var mirror := active(board, MIRROR)
	if mirror == null or mirror.uid == uid:
		return [] as Array[int]
	var group := touching(board, mirror)
	if not group.has(uid):
		return [] as Array[int]
	group.erase(uid)
	return group


## 这组标记格是不是「相邻」：把道具的每个邻格都标上才算；只标几格的是指定方向，照旧要真的占住
static func is_all_round(def: ItemDef, rot: int, marker_cells: Array[Vector2i]) -> bool:
	if def == null or def.shape == null or marker_cells.is_empty() or FIXED_SEATS.has(def.id):
		return false
	var mine := _cells_of(def, rot, Vector2i.ZERO)
	var marked := {}
	for m in marker_cells:
		marked[def.shape.transform_point(m, rot)] = true
	for c: Vector2i in mine:
		for d in DIRS:
			if not mine.has(c + d) and not marked.has(c + d):
				return false
	return true


## 搭桥镜替 [param holder] 的这组标记格多连上的道具
static func bridged(board: GridInventory, holder: ItemInstance, marker_cells: Array[Vector2i]) -> Array[int]:
	if holder == null or holder.def == null or not is_all_round(holder.def, holder.rotation, marker_cells):
		return [] as Array[int]
	return peers(board, holder.uid)


## 界面高亮：搭桥镜新连上的 `[[给 / 收的一方 uid, 对方 uid, "grant" / "receive"]]`；本来就挨着的不列。
## [param held] 给了 = 正拿着这件往 [param origin] 放（还没落下）：拿着镜子看它会搭起哪些，拿着别的看镜子会替它连上哪些，手上那件记 -1
static func bridge_links(board: GridInventory, held: ItemDef = null, rot: int = 0, origin: Vector2i = Vector2i.ZERO) -> Array:
	var out: Array = []
	if board == null:
		return out
	var group: Array[int] = []
	if held != null and held.id == MIRROR and active(board, MIRROR) == null:
		group = _around(board, _cells_of(held, rot, origin), -1)
	else:
		var mirror := active(board, MIRROR)
		if mirror == null:
			return out
		group = touching(board, mirror)
		if held != null:
			var cells := _cells_of(held, rot, origin)
			if not _around(board, cells, -1).has(mirror.uid):
				return out
			group.append(-1)
	for a in group:
		var inst := board.get_item(a) if a != -1 else null
		var def := inst.def if inst != null else held
		var prof := GrowthProfile.adjacency_of(inst) if inst != null else held.adjacency
		if prof == null:
			continue
		var near := touching(board, inst) if inst != null else _around(board, _cells_of(held, rot, origin), -1)
		var turn := inst.rotation if inst != null else rot
		for b in group:
			if a == b or near.has(b) or (held != null and held.id != MIRROR and a != -1 and b != -1):
				continue
			var other := board.get_item(b).def if b != -1 else held
			if prof.has_grant() and is_all_round(def, turn, prof.grant_cells) and prof.grant_accepts(other):
				out.append([a, b, "grant"])
			if prof.has_receive() and is_all_round(def, turn, prof.receive_cells) and AdjacencyProfile.accepts(prof.receive_filter, other):
				out.append([a, b, "receive"])
	return out


## 环心那件的 uid；空着、没有环 = 0
static func center_uid(board: GridInventory) -> int:
	var ring := active(board, RING)
	if ring == null:
		return 0
	var uid := board.cell_uid(ring.origin + RING_CENTER)
	return uid if uid != GridInventory.EMPTY_UID else 0


## 断弦管着的武器
static func strung(board: GridInventory) -> Array[int]:
	var cord := active(board, STRING)
	var out: Array[int] = []
	if cord == null:
		return out
	for uid in touching(board, cord) + peers(board, cord.uid):
		if not out.has(uid) and board.get_item(uid).def.has_tag(&"weapon"):
			out.append(uid)
	out.sort()
	return out
#endregion


#region 编译
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	if board == null:
		return
	var on := {}
	for uid in strung(board):
		if spec.item_of(uid) != null:
			on[uid] = true
	if not on.is_empty():
		spec.breakers[SNAPPED] = on
	var center := center_uid(board)
	if center != 0 and spec.item_of(center) != null:
		spec.breakers[HOLLOW] = center


## 逆秤：开战负重每超出额定 10%，直接伤害加几（%）
static func heavy_pct(weight: int, capacity: int) -> int:
	if capacity <= 0 or weight <= capacity:
		return 0
	return floori(float((weight - capacity) * 10) / float(capacity)) * HEAVY_STEP_PCT


## 逆秤：负重减益里去掉耐力回复那几条
static func keep_regen(mods: Array[StatModifier]) -> Array[StatModifier]:
	var out: Array[StatModifier] = []
	for m in mods:
		if m.stat != BattleStats.REGEN_STAMINA:
			out.append(m)
	return out
#endregion


#region 战斗
## 断弦管这一下吗：贴着它的武器自己到点出手
static func pays_in_blood(ctx: RuleContext) -> bool:
	return ctx.kind == RuleEngine.KIND_AUTO and ctx.runtime.buff == null \
		and (ctx.owner.breakers.get(SNAPPED, {}) as Dictionary).has(ctx.source_uid())


## 断弦：这一下的生命够不够付（连同这条规则自己写明要花的生命），付完至少剩一点
static func blood_enough(ctx: RuleContext, gap: int) -> bool:
	var own := 0
	for c in ctx.runtime.rule.effective_costs():
		if c is ResourceCost and (c as ResourceCost).resource_key == BattleStats.RES_HP:
			own += (c as ResourceCost).need(ctx)
	return ctx.owner.resources.current(BattleStats.RES_HP) > gap + own


static func note_blood(ctx: RuleContext, gap: int) -> void:
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": String(STRING), "uid": ctx.source_uid(), "fp": gap})


## 空心环：环心那件开战、到点、受触发的那一下要再结算一次吗
static func echoes(ctx: RuleContext) -> bool:
	var uid := int(ctx.owner.breakers.get(HOLLOW, 0))
	return uid != 0 and uid == ctx.source_uid() and ctx.runtime.buff == null and ctx.kind in [RuleEngine.KIND_AUTO, RuleEngine.KIND_CHAIN]


## 逆秤：开战写一行
static func opening(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var pct := int(owner.breakers.get(HEAVY, 0))
	if pct > 0:
		ctx.emit(BattleEvent.EFFECT_RESOLVED, owner.side, {"effect": String(SCALE), "percent": pct})
#endregion


#region 文字
## 战记一行；[param item] = 出手那件的名字
static func message(e: BattleEvent, item: String) -> String:
	match StringName(String(e.payload.get("effect", ""))):
		STRING:
			return UiText.t("log.snapped_string") % [item, maxi(1, roundi(StatMath.to_float(e.get_int(&"fp"))))]
		RING:
			return UiText.t("log.hollow_ring") % item
		SCALE:
			return UiText.t("log.false_scale") % e.get_int(&"percent")
	return ""


## 悬浮窗：规则一行；摆在棋盘上时再写现在管着谁，同名的第二件写明不起作用
static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if inst == null or inst.def == null or not IDS.has(inst.def.id):
		return out
	out.append(UiText.t("tip.%s" % inst.def.id))
	if inst.def.id == SCALE:
		out.append(UiText.t("tip.false_scale_heavy") % HEAVY_STEP_PCT)
	var grid := board as GridInventory
	if grid == null or not grid.requires_bag or not grid.has_item(inst.uid):
		return out
	var on := active(grid, inst.def.id)
	if on != inst:
		if on != null:
			out.append("[color=@dim]%s[/color]" % UiText.t("tip.breaker_spare"))
		return out
	var who: Array[int] = []
	match inst.def.id:
		STRING:
			who = strung(grid)
		RING:
			who = [center_uid(grid)] as Array[int]
		MIRROR:
			who = touching(grid, inst)
	var names: Array[String] = []
	for uid in who:
		if grid.has_item(uid):
			names.append(Names.of_item(grid.get_item(uid)))
	if not names.is_empty():
		out.append("[color=@grant]%s[/color]" % (UiText.t("tip.breaker_now") % UiText.t("tip.list_sep").join(names)))
	return out
#endregion
