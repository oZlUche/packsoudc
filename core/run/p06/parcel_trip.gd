class_name P06ParcelTrip
extends RefCounted
## P06-4 r2 这一趟的遗失包裹（docs/collaboration/推进/发布/P06-4.md）：落点、开启、本局容器。
##
## - 落点：出生后按二线 [P06ParcelLocation]（4A）从可达、可探查（普通搜索点与资源点）、能单独交互的点里随机选一处；
##   选到的写进 [member RunState.parcel_trip]（随局内档走），同一趟读档原样恢复、不重抽；没有合法点就不放，什么也不造。
## - 开启：站在那个点、到过那个点、包还是出发时那一包、还没开 —— 才能开。确认后一次提交：
##   局外的包取走（[method P06MapParcels.take]）+ 本局容器装好全部内容 + 记「已开」；先写局内档、再写局外档，任一步写不进整笔退回。
##   中途断电：读档时局内记着已开、局外还留着同一包 → 补完取走（[method finish_on_load]），不会两边都有，也不会两边都没有。
## - 本局容器（[member RunState.parcel_box]）不算玩家的东西：分次取，取出的才是自己的；离开本局余物清掉，不进下一包。
##
## 一趟的记录：`{"map", "event", "place": 4A 的落点记录（没有为空）, "opened": bool}`。没有包裹的趟为空、不写键。

const MAP := "map"
const EVENT := "event"
const PLACE := "place"
const OPENED := "opened"

## [method open_why] 的原因（空串 = 能开）
const WHY_NONE := "none"               # 这一趟没有包裹或没放上图
const WHY_NOT_HERE := "not_here"       # 不在落点上，或还没到过
const WHY_OPENED := "opened"           # 已经开过
const WHY_OVER := "over"               # 这一局结束了
const WHY_GONE := "gone"               # 局外那一包已经不是出发时那一包（被换掉、取走、读不懂）
const WHY_SAVE_FAILED := "save_failed"


#region 落点
## 出发时这张图有包就记下（还没落点）。没有包、不是正式地图返回空表
static func start(meta: MetaState, map_id: StringName) -> Dictionary:
	var p := P06MapParcels.of(meta, map_id)
	if map_id == &"" or p.is_empty():
		return {}
	return {MAP: String(map_id), EVENT: String(p.get("event", "")), PLACE: {}, OPENED: false}


## 地图上的点清单（给 4A）：可达 = 从当前所在点沿路能走到；可探查 = 普通搜索点或资源点；能单独交互 = 没挂主事件
static func points_of(run: RunState) -> Array:
	var out: Array = []
	if run == null or run.map == null:
		return out
	var reach := {}
	var from := run.travel.current_id if run.travel != null else -1
	if from >= 0:
		var queue: Array[int] = [from]
		reach[from] = true
		while not queue.is_empty():
			var at: int = queue.pop_front()
			for n in run.map.neighbors(at):
				if not reach.has(n):
					reach[n] = true
					queue.append(n)
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		out.append({P06ParcelLocation.NODE: id, P06ParcelLocation.REACHABLE: reach.has(id),
			P06ParcelLocation.EXPLORABLE: NodeEvents.effective_type(node) == &"search",
			P06ParcelLocation.STANDALONE: not node.content.has("event")})
	return out


## 出生后放（或读档后恢复）。返回 4A 的结果原因；放上了写进 [member RunState.parcel_trip]
static func place(run: RunState) -> String:
	var trip := run.parcel_trip if run != null else {}
	if trip.is_empty() or bool(trip.get(OPENED, false)):
		return P06ParcelLocation.NO_PARCEL if trip.is_empty() else P06ParcelLocation.OPENED
	var ex := {P06ParcelLocation.RUN: run.run_id, P06ParcelLocation.SEED: run.run_seed, P06ParcelLocation.MAP: String(trip[MAP])}
	var pc := {P06ParcelLocation.MAP: String(trip[MAP]), P06ParcelLocation.EVENT: String(trip[EVENT]), P06ParcelLocation.OPEN: false}
	var placed: Dictionary = trip.get(PLACE, {})
	var got := P06ParcelLocation.select(ex, pc, placed, points_of(run))
	var why := String(got["reason"])
	if why == P06ParcelLocation.SELECTED:
		trip[PLACE] = P06ParcelLocation.record(ex, pc, got[P06ParcelLocation.NODE])
	return why


## 落点的节点编号；没有 -1
static func node_of(run: RunState) -> int:
	if run == null or run.parcel_trip.is_empty():
		return -1
	var placed: Dictionary = run.parcel_trip.get(PLACE, {})
	return int(placed.get(P06ParcelLocation.NODE, -1)) if not placed.is_empty() else -1
#endregion


#region 开启
## 现在能不能在当前点开（空串 = 能）。只看局内记录与局外那一包是否还是同一包，不碰随机数、不改任何东西
static func open_why(run: RunState, meta: MetaState) -> String:
	if run == null or run.is_over():
		return WHY_OVER
	var trip := run.parcel_trip
	if trip.is_empty() or node_of(run) < 0:
		return WHY_NONE
	if bool(trip.get(OPENED, false)):
		return WHY_OPENED
	var here := run.current_node()
	if here == null or here.id != node_of(run) or not here.is_visited():
		return WHY_NOT_HERE
	var p := P06MapParcels.of(meta, StringName(String(trip[MAP])))
	if p.is_empty() or String(p.get("event", "")) != String(trip[EVENT]):
		return WHY_GONE
	return ""


## 这个点上的包裹操作能不能露出来（到过落点、还没开）。开了以后看的是本局容器（[method box_here]）
static func visible_here(run: RunState, meta: MetaState) -> bool:
	return open_why(run, meta) == ""


## 地图协会的追索线索（只读：不耗资源、不碰随机数、不改存档）。有真实落点、还没开、局外还是同一包、
## 这一方到了对应声望节点才给：调查（[constant Commissions.EFFECT_INQUIRY]）= 大致方位 `{"level": "survey", "node"}`
## （界面只画一片范围，不点名哪个点）；结案（[constant Commissions.EFFECT_FINALE]）= 准确标记加附近风险
## `{"level": "case", "node", "risk": {"battle": n, "elite": n}}` —— 风险只数相邻、没走过、本来就看得见类型的战斗点，
## 随机 / 事件这些藏着的不算、不揭。其余情况一律空表（默认静默）
const CLUE_SURVEY := "survey"
const CLUE_CASE := "case"
const SOCIETY := &"cartographers"
const RISK_TYPES: Array[StringName] = [&"battle", &"elite"]


static func clue(run: RunState, meta: MetaState) -> Dictionary:
	if run == null or meta == null or run.is_over() or run.parcel_trip.is_empty() or run.map == null:
		return {}
	var trip := run.parcel_trip
	var at := node_of(run)
	if at < 0 or bool(trip.get(OPENED, false)) or run.map.get_node(at) == null:
		return {}
	var p := P06MapParcels.of(meta, StringName(String(trip[MAP])))
	if p.is_empty() or String(p.get("event", "")) != String(trip[EVENT]):
		return {}
	var f := Commissions.faction(SOCIETY)
	if f == null or meta.commissions == null:
		return {}
	if Commissions.has_effect(meta.commissions, f, Commissions.EFFECT_FINALE):
		var risk := {}
		for t in RISK_TYPES:
			risk[String(t)] = 0
		for n in run.map.neighbors(at):
			var node := run.map.get_node(n)
			if node != null and not node.is_visited() and RISK_TYPES.has(node.type):
				risk[String(node.type)] = int(risk[String(node.type)]) + 1
		return {"level": CLUE_CASE, "node": at, "risk": risk}
	if Commissions.has_effect(meta.commissions, f, Commissions.EFFECT_INQUIRY):
		return {"level": CLUE_SURVEY, "node": at}
	return {}


## 当前点有开过的本局容器且还有东西
static func box_here(run: RunState) -> bool:
	if run == null or run.is_over() or run.parcel_box == null or not bool(run.parcel_trip.get(OPENED, false)):
		return false
	var here := run.current_node()
	return here != null and here.id == node_of(run) and run.parcel_box.item_count() > 0


## 把包里的东西装进一只够大的本局容器（新编局内编号；按搜索收获箱的宽起步，放不下一格一格加高）
static func box_of(items: Array[ItemInstance], width: int) -> GridInventory:
	var w := maxi(width, 1)
	for inst in items:
		w = maxi(w, inst.def.shape.size_rotated(0).x if inst.def != null and inst.def.shape != null else 1)
	var h := 1
	while true:
		var box := GridInventory.new(Vector2i(w, h), 0, false)
		box.begin_batch()
		var ok := true
		for inst in items:
			if not box.try_add(inst, true):
				ok = false
				break
		box.end_batch()
		if ok or h >= 64:
			return box
		for inst in box.items():
			box.remove((inst as ItemInstance).uid)
		h += 1
	return null


## 局内这一份已开、局外还留着同一包（开到一半断电）：补完取走。返回补了没有
static func finish_on_load(run: RunState, meta: MetaState) -> bool:
	if run == null or meta == null or run.parcel_trip.is_empty() or not bool(run.parcel_trip.get(OPENED, false)):
		return false
	return not P06MapParcels.take(meta, StringName(String(run.parcel_trip[MAP])), String(run.parcel_trip[EVENT])).is_empty()
#endregion


#region 存读
static func to_save(run: RunState, out: Dictionary) -> void:
	if run.parcel_trip.is_empty():
		return
	out["parcel_trip"] = run.parcel_trip.duplicate(true)
	if run.parcel_box != null:
		out["parcel_box"] = run.parcel_box.to_dict()


static func from_save(s: RunState, d: Dictionary, items: ItemDatabase) -> void:
	var raw: Variant = d.get("parcel_trip", null)
	if not (raw is Dictionary) or String((raw as Dictionary).get(MAP, "")) == "" or String((raw as Dictionary).get(EVENT, "")) == "":
		return
	var trip := (raw as Dictionary).duplicate(true)
	trip[OPENED] = trip.get(OPENED, false) == true
	if not (trip.get(PLACE, null) is Dictionary):
		trip[PLACE] = {}
	var placed: Dictionary = trip[PLACE]
	for k in [P06ParcelLocation.RUN, P06ParcelLocation.EVENT, P06ParcelLocation.NODE]:
		if placed.has(k):
			placed[k] = P06ParcelLocation._num(placed[k])
	s.parcel_trip = trip
	var box: Variant = d.get("parcel_box", null)
	if box is Dictionary and items != null:
		s.parcel_box = GridInventory.from_dict(box, items)
#endregion
