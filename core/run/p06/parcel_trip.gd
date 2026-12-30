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
## 开启时另记 `"tx": {"keys": 包里各条的键, "count": 装进容器的总件数, "uids": 每条装成容器里哪一件（和 keys 同序）}`
## （核对依据，QA-Recovery-Identity）；
## 读档对不上又说不清时记 `"held": true`（这一趟暂缓：不能开、不能取，局外那一包原样）。

const MAP := "map"
const EVENT := "event"
const PLACE := "place"
const OPENED := "opened"
const TX := "tx"
const HELD := "held"

## [method open_why] 的原因（空串 = 能开）
const WHY_NONE := "none"               # 这一趟没有包裹或没放上图
const WHY_NOT_HERE := "not_here"       # 不在落点上，或还没到过
const WHY_OPENED := "opened"           # 已经开过
const WHY_OVER := "over"               # 这一局结束了
const WHY_GONE := "gone"               # 局外那一包已经不是出发时那一包（被换掉、取走、读不懂）
const WHY_SAVE_FAILED := "save_failed"
const WHY_UNREADABLE := "unreadable"   # 包里有读不出的条目、重复的键：不开，原样留着
const WHY_BOX := "box"                 # 容器装不下全部内容：不开，原样留着
const WHY_HELD := "held"               # 这一趟读档时对不上、暂缓

## [method finish_on_load] 的结果
const LOAD_NONE := ""
const LOAD_FINISHED := "finished"      # 局内已开且依据对得上：补完取走局外那一包
const LOAD_RESTORED := "restored"      # 局内只记了已开、没有容器：退回开启前，包还在局外
const LOAD_HELD := "held"              # 有容器但和局外那一包对不上：这一趟暂缓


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
	if bool(trip.get(HELD, false)):
		return WHY_HELD
	if bool(trip.get(OPENED, false)):
		return WHY_OPENED
	var here := run.current_node()
	if here == null or here.id != node_of(run) or not explored(run, here):
		return WHY_NOT_HERE
	var p := P06MapParcels.of(meta, StringName(String(trip[MAP])))
	if p.is_empty() or String(p.get("event", "")) != String(trip[EVENT]):
		return WHY_GONE
	if contents_why(p, run.items) != "":
		return WHY_UNREADABLE
	return ""


## 玩家实际探查到了这个点：走过了，或者正站在这里、普通搜索开着（还没搜完也算；搜尽了照样算）
static func explored(run: RunState, here: MapNode) -> bool:
	if here == null:
		return false
	var s := run.events.current_search if run.events != null else null
	return here.is_visited() or (s != null and s.node == here)


## 包里每一条都读得出、键不重复（空串 = 能开）。只看数据，不建实例
static func contents_why(p: Dictionary, items: ItemDatabase) -> String:
	var rows: Variant = p.get("items", null)
	if not (rows is Array) or (rows as Array).is_empty():
		return "items"
	var seen := {}
	for e in rows:
		if not (e is Dictionary) or not ((e as Dictionary).get("item", null) is Dictionary):
			return "entry"
		var key := String((e as Dictionary).get("key", ""))
		if key == "" or seen.has(key):
			return "key"
		seen[key] = true
		var id := StringName(String(((e as Dictionary)["item"] as Dictionary).get("def", "")))
		if id == &"" or items == null or items.get_def(id) == null:
			return "def"
	return ""


## 包里各条的键（按存的顺序）
static func keys_of(p: Dictionary) -> Array:
	var out: Array = []
	for e in p.get("items", []):
		if e is Dictionary:
			out.append(String((e as Dictionary).get("key", "")))
	return out


## 一件东西的「是什么」：种类 + 状态（含堆叠数），不含编号和摆放位置。读回的整数和浮点一视同仁
static func print_of(inst: ItemInstance) -> String:
	if inst == null or inst.def == null:
		return ""
	var state := inst.state.duplicate()
	state.erase("bundle_members")     # CHK-1225-159：成员编号每局不同，件数已在堆叠数里
	return JSON.stringify([String(inst.def.id), MapGraph.normalize(state)], "", true)


## 容器里的东西和局外那一包逐条对得上（QA-Recovery-Identity 复测退回）：
## [param uids] 给了（开启时记的对应关系）→ 第 i 条必须正好是容器里编号 uids[i] 那一件、种类和状态都相同，编号不重；
## 给了但不是数组也算对不上；没有这一项（更早的局内档）→ 每条各配容器里一件种类和状态相同的、不重复配。
## 两种都要求容器里没有多出来的东西
static func box_matches(box: GridInventory, p: Dictionary, items: ItemDatabase, uids: Variant = null) -> bool:
	var src := P06MapParcels.instances(p, items)
	if box == null or src.is_empty() or src.size() != (p.get("items", []) as Array).size() or box.item_count() != src.size():
		return false
	if uids != null:
		if not (uids is Array) or (uids as Array).size() != src.size():
			return false
		var used := {}
		for i in src.size():
			var raw: Variant = (uids as Array)[i]
			if not (raw is int or raw is float) or float(int(raw)) != float(raw):
				return false
			var uid := int(raw)
			if used.has(uid):
				return false
			used[uid] = true
			var got := box.get_item(uid)
			if got == null or print_of(got) != print_of(src[i]):
				return false
		return true
	var left := {}
	for inst in box.items():
		var k := print_of(inst as ItemInstance)
		left[k] = int(left.get(k, 0)) + 1
	for inst in src:
		var k := print_of(inst)
		if int(left.get(k, 0)) <= 0:
			return false
		left[k] = int(left[k]) - 1
	return true


## 容器里的总件数（堆叠按件算）
static func box_count(box: GridInventory) -> int:
	var n := 0
	if box != null:
		for inst in box.items():
			n += (inst as ItemInstance).stack_count()
	return n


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
	if at < 0 or bool(trip.get(OPENED, false)) or bool(trip.get(HELD, false)) or run.map.get_node(at) == null:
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
	if run == null or run.is_over() or run.parcel_box == null or not bool(run.parcel_trip.get(OPENED, false)) or bool(run.parcel_trip.get(HELD, false)):
		return false
	var here := run.current_node()
	return here != null and here.id == node_of(run) and run.parcel_box.item_count() > 0


## 把包里的东西装进一只够大的本局容器（新编局内编号；按搜索收获箱的宽起步，从「格数刚够」的高度往上加，
## 最高加到每件各占一段的高度 —— 那时一定装得下）。全部装下才返回容器，否则 null（QA-Recovery-Identity：不能交出残缺容器）
static func box_of(items: Array[ItemInstance], width: int) -> GridInventory:
	var w := maxi(width, 1)
	var cells := 0
	var tall := 0
	for inst in items:
		if inst == null or inst.def == null or inst.def.shape == null:
			return null
		var size := inst.def.shape.size_rotated(0)
		w = maxi(w, size.x)
		cells += inst.def.cells_rotated(0).size()
		tall += maxi(maxi(size.x, size.y), 1)     # 按最长边算：转过来放也不会超出这一段
	var h := maxi(1, ceili(float(cells) / float(w)))
	while h <= maxi(tall, 1):
		var box := GridInventory.new(Vector2i(w, h), 0, false)
		box.begin_batch()
		var ok := true
		for inst in items:
			if not box.try_add(inst, true):
				ok = false
				break
		box.end_batch()
		if ok and complete(box, items):
			return box
		for inst in box.items():
			box.remove((inst as ItemInstance).uid)
		h += 1
	return null


## 容器里正好是这些实例，一件不多一件不少
static func complete(box: GridInventory, items: Array[ItemInstance]) -> bool:
	if box == null or box.item_count() != items.size():
		return false
	for inst in items:
		if box.get_item(inst.uid) != inst:
			return false
	return true


## 读档时核对开启的两次写盘（先局内、后局外）。只在局内记着已开、局外还留着同一包时动：
## - 有容器、键和件数与依据对得上、容器里逐条正好是那一包的东西（[method box_matches]；旧档没有依据时按种类和状态一一配对）
##   → 补完取走（[constant LOAD_FINISHED]）；
## - 只记了已开、没有容器 → 退回开启前（不删局外那一包，[constant LOAD_RESTORED]）；
## - 有容器但对不上（含记下的容器编号不是 [method expected_box]）→ 这一趟暂缓（不能开、不能取，局外那一包原样，[constant LOAD_HELD]）。
## 局外那一包已经不在（正常开完）时什么也不动 —— 容器缺了也不从别处补
static func finish_on_load(run: RunState, meta: MetaState) -> String:
	if run == null or meta == null or run.parcel_trip.is_empty() or not bool(run.parcel_trip.get(OPENED, false)):
		return LOAD_NONE
	var trip := run.parcel_trip
	if bool(trip.get(HELD, false)):
		return LOAD_NONE
	var map_id := StringName(String(trip[MAP]))
	var p := P06MapParcels.of(meta, map_id)
	if p.is_empty() or String(p.get("event", "")) != String(trip[EVENT]):
		return LOAD_NONE
	if run.parcel_box == null:
		trip[OPENED] = false
		trip.erase(TX)
		return LOAD_RESTORED
	if box_id(run) != expected_box(run):
		trip[HELD] = true     # QA-Parcel-Box-ID：记下的容器编号和本局、图、包算出来的对不上 —— 不删源、暂缓
		return LOAD_HELD
	var tx: Variant = trip.get(TX, null)
	var ok := false
	if tx is Dictionary:
		ok = keys_of(p) == ((tx as Dictionary).get("keys", []) as Array) and box_count(run.parcel_box) == int((tx as Dictionary).get("count", -1)) \
			and box_count(run.parcel_box) == P06MapParcels.count_of(p) \
			and box_matches(run.parcel_box, p, run.items, (tx as Dictionary).get("uids", null))
	else:
		ok = box_count(run.parcel_box) == P06MapParcels.count_of(p) and box_matches(run.parcel_box, p, run.items)     # 修复前的局内档没有依据：按种类和状态一一配对
	if ok and contents_why(p, run.items) == "":
		P06MapParcels.take(meta, map_id, String(trip[EVENT]))
		return LOAD_FINISHED
	trip[HELD] = true
	return LOAD_HELD
#endregion


#region 4B 判定接线（P06-4.md#join-4b）
## 开启 / 重访时交给二线 [P06ParcelOpen] 的那几样，全从真实局内档与局外档现取；弹窗时记下的原请求由界面保存、原样交回。
## 一趟的开启凭据就是局内档里这一趟的记录本身（已开 + 落点 + 图 + 包的事件）：和局内档一起写、一起读回，
## 离开本局随局内档一起清掉；取空了容器身份还在（[member RunState.parcel_box] 是空的、不是没有）

const BOX := "box"                     # 开启时记下的本局容器编号（[method P06ParcelOpen.container_of]）
const SLOT := "slot"                   # 原请求带的存档槽（二线不读，一线先核）
const WHY_STALE := "stale"             # 原请求已经对不上（旧窗口、别的远征 / 图 / 档、不在当点、当点现在不能操作）

## 弹窗那一刻的请求身份（[param kind] = [constant P06ParcelOpen.CONFIRM] 或 [constant P06ParcelOpen.VIEW]）
static func request(run: RunState, kind: String, slot: int) -> Dictionary:
	var here := run.current_node() if run != null else null
	var trip := run.parcel_trip if run != null else {}
	if run == null or here == null or trip.is_empty():
		return {}
	return {P06ParcelOpen.KIND: kind, P06ParcelOpen.RUN: run.run_id, P06ParcelOpen.MAP: String(trip[MAP]),
		P06ParcelOpen.EVENT: String(trip[EVENT]), P06ParcelOpen.NODE: here.id, SLOT: slot}


## 局外这张图的跨局记录，按二线的格式（只交键）；没有为空表
static func record_of(meta: MetaState, map_id: StringName) -> Dictionary:
	var p := P06MapParcels.of(meta, map_id)
	if p.is_empty():
		return {}
	var rows: Array = []
	for e in p.get("items", []):
		rows.append({P06ParcelOpen.KEY: String((e as Dictionary).get("key", ""))} if e is Dictionary else e)
	return {P06ParcelOpen.MAP: String(p.get("map", String(map_id))), P06ParcelOpen.EVENT: String(p.get("event", "")),
		P06ParcelOpen.ITEMS: rows}


## 这一趟已提交的开启凭据（局内档里记着已开才有；暂缓的这一趟不交凭据，[method decide] 先拦下）
static func receipts(run: RunState) -> Array:
	var trip := run.parcel_trip if run != null else {}
	if trip.is_empty() or not bool(trip.get(OPENED, false)) or bool(trip.get(HELD, false)) or node_of(run) < 0:
		return []
	return [{P06ParcelOpen.RUN: run.run_id, P06ParcelOpen.MAP: String(trip[MAP]), P06ParcelOpen.EVENT: String(trip[EVENT]),
		P06ParcelOpen.NODE: node_of(run), P06ParcelOpen.CONTAINER: box_id(run)}]


## 这一趟真实存在的本局容器（取空了也算在）。编号按本局、图、包现算（[method expected_box]），
## 不抄凭据里记的那个 —— 两边同一字段就核不出错号（QA-Parcel-Box-ID）。暂缓的这一趟没有可给的容器
static func containers(run: RunState) -> Array:
	if run == null or run.parcel_box == null or run.parcel_trip.is_empty() or bool(run.parcel_trip.get(HELD, false)):
		return []
	return [expected_box(run)]


## 本局容器的编号：开启时记下的（凭据里那个）；修复前开的局内档没记就按同一规则算
static func box_id(run: RunState) -> String:
	var trip := run.parcel_trip
	if trip.has(BOX):
		return String(trip[BOX])
	return expected_box(run)


## 这一趟的容器应当是哪个编号：同一远征、图、包 → 同一个编号（[method P06ParcelOpen.container_of]），只从本局 id 和这一趟的图、包算
static func expected_box(run: RunState) -> String:
	var trip := run.parcel_trip
	return P06ParcelOpen.container_of(run.run_id, String(trip.get(MAP, "")), String(trip.get(EVENT, "")))


## 交给二线判定。[param map_id] = 这一局现在算哪张正式地图（不从这一趟的记录里抄）；[param operable] = 当点此刻能不能接操作
static func decide(run: RunState, meta: MetaState, map_id: StringName, req: Dictionary, operable: bool) -> Dictionary:
	var here := run.current_node() if run != null else null
	if run == null or here == null:
		return {"reason": P06ParcelOpen.INVALID, "action": P06ParcelOpen.INVALID, "plan": {}, P06ParcelOpen.CONTAINER: null}
	if bool(run.parcel_trip.get(HELD, false)):     # QA-Recovery-Identity 合流退回：待核的这一趟，开和回到容器都不交（旧请求、新请求一样）
		return {"reason": HELD, "action": P06ParcelOpen.HOLD, "plan": {}, P06ParcelOpen.CONTAINER: null}
	var ex := {P06ParcelOpen.RUN: run.run_id, P06ParcelOpen.MAP: String(map_id)}
	var placed: Dictionary = run.parcel_trip.get(PLACE, {}) if not run.parcel_trip.is_empty() else {}
	var at := {P06ParcelOpen.NODE: here.id, P06ParcelOpen.OPERABLE: operable}
	return P06ParcelOpen.decide(ex, req, record_of(meta, map_id), placed, at, receipts(run), containers(run))


## 失败原因 → 给玩家看的那一行（中英同一套；都不提包里有什么）
static func text_key(why: String) -> String:
	match why:
		WHY_SAVE_FAILED:
			return "parcel.failed"          # 已确认、整笔退回、包还在
		WHY_HELD, WHY_BOX, WHY_UNREADABLE:
			return "parcel.checking"        # 待核
	return "parcel.stale"                   # 旧请求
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
	if trip.has(HELD):
		trip[HELD] = trip[HELD] == true
	if trip.get(TX, null) is Dictionary:
		trip[TX] = MapGraph.normalize(trip[TX])     # 读回的整数（件数、编号）还原
	if not (trip.get(PLACE, null) is Dictionary):
		trip[PLACE] = {}
	var placed: Dictionary = trip[PLACE]
	for k in [P06ParcelLocation.RUN, P06ParcelLocation.EVENT, P06ParcelLocation.NODE]:
		if placed.has(k):
			placed[k] = P06ParcelLocation._num(placed[k])
	s.parcel_trip = trip
	var box: Variant = d.get("parcel_box", null)
	if box is Dictionary and items != null:
		var size: Array = (box as Dictionary).get("size", [8, 6])
		s.parcel_box = GridInventory.from_dict(box, items, Vector2i(int(size[0]), int(size[1])))     # CHK-1225-154：给了大小，原位放不下的找空位、加行，不丢
#endregion
