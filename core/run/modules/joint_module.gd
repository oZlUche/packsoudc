## JOINT-02：这一局带的联合服务（[JointServices]）。没选就没有这个模块，地图、休息点和随机都不变。一局用一次，进度跟存档走（`modules.joint`）。
##
## - 行路图：挑材料点，标出从那儿到最近能用的撤离点几步；二档挑两个，三档再写按现在的负重多花多少倒计时。
## - 避难小径：挑休息点，标出离脚下几步；二档挑两个并写各自到撤离点几步；三档走到其中一处时揭开回程上一个未知点。
## - 晶石献仪、灯下施食：在神坛上用，规则在 [JointAltar]。
## - 一锅两吃：站在休息点交两种普通食材，换一份现成的吃掉；二档多一样可选；三档可以留到下一处休息点吃。
class_name JointModule
extends RunModule

const ID := &"joint"
const DISHES: Array[StringName] = [&"vegetable_soup", &"ration", &"roast_meat_0"]
const NEED := 2     # 一锅两吃收几种食材

signal updated()

var service: StringName = &""
var tier := 0
var used := false
## 标过的点 [{"node", "steps": 走过去几步, "exit": 从那儿到撤离点几步（-1 = 没有）, "extra": 多花的倒计时（-1 = 说不准，-2 = 这一档不写）}]
var marks: Array[Dictionary] = []
## 三档留着的那一份：道具 id；[member kept_at] = 在哪个休息点做的
var kept: StringName = &""
var kept_at := -1
## 三档避难小径：揭过了
var scouted := false


static func of(run: RunState) -> JointModule:
	return run.module(ID) as JointModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if service == &"":
		service = StringName(String(run.module_input(ID).get("service", "")))
		tier = int(run.module_input(ID).get("tier", 0))
	if run.travel != null and not run.travel.moved.is_connected(_on_moved):
		run.travel.moved.connect(_on_moved)


func _on_moved(intent: MoveIntent, _first: bool) -> void:
	if paused or scouted or service != JointServices.REFUGE or tier < 3 or not marks.any(func(m: Dictionary) -> bool: return int(m["node"]) == intent.to_id):
		return
	scouted = true
	var goal := RoadSketchModule.nearest_exit(_run, intent.to_id)
	var node := RoadSketchModule.unknown_between(_run, intent.to_id, int(goal["id"])) if not goal.is_empty() else null
	if node != null:
		_run.events.reveal(node)
	updated.emit()


#region 两种情报
func is_route() -> bool:
	return service in [JointServices.WAYBILL, JointServices.REFUGE]


## 一次最多挑几个
func room() -> int:
	return 1 if tier < 2 else 2


## 能挑的点，近的在前：[{"node", "steps"}]。只算看得见、走得到、没去过的；勘探员已经指过的休息点不再列
func places() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _run == null or _run.map == null or _run.travel == null:
		return out
	var kind := SpecialtyRoute.RESOURCE if service == JointServices.WAYBILL else &"rest"
	var spec := SpecialtyModule.of(_run)
	var told: Array = spec.hints.map(func(h: Dictionary) -> int: return int(h["to"])) if spec != null and service == JointServices.REFUGE else []
	var dist := MapNavigator.distance_map(_run.map, _run.travel.current_id)
	for at in _run.map.node_ids():
		var node := _run.map.get_node(at)
		if at != _run.travel.current_id and dist.has(at) and not node.is_visited() and not told.has(at) and SpecialtyRoute.is_kind(node, kind):
			out.append({"node": at, "steps": int(dist[at])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["steps"]) < int(b["steps"]) if a["steps"] != b["steps"] else int(a["node"]) < int(b["node"]))
	return out


## 标上挑的这几个。成了就算用掉
func mark(ids: Array[int]) -> bool:
	if not is_route() or why_not() != "" or ids.is_empty() or ids.size() > room():
		return false
	var legal := {}
	for p in places():
		legal[int(p["node"])] = int(p["steps"])
	var picked: Array[Dictionary] = []
	for at in ids:
		if not legal.has(at) or picked.any(func(r: Dictionary) -> bool: return int(r["node"]) == at):
			return false
		var goal := RoadSketchModule.nearest_exit(_run, at)
		var row := {"node": at, "steps": int(legal[at]), "exit": int(goal.get("steps", -1)), "extra": -2}
		if service == JointServices.WAYBILL and tier >= 3 and not goal.is_empty():
			row["extra"] = extra_cost(at, int(goal["id"]))
		picked.append(row)
	marks = picked
	used = true
	updated.emit()
	return true


## 从 [param from] 走最短路到 [param to]，按现在的负重比不超重多花几点倒计时；路上有未知点就说不准（-1）
func extra_cost(from: int, to: int) -> int:
	var mult := maxi(1, _run.travel.action_cost_mult)
	var there := MapNavigator.distance_map(_run.map, to)
	var at := from
	var cost := 0
	while at != to:
		var next := -1
		for n in _run.map.neighbors(at):
			if there.has(n) and int(there[n]) == int(there[at]) - 1 and (next < 0 or JointServices.is_unknown(_run.map.get_node(next))):
				next = n     # 一样近时走看得见的那条
		if next < 0 or JointServices.is_unknown(_run.map.get_node(next)):
			return -1
		cost += MapNavigator.edge_for_step(_run.map, at, next).action_cost
		at = next
	return cost * (mult - 1)


## 写在地图那个点下面的一句（没标过 = 空）
func tag_of(node: int) -> String:
	for m in marks:
		if int(m["node"]) == node:
			return line_of(m)
	return ""


func line_of(m: Dictionary) -> String:
	var exit := UiText.t("joint.exit") % int(m["exit"]) if int(m["exit"]) >= 0 else UiText.t("joint.no_exit")
	if service == JointServices.REFUGE:
		var here := UiText.t("joint.steps") % int(m["steps"])
		return here if tier < 2 else here + UiText.t("tip.list_sep") + exit
	match int(m["extra"]):
		-2:
			return exit
		-1:
			return exit + UiText.t("tip.list_sep") + UiText.t("joint.extra_unknown")
		0:
			return exit + UiText.t("tip.list_sep") + UiText.t("joint.extra_none")
	return exit + UiText.t("tip.list_sep") + UiText.t("joint.extra") % int(m["extra"])


func tags() -> Dictionary:
	var out := {}
	if not paused:
		for m in marks:
			out[int(m["node"])] = line_of(m)
	return out
#endregion


#region 一锅两吃
func where() -> int:
	return _run.travel.current_id if _run != null and _run.travel != null else -1


func _at_rest() -> bool:
	return _run.map != null and _run.travel != null and _run.map.has_node(_run.travel.current_id) \
		and NodeEvents.effective_type(_run.map.get_node(_run.travel.current_id)) == &"rest"


## 背包里能下锅的普通食材
func ingredients() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in _run.board.items() if _run != null and _run.board != null else []:
		if Canteen.is_ingredient(inst.def) and not OrganTraits.is_organ(inst.def) and inst.def.rarity == 0 and not inst.is_locked_by_player() \
				and not inst.is_reserved() and not inst.is_staked() and not LoanCase.is_loan(inst) and not ShopSession.blocks(_run, inst.uid):
			out.append(inst)
	return out


func dishes() -> Array[StringName]:
	return DISHES.slice(0, 2 if tier < 2 else 3)


func can_keep() -> bool:
	return tier >= 3


## 交两种食材换 [param dish]；[param keep] = 留到下一处休息点。返回说给玩家的一句，空 = 没成
func cook(uids: Array[int], dish: StringName, keep: bool = false) -> String:
	var picked := ingredients().filter(func(i: ItemInstance) -> bool: return uids.has(i.uid))
	if service != JointServices.HOTPOT or why_not() != "" or not dishes().has(dish) or (keep and not can_keep()) \
			or uids.size() != NEED or picked.size() != NEED or picked[0].def.id == picked[1].def.id or FoodModule.of(_run) == null:
		return ""
	for inst: ItemInstance in picked:
		_run.board.remove(inst.uid)
	used = true
	var said := UiText.t("joint.kept") % _dish_name(dish)
	if keep:
		kept = dish
		kept_at = _run.travel.current_id
	else:
		said = _serve(dish)
	_run.refresh_encumbrance()
	updated.emit()
	return said


## 留着的那一份现在能不能吃：到了另一处休息点
func kept_ready() -> bool:
	return not paused and kept != &"" and _at_rest() and _run.travel.current_id != kept_at


func eat_kept() -> String:
	if not kept_ready():
		return ""
	var dish := kept
	kept = &""
	var said := _serve(dish)
	updated.emit()
	return said


func _serve(dish: StringName) -> String:
	var got := FoodModule.of(_run).serve(_run.items.get_def(dish))
	return UiText.t("joint.ate") % [_dish_name(dish), int(got.get("steps", 0))]


func item(dish: StringName) -> ItemDef:
	return _run.items.get_def(dish)


func _dish_name(dish: StringName) -> String:
	return Names.of(_run.items.get_def(dish))
#endregion


#region 神坛上的两种（[JointAltar]）
func run_state() -> RunState:
	return _run


func rite(crystal: int, target: int) -> String:
	return _spent(JointAltar.rite(_run, tier, crystal, target) if service == JointServices.RITE and why_not() == "" else "")


func lamp(food: int, picks: Array[int]) -> String:
	return _spent(JointAltar.lamp(_run, tier, food, picks) if service == JointServices.LAMP and why_not() == "" else "")


func _spent(said: String) -> String:
	if said != "":
		used = true
		updated.emit()
	return said
#endregion


## 现在用不了的原因（空 = 能用）
func why_not() -> String:
	if paused or used:
		return UiText.t("joint.used")
	if is_route():
		return UiText.t("joint.no_place") if places().is_empty() else ""
	if service == JointServices.RITE:
		return JointAltar.rite_why(_run, tier)
	if service == JointServices.LAMP:
		return JointAltar.lamp_why(_run, tier)
	if not _at_rest():
		return UiText.t("joint.at_rest")
	var ids := {}
	for i in ingredients():
		ids[i.def.id] = true
	return UiText.t("joint.need_food") if ids.size() < NEED else ""


## 地图上那颗钮还要不要：没用过，或者还留着一份饭
func alive() -> bool:
	return not paused and service != &"" and (not used or kept != &"")


## 状态里的行
func rows() -> Array[Dictionary]:
	if paused or service == &"":
		return []
	var out: Array[Dictionary] = []
	if kept != &"":
		out.append({"name": JointServices.name_of(service), "side": UiText.t("joint.kept") % _dish_name(kept), "def": null})
	elif not used:
		out.append({"name": JointServices.name_of(service), "side": UiText.t("joint.unused"), "def": JointServices.text_of(service, tier)})
	return out


func to_dict() -> Dictionary:
	return {"service": String(service), "tier": tier, "used": used, "marks": marks.duplicate(true), "kept": String(kept), "kept_at": kept_at, "scouted": scouted}


func restore(d: Dictionary) -> void:
	service = StringName(String(d.get("service", "")))
	tier = int(d.get("tier", 0))
	used = bool(d.get("used", false))
	kept = StringName(String(d.get("kept", "")))
	kept_at = int(d.get("kept_at", -1))
	scouted = bool(d.get("scouted", false))
	marks.clear()
	for m in d.get("marks", []):
		if m is Dictionary:
			marks.append(MapGraph.normalize(m))


func dispose() -> void:
	if _run != null and _run.travel != null and _run.travel.moved.is_connected(_on_moved):
		_run.travel.moved.disconnect(_on_moved)
	super()
