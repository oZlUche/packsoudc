## AREA-EVEN-01：小型区域离开前、隐藏区走完时，摆三件出来挑一件（设计稿 docs/plans/2026-12-24-one-ruler-for-maps.md 第三节）。
##
## 只给量下来偏少的那几处（[constant RARITY]）。三件是什么由种子定，状态是 [member RunState.side_pick]，跟着存档走，读档不重抽。
## 挑中的掉到地上归玩家；小型区域挑完这一件才回营地
class_name SidePick
extends RefCounted

const CHOICES := 3
## 哪里摆的 → 三件都是哪一档。没写的地方不摆
const RARITY := {
	&"old_well": 3, &"moving_day": 3, &"empty_market": 3,
	&"library": 3, &"loft": 3, &"cloud": 3, &"bunkhouse": 3, &"ice_road": 3, &"root_house": 2, &"rolling_hold": 3,
}


## 摆出来。这一局已经摆着一份没挑的就不再摆。返回摆了没有
static func offer(run: RunState, where: StringName) -> bool:
	if run == null or run.is_over() or not RARITY.has(where) or pending(run):
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:side_pick:%s" % [run.run_seed, where])
	var exclude: Array[StringName] = run.economy.shop_exclude_tags if run.economy != null else [] as Array[StringName]
	var pool := LanternRow.stockable(run.items, exclude, LanternRow.ANY, RARITY[where], RARITY[where])
	var ids: Array[String] = []
	while ids.size() < CHOICES and not pool.is_empty():
		ids.append(String((pool.pop_at(rng.randi_range(0, pool.size() - 1)) as ItemDef).id))
	if ids.is_empty():
		return false
	run.side_pick = {"where": String(where), "items": ids, "taken": ""}
	return true


## 摆着，还没挑
static func pending(run: RunState) -> bool:
	return run != null and not run.side_pick.is_empty() and String(run.side_pick.taken) == ""


## 挑第 [param i] 件，掉在脚下。挑不了返回 null
static func take(run: RunState, i: int) -> ItemInstance:
	if not pending(run) or i < 0 or i >= run.side_pick.items.size():
		return null
	run.side_pick.taken = run.side_pick.items[i]
	var inst := ItemInstance.create(run.items.get_def(StringName(run.side_pick.taken)))
	run.record_source(inst, "loot")
	run.note_found(inst)
	if not run.storage.insert(inst):
		run.leave_on_node(run.travel.current_id, [inst])     # 地上满了：压在这个点上，腾开了再捡
	return inst


## 要从小型区域回营地了：头一次问就摆出来。返回 true = 还有一件没挑，先别走
static func holds_home(run: RunState) -> bool:
	if run == null or not SideAreas.is_side(run.chapter):
		return false
	if run.side_pick.is_empty() and _earned(run):
		offer(run, run.chapter.id)
	return pending(run)


## 这一趟真去过了：旧井送上来过东西，搬家装够了半车，别处走动过就算
static func _earned(run: RunState) -> bool:
	if WellModule.of(run) != null:
		return not WellModule.of(run).sent.is_empty()
	if MovingModule.of(run) != null:
		return MovingModule.of(run).loaded_enough()
	return run.travel != null and run.travel.clock.total > 0


## 读回来的不合法就当没摆过
static func read(run: RunState, raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.get("where") is String or not raw.get("items") is Array or not raw.get("taken") is String:
		return {}
	var d := raw as Dictionary
	if not RARITY.has(StringName(d.where)) or d.items.is_empty() or d.items.size() > CHOICES or (d.taken != "" and d.taken not in d.items):
		return {}
	var ids: Array[String] = []
	for id in d.items:
		if not id is String or run.items.get_def(StringName(id)) == null or id in ids:
			return {}
		ids.append(id)
	return {"where": d.where, "items": ids, "taken": d.taken}
