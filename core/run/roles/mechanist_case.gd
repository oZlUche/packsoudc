## 机关师的机关匣在一局里变大：扩格的两张牌、每 5 级一次的进化（活扣、伸缩架、双轨、续改）。
## 格子怎么扩在 [code]core/inventory/gear_expand.gd[/code]、[code]gear_buckle.gd[/code]、[code]gear_evolution.gd[/code]，这里管什么时候能扩、花掉哪一次选牌
class_name MechanistCase
extends RefCounted

const Roles := preload("res://core/run/role_rules.gd")
const Expand := preload("res://core/inventory/gear_expand.gd")
const Buckle := preload("res://core/inventory/gear_buckle.gd")
const Evolution := preload("res://core/inventory/gear_evolution.gd")

const CASE := &"gear_case"
## 扩主动区、扩从动区
const EXPANSIONS := [&"card_mechanist_expand_active", &"card_mechanist_expand_driven"]


static func box_of(run: RunState) -> ItemInstance:
	return Roles.bag(run, CASE)


#region 扩格
## 扩了会怎样（空 = 扩不了）；[param vertical] = 竖着扩
static func expansion_plan(run: RunState, cid: StringName, vertical: bool) -> Dictionary:
	if cid not in EXPANSIONS or run == null or run.board == null or run.storage == null:
		return {}
	var box := box_of(run)
	if box == null:
		return {}
	var plan := Expand.plan(run.board, box, cid == EXPANSIONS[1], vertical)
	return plan if not plan.is_empty() and run.storage.room_for(plan.drops.size()) else {}


## [param direction]：0 横、1 竖、−1 先横后竖
static func expand(run: RunState, cid: StringName, direction: int) -> bool:
	var vertical := direction == 1 or (direction == -1 and expansion_plan(run, cid, false).is_empty())
	return not expansion_plan(run, cid, vertical).is_empty() \
		and Expand.commit(run.board, run.storage, box_of(run), cid == EXPANSIONS[1], vertical)
#endregion


#region 进化
## 进化过几次
static func stage(run: RunState) -> int:
	return Evolution.taken(box_of(run))


## 眼前这一次普通选牌能不能拿去进化
static func can_evolve(level: LevelModule) -> bool:
	var run := level.run_state()
	if level.paused or run == null or run.character_id != &"mechanist" or run.board == null:
		return false
	var cur := level.current_pick()
	if cur.is_empty() or cur.qual or cur.has("seed") or cur.has("convert"):
		return false
	var box := box_of(run)
	return box != null and (Buckle.available(box, int(cur.level)) or (
		Evolution.taken(box) > 0 and int(cur.level) >= 5 * (Evolution.taken(box) + 1)))


static func evolution_plan(level: LevelModule, choice: int) -> Dictionary:
	var run := level.run_state()
	if not can_evolve(level) or stage(run) == 0:
		return {}
	return Evolution.plan(run.board, box_of(run), int(level.current_pick().level), choice)


static func evolve(level: LevelModule, choice: int) -> bool:
	if not can_evolve(level):
		return false
	var run := level.run_state()
	var box := box_of(run)
	var step: GDScript = Evolution if stage(run) > 0 else Buckle
	if not step.commit(run.board, run.storage, box, int(level.current_pick().level), choice):
		return false
	if not box.state.has("gear_dims"):
		box.state["gear_dims"] = [1, 2, 2, 2]
	level.trade_pick(&"gear_buckle")
	return true
#endregion
