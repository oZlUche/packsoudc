## GARDENER-02 园丁的田地（docs/plans/2026-12-18-gardener.md「移栽」、2026-12-18-gardener-cards.md「林海」「丰收」「复种」）。
##
## 田地记在 `map.layout_meta[FIELDS]`（节点编号 → 一行），待栽的记在 [constant CARRY]，都跟着这张图走、换图就没了。
## 一行：`crop` 种着什么（空 = 收完了）、`left` 还差几步、`harvested` 这块地收过没有、`paid` 收获那一步付过了没有、
## `round` 第几轮、`tries` 这一轮搜过几次（派生随机数用，读档不重抽）
class_name GardenerField
extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")
const FIELDS := "gardener_fields"
const CARRY := "gardener_carry"
const PLANT_STEPS := 1
const GROW_STEPS := 3
const HARVEST_STEPS := 1
const BOUNTY_PCT := 25
## 林海：一份加几（%）
const WOODS_PCT := 2
const STAY := "stay"
const CARRY_ON := "carry"


static func _table(run: RunState, create := false) -> Dictionary:
	if run == null or run.map == null:
		return {}
	if create and not run.map.layout_meta.has(FIELDS):
		run.map.layout_meta[FIELDS] = {}
	return run.map.layout_meta.get(FIELDS, {})


## 这个点上种着的那一行（没种 = 空）
static func at(run: RunState, id: int) -> Dictionary:
	var f: Dictionary = _table(run).get(str(id), {})
	return f if String(f.get("crop", "")) != "" else {}


static func ripe(f: Dictionary) -> bool:
	return not f.is_empty() and int(f["left"]) <= 0


## 种着东西的点（升序）
static func planted(run: RunState) -> Array[int]:
	var out: Array[int] = []
	for k in _table(run):
		if not at(run, int(String(k))).is_empty():
			out.append(int(String(k)))
	out.sort()
	return out


static func pending(run: RunState) -> Array:
	return run.map.layout_meta.get(CARRY, []) if run != null and run.map != null else []


static func grow(run: RunState, n: int) -> void:
	for id in planted(run):
		var f := at(run, id)
		f["left"] = maxi(0, int(f["left"]) - n)


#region 移栽
## 脚下是不是已经结清的空白点
static func is_blank(run: RunState) -> bool:
	if run == null or run.map == null or run.travel == null or not StillLoft.settled(run) or run.in_hideout():
		return false
	var n := run.current_node()
	if n == null or not n.is_visited() or bool(n.content.get("revisit_event", false)) or not at(run, n.id).is_empty():
		return false
	if n.id in run.map.entry_ids or n.id in run.map.goal_ids or n.type in [&"core", &"extract", &"shop"]:
		return false
	if NodeEvents.effective_type(n) in [&"core", &"extract", &"shop"]:
		return false
	if CaravanStop.can_trade(run.events, n) or ChestPlacer.waiting(n) or _reserved(run).has(n.id):
		return false
	var altar := AltarModule.of(run)
	return altar == null or altar.node != n.id or altar.used.has(n.id)


## 剧情、机关留着的点
static func _reserved(run: RunState) -> Array:
	var out: Array = [run.hourglass_station_node, run.guardian_rack_node, run.clock_vent_node, run.magus_lamp_node, run.race.get("target", -1)]
	out.append_array(run.locked_store.get("sites", []))
	out.append_array(run.library.get("nodes", []))
	for place: Dictionary in [run.loft, run.ice_road, run.bunkhouse, run.cloud]:
		if not place.is_empty() and not bool(place.get("done", false)):
			out.append(int(place.get("node", -1)))
	return out


## 棋盘上能种的：完整作物、有主的种子
static func plantables(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if run == null or run.board == null:
		return out
	for it: ItemInstance in run.board.items():
		if crop_in(run, it) != &"" and not it.is_staked() and not it.is_pinned() and not it.is_locked_by_player():
			out.append(it)
	return out


## 种下去是什么（不能种 = 空）
static func crop_in(run: RunState, inst: ItemInstance) -> StringName:
	if GardenerSeeds.is_seed(inst):
		return GardenerSeeds.crop_of(inst)
	return inst.def.id if GardenerForage.is_crop(run.items, inst.def.id) else &""


static func can_plant(run: RunState) -> bool:
	return RoleRules.rank(run, "transplant") > 0 and is_blank(run)


## 种下 [param uid]：扣这一件、付一步（先推进旧的田和种子），再立新田；完整作物有【留种】给一份种子
static func plant(run: RunState, uid: int) -> bool:
	if not can_plant(run):
		return false
	var inst := run.board.get_item(uid)
	if inst == null or inst not in plantables(run):
		return false
	var crop := crop_in(run, inst)
	var whole := not GardenerSeeds.is_seed(inst)
	var id := run.travel.current_id
	run.board.remove(uid)
	run.refresh_encumbrance()
	run.wait_in_place(PLANT_STEPS, &"plant")
	if run.is_over():
		return true
	_sow(run, id, crop)
	if whole:
		GardenerSeeds.save_from(run, run.items.get_def(crop))
	return true


static func _sow(run: RunState, id: int, crop: StringName) -> void:
	var t := _table(run, true)
	var old: Dictionary = t.get(str(id), {})
	t[str(id)] = {"crop": String(crop), "left": GROW_STEPS, "harvested": bool(old.get("harvested", false)), "paid": false,
		"round": int(old.get("round", 0)) + 1, "tries": 0}
	GardenModule.of(run).changed()
#endregion


#region 收获
static func can_harvest(run: RunState) -> bool:
	return run != null and run.map != null and run.travel != null and StillLoft.settled(run) and not run.in_hideout() and ripe(at(run, run.travel.current_id))


## 这一次收获遇敌的概率（和普通搜索头一次一样）
static func risk(run: RunState) -> float:
	var n := run.current_node()
	if n.content.has("search_curve"):
		var curve: Array = n.content["search_curve"]
		return clampf(float(curve[0]), 0.0, 1.0) if not curve.is_empty() else 0.0
	return run.events.rules.search.encounter_chance(0) if run.events.rules != null and run.events.rules.search != null else 0.0


## 收获：付一步搜索，可能遇敌（遇敌这次没有收成，田还熟着）。被猎手打断时那一步算付过，回来接着收
static func harvest(run: RunState) -> bool:
	if not can_harvest(run):
		return false
	var n := run.current_node()
	var f := at(run, n.id)
	if not bool(f["paid"]):
		f["paid"] = true
		f["tries"] = int(f["tries"]) + 1
		run.wait_in_place(HARVEST_STEPS, &"search")
		if run.is_over() or not StillLoft.settled(run):
			return true
	f["paid"] = false
	run.events.searches_closed += 1
	run._tally_search(n)
	var tag := "garden:%d:%d" % [int(f["round"]), int(f["tries"])]
	if run.events._rng_for(n, tag).randf() < risk(run):
		var foe := run.events._enemy_for(n, &"search", run.events._rng_for(n, tag + ":foe"))
		if not foe.is_empty():
			run.events._battle_at(n, &"search", foe, "harvest", 0)
			return true
	_reap(run, n, f, run.events._rng_for(n, "garden_crop:%d" % int(f["round"])))
	return true


## 收成：先催旧种子，再发两件作物、逐件判丰收，最后续种
static func _reap(run: RunState, n: MapNode, f: Dictionary, rng: RandomNumberGenerator) -> void:
	var mod := GardenModule.of(run)
	var resow := RoleRules.rank(run, "resow")
	if resow > 1:
		mod.note_grown(GardenerSeeds.grow(run, resow - 1))
	var crop := StringName(String(f["crop"]))
	var others := GardenerForage.legal(run.items)
	others.erase(crop)
	var second := GardenerForage.pick(others, rng)
	var box := GridInventory.new(Vector2i(6, 4), 0, false)
	var bounty := RoleRules.rank(run, "bounty") * BOUNTY_PCT
	for id: StringName in [crop, second if second != &"" else crop]:
		var lucky := rng.randi_range(0, 99) < bounty
		_box_in(box, ItemInstance.create(run.items.get_def(id)))
		if lucky:
			_box_in(box, GardenerSeeds.make(run, id))
	f["crop"] = ""
	f["harvested"] = true
	if resow > 0:
		if mod.resow == CARRY_ON:
			var list := pending(run)
			list.append({"crop": String(crop), "from": n.id})
			run.map.layout_meta[CARRY] = list
		else:
			_sow(run, n.id, crop)
	mod.changed()
	run._offer_loot(box)


static func _box_in(box: GridInventory, inst: ItemInstance) -> void:
	while not box.try_add(inst, true):
		box.grow_rows(1)


## 【随行苗圃】：走到另一处空白点，按顺序种下最早能种的一份。返回种了什么
static func carry_in(run: RunState) -> StringName:
	if pending(run).is_empty() or RoleRules.rank(run, "resow") <= 0 or not is_blank(run):
		return &""
	var id := run.travel.current_id
	var list := pending(run)
	for i in list.size():
		if int(list[i]["from"]) != id:
			var crop := StringName(String(list[i]["crop"]))
			list.remove_at(i)
			_sow(run, id, crop)
			return crop
	return &""
## 地图上写在点下面的那一句（没种 = 空）
static func label(run: RunState, id: int) -> String:
	var f := at(run, id)
	if f.is_empty():
		return ""
	var crop := Names.of(run.items.get_def(StringName(String(f["crop"]))))
	return UiText.t("garden.tag_ripe") % crop if ripe(f) else UiText.t("garden.tag_left") % [crop, int(f["left"])]


## 收获脚下这块之后林海变成百分之几（遇敌不算）
static func woods_after(run: RunState) -> int:
	var n := run.current_node()
	var stays := RoleRules.rank(run, "resow") > 0 and GardenModule.of(run).resow != CARRY_ON
	return (int(shares(run)["total"]) - shares_at(run, n) + int(stays)) * WOODS_PCT
#endregion


#region 林海
## 一个点算几份
static func shares_at(run: RunState, n: MapNode) -> int:
	var f := at(run, n.id)
	if not f.is_empty():
		return 2 if ripe(f) and not bool(f["harvested"]) else 1
	if _table(run).has(str(n.id)) or n.type != &"search" or String(n.content.get("search_kind", "")) != "grove":
		return 0
	if not run.travel.arrivals.has(n.id):
		return 2
	var most := int(n.content.get("search_max", run.events.rules.search.max_searches if run.events.rules != null and run.events.rules.search != null else 0))
	return 1 if int(n.content.get("searches", 0)) < most else 0


## 这张图的份数：`{"fresh": 没去过的林地, "grove": 去过的林地, "ripe": 没收过的熟田, "field": 其余的田, "total": 合计份数}`
static func shares(run: RunState) -> Dictionary:
	var out := {"fresh": 0, "grove": 0, "ripe": 0, "field": 0, "total": 0}
	if run == null or run.map == null or run.travel == null:
		return out
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		var s := shares_at(run, n)
		if s > 0:
			var key := ("ripe" if s == 2 else "field") if not at(run, id).is_empty() else ("fresh" if s == 2 else "grove")
			out[key] += 1
			out["total"] += s
	return out
#endregion
