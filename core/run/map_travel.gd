## 在地图上走：一次移动 = 一次原子结算，[b]顺序不可调换[/b]（架构文档 5.6）。
##
## [codeblock]
## 校验合法 → ActionClock.spend → 侵蚀推进 → 结算目的地惩罚 →（134：进点闸门，可挂起）→ 触发节点事件
## [/codeblock]
##
## 侵蚀推进必须早于目的地惩罚：顺序反了，玩家走进一个刚好在这一步被侵蚀的点却毫发无伤，
## 预警倒计时的最后一步就没有意义。侵蚀现在还没有（第 7 阶段），但**钩子与顺序现在就定死**，
## 测试用一个假钩子记调用次序守着它。
##
## 两个钩子：
## - [member erosion]：一个 [ErosionField]（140 R-22：不再是鸭子接口）。每步先 `on_action(clock, graph)` 推进，再 `settle(node)` 结算途经点与目的地。null = 没有侵蚀
## - [member on_node_event]：`Callable(node: MapNode)`。设了它，节点什么时候算「用过」由它说
##   （战斗打完才算）；没设，本类到点就标 VISITED —— M4 之前的占位
class_name MapTravel
extends RefCounted

## 一次移动结算完毕。[param first_visit] = 目的地这一次是不是头一回踩上
signal moved(intent: MoveIntent, first_visit: bool)
## 想走但走不了：不相邻、那条路不能从这头走、意图过期……
## 186：[param why] 是给开发看的原因（带点号）；[param code] 机器可读（[constant NOT_ADJACENT] 等），玩家看的话由屏幕按它选
signal refused(intent: MoveIntent, why: String, code: StringName)
## 原地耗了几个行动点（8-3）
signal waited(actions: int)
## 134：挂起的进点取消了（输给驱逐档的猎手，退回上一步）：这个点视为没进
signal arrival_cancelled(intent: MoveIntent, first_visit: bool)

var graph: MapGraph = null
var clock: ActionClock = null
var retained_erosion: ErosionField = null
var erosion: ErosionField:
	get:
		return null if retained_erosion != null and retained_erosion.paused() else retained_erosion
	set(value):
		retained_erosion = value
var on_node_event: Callable = Callable()
## 134：进点前的闸门 `Callable(intent: MoveIntent, first_visit: bool) -> bool`。人挪到点上、惩罚结算完、点的事发生**之前**问一声，
## 返回 true = 先挂起这次进点（[member held]），由持有方之后 [method finish_arrival] 接着进、或 [method cancel_arrival] 取消。没设 = 不挂
var arrival_gate: Callable = Callable()
## 只在闸门放行后发出，早于地点事件。旅程首次登记与节点未访问分别传递。
signal entering(intent: MoveIntent, fresh: bool, first_visit: bool)
## 134：挂起的进点 `{"intent": MoveIntent, "first": bool, "appointment": Dictionary}`；空 = 没有。跟着存档
var held: Dictionary = {}

## 占星师「赴约」：实时层数 provider（CountdownModule 设，不缓存等级）
var road_provider: Callable
## 478：真走了这一步，把 [member road_provider] 给的凭据交回去记账
var road_taken: Callable
var appointment_rank_provider: Callable = Callable()
## 已经兑现的次数（跟着存档）
var appointment_used: int = 0
## 已返还的倒计时点数：只改倒计时读数，行动时钟与侵蚀不变（跟着存档）
var appointment_refund_countdown: int = 0
## CountdownModule 设：`func(from_total:int,to_total:int)->int`
var appointment_delta_provider: Callable = Callable()
## CountdownModule 设：挂起进点完成/取消后重判倒计时
var settlement_hook: Callable = Callable()

## 129：走一步（含传送）花的行动点乘几 —— 负重第三级是 2。原地等待不乘。[RunState] 按负重级数写
var action_cost_mult: int = 1
## 136（熟门熟路）：每走几步下一步不花行动点（0 = 没有）。[RunState] 按 RunContext.free_step_every 写
var free_step_every: int = 0
## BAG-HAUL-01：按这一步改走路倍数（折返包走回头路）。无效时用 [member action_cost_mult]。[RunState] 写
var step_mult: Callable = Callable()
## BELL-01：`func(intent: MoveIntent) -> int`，这一步顺带还几点欠着的时间（[BellModule] 设）。不算这一步自己的花费（[member last_cost]）
var debt_due: Callable = Callable()
## 还欠着的分几步还（`func() -> Array[int]`），[WalkAhead] 预告用
var debt_parts: Callable = Callable()
## MAP07-A：这一步在走路倍数之外再多花几点（`func(intent, total, foot) -> int`，total = 迈这一步时的行动钟，foot = 预览里前面已经走过几段）。
## 免费的一步连它也免。[HullModule]、[TrophyModule] 写
var step_extra: Callable = Callable()
## [member step_extra] 按走过几段轮着来的，几段一轮（0 = 不看走过几段）。[TrophyModule] 写
var extra_every: int = 0
## HUNTER-04：羊群占着的点，走过去多花几点（`func(to_id) -> int`）。免费的一步连它也免。[HunterSystem] 写
var crowd: Callable = Callable()
## TECH-TUNE-01（配重扣）：这一步的超重代价能不能免（`func(intent) -> bool`）；真免了一次叫 [member spare_spent]。[RunState] 写
var step_spare: Callable = Callable()
## CARGO-01（庙里的钟）：超重多花的里面免几点（`func(多花几点, 付过几步) -> int`）。[CargoModule] 写
var step_waive: Callable = Callable()
var spare_spent: Callable = Callable()
## STAR-LINES-02：星轨给这一步减多少（`func(intent, 走路倍数, 前几步的账) -> Dictionary`，见 [method StarRoad.step]）；真走了叫 [member star_taken]。[RunState] 写
var star_step: Callable = Callable()
var star_taken: Callable = Callable()
## GLOVE-01（毡靴）：超重多付的行动点还能少付几次（`func() -> int`，每次少 1）；真少付了一次叫 [member cut_spent]。[RunState] 写
var load_cuts: Callable = Callable()
var cut_spent: Callable = Callable()
## BAG-EVEN-02（折返包）：这张图还有几步回头路不花行动点（`func() -> int`）；真免了一步叫 [member back_spent]。[RunState] 写
var backs_given: Callable = Callable()
var back_spent: Callable = Callable()
## WEATHER-02（上升风）：这一步是不是登高一层、不花时间（`func(intent) -> bool`）。[RunState] 设
var climb_free: Callable = Callable()
## SIGN-01（牌子上的「往前走」）：从这里出发的这一步免不免（`func(intent) -> bool`）；真靠它免了一次叫 [member sign_spent]。[RunState] 设
var sign_free: Callable = Callable()
var sign_spent: Callable = Callable()
## RAIN-SNOW-01（下雪）：付过行动点的步子，每第几步多花 1 点（0 = 不多花）。免费的一步连它也免。[RunState] 按天气写
var slow_every: int = 0
## NIGHT-EVENT-01：还有几步不花行动钟：`() -> int`。连着算几步的预览自己减掉前面走过的
var steps_given: Callable = Callable()
## 预览里前几步到过的点、走过的路段：见 [method suppose]，[method walks_back] 当成已经走过
var _ahead_seen: Dictionary = {}
var _ahead_walked: Dictionary = {}
## BAG-HAUL-01：实际步行走过的路段（两端 id 小的在前，"a:b"）。传送不记。跟着存档；旧档没有 = 从读档后开始记
var walked: Dictionary = {}
## 136：上一次免费之后付过行动点的步数（走一步 / 传送都算；原地等待不算）。跟着存档
var paid_steps: int = 0
## PAGES-01（巡路员的挎包）：每第几次步行走到没去过的地方，那一步不花行动点（0 = 没带）。[RunState] 按棋盘写
var new_place_every: int = 0
## PAGES-01：上一次免之后走到过几处新地方（步行才算；没带挎包不数，走回头路不变）。跟着存档
var new_places: int = 0
## 136：最近一次移动真正花了几点（日志读；不存档）
var last_cost: int = 0

var current_id: int = -1
## 走过的路：每次移动的目的地，按顺序。存档与回放用
var history: Array[int] = []
## 节点事件是否用过和人是否真正到过是两件事。出生计入已知地点，不算探索步。
var arrivals: Dictionary = {}
var distance := 0
var exploration := 0
## 刚结算的这次进点，是不是本局头一回真正走到（出生点算到过，取消的进点不算）。[signal moved] 发出时已写好；
## 与 first_visit 分开：没用掉的休息点再进仍是 first_visit，事件能再打开，但首访奖励和饱腹只看头一回（MOD-629）
var last_fresh := true


func _init(p_graph: MapGraph, p_clock: ActionClock = null, p_start: int = -1) -> void:
	graph = p_graph
	clock = p_clock if p_clock != null else ActionClock.new()
	if p_start >= 0:
		current_id = p_start


## 从某个出生点开始。出生点本身算踩过了：开局就站在上面，它不该再触发一次事件。
func start_at(id: int) -> bool:
	if graph == null or not graph.has_node(id):
		return false
	current_id = id
	history = [id] as Array[int]
	arrivals = {id: true}
	distance = 0
	exploration = 0
	var n := graph.get_node(id)
	if n.state == MapNode.State.UNVISITED:
		n.state = MapNode.State.VISITED
	return true


## 现在能走到哪儿。
func available_moves() -> Array[int]:
	return MapNavigator.available_moves(graph, current_id)


## 走到相邻的 [param to_id]。这是玩家点一下地图对应的那一个动作。
func step_to(to_id: int) -> bool:
	var intent := MapNavigator.resolve_step(graph, current_id, to_id)
	if intent == null:
		var stale := MoveIntent.step(current_id, to_id, 0)
		refused.emit(stale, "从 %d 走不到 %d：不相邻，或那条路不能从这头走" % [current_id, to_id], NOT_ADJACENT)
		return false
	return apply(intent)


## 结算一个意图。[b]唯一会改地图状态的入口[/b]；step_to 只是造了个意图交给它。
## 将来的传送、定点移动造好自己的意图之后也走这里 —— 顺序、计数、惩罚、事件一处都不用改。
func apply(intent: MoveIntent) -> bool:
	# 1. 校验合法
	var refusal := _refusal(intent)
	if not refusal.is_empty():
		refused.emit(intent, refusal[0], refusal[1])
		return false
	var dest := graph.get_node(intent.to_id)
	var first_visit := dest.state == MapNode.State.UNVISITED

	# 2. 行动点（129：负重的倍数乘在这里，预览读同一个 cost_of；136：熟门熟路的免费步也在 cost_of 里）
	var start_total := clock.total if clock != null else 0
	var bill := quote(intent, paid_steps)
	last_cost = bill.actions
	paid_steps = bill.paid
	new_places = bill.new_places
	distance += int(bill.distance)
	# 出发负重与已访问状态只在获准移动后、扣费前取一次。
	var road: Dictionary = {}
	if road_provider.is_valid():
		road = road_provider.call(intent, not arrivals.has(intent.to_id), start_total, start_total + last_cost)
	clock.spend(last_cost, intent.kind)
	if bill.spared and spare_spent.is_valid():
		spare_spent.call()
	if int(bill.cut) > 0 and cut_spent.is_valid():
		cut_spent.call()
	if int(bill.backs) > 0 and back_spent.is_valid():
		back_spent.call()
	if bill.get("sign", false) and sign_spent.is_valid():
		sign_spent.call(intent)
	if star_taken.is_valid():
		star_taken.call(intent, bool(bill.star_used))
	var end_total := clock.total if clock != null else 0
	if debt_due.is_valid():
		clock.spend(int(debt_due.call(intent)), &"bell")     # BELL-01：早于侵蚀推进，返还（赴约等）不看它

	# 3. 侵蚀推进 —— 必须在惩罚结算之前
	if erosion != null:
		erosion.on_action(clock, graph)

	# 4. 目的地（与途经点）的惩罚
	current_id = intent.to_id
	history.append(intent.to_id)
	tread(intent, walked)
	if erosion != null:
		for id in intent.passes_through:
			_settle_penalty(graph.get_node(id))
		_settle_penalty(dest)

	# 134：进点之前的闸门（猎手战插在这个点的事前面）。挂起了就停在这儿：点不标走过、事不发生、moved 不发。
	# 赴约：先在 apply 时按前后实差算好返还；正式抵达才兑现；取消就取消，不兑现也不占次数。
	var appointment := _appointment_refund_data(intent, dest, first_visit, start_total, end_total)
	if not road.is_empty():
		appointment = {"road": road, "refund": int(road.refund)}
	if arrival_gate.is_valid() and bool(arrival_gate.call(intent, first_visit)):
		held = {"intent": intent, "first": first_visit, "appointment": appointment}
		return true

	_arrive(intent, dest, first_visit, appointment)
	return true


## 5. 节点事件：只在头一回踩上时；然后发 moved
func _arrive(intent: MoveIntent, dest: MapNode, first_visit: bool, appointment: Dictionary = {}) -> void:
	var fresh := not arrivals.has(intent.to_id)
	last_fresh = fresh
	if first_visit and not appointment.is_empty() and bool(appointment.get("eligible", false)) and appointment_used < _appointment_rank():
		var refund := int(appointment.get("refund", 0))
		if refund > 0:
			appointment_refund_countdown += refund
		appointment_used += 1
	if appointment.has("road"):
		road_taken.call(appointment.road)
	exploration += register_arrival(intent, arrivals)
	entering.emit(intent, fresh, first_visit)
	if first_visit:
		if on_node_event.is_valid():
			on_node_event.call(dest)
		else:
			dest.state = MapNode.State.VISITED     # 占位：没人接事件，就当到了即用过
	moved.emit(intent, first_visit)


## 134：有没有挂起的进点
func is_holding() -> bool:
	return not held.is_empty()


## 134：接着进挂起的那个点（点的事发生、发 moved）。没有挂起的返回 false
func finish_arrival() -> bool:
	if held.is_empty():
		return false
	var intent: MoveIntent = held["intent"]
	var first := bool(held["first"])
	var appointment: Dictionary = held.get("appointment", {})
	held = {}
	var dest := graph.get_node(intent.to_id) if graph != null and graph.has_node(intent.to_id) else null
	if dest == null:
		return false
	_arrive(intent, dest, first and dest.state == MapNode.State.UNVISITED, appointment)
	if int(appointment.get("refund", 0)) > 0:
		_notify_settlement()
	return true


## 134：取消挂起的进点（这个点视为没进：不标走过、事不发生）。人挪不挪由调用方定。没有挂起的返回 false
func cancel_arrival() -> bool:
	if held.is_empty():
		return false
	var intent: MoveIntent = held["intent"]
	var first := bool(held["first"])
	var appointment: Dictionary = held.get("appointment", {})
	held = {}
	arrival_cancelled.emit(intent, first)
	if int(appointment.get("refund", 0)) > 0:
		_notify_settlement()
	return true


## 129：这一步真正花几点（边上写的 × 负重倍数）。地图屏的预览与日志读它
func cost_of(intent: MoveIntent) -> int:
	return int(quote(intent, paid_steps).actions) if intent != null else 0


## 这一步不管船身时花几点（找路时的下界用）
func least_cost_of(intent: MoveIntent) -> int:
	var extra := step_extra
	var herd := crowd
	var slow := slow_every
	slow_every = 0
	step_extra = Callable()
	crowd = Callable()
	var out := cost_of(intent)
	step_extra = extra
	crowd = herd
	slow_every = slow
	return out


## 一段实际路线算一条边（含直达传送），不按耗时或两点直线间隔计。
## 免费步影响时间，不影响移动。探索行为只计步行首次落地，传送只发现终点。
## PAGES-01：连着算几步的预览要自己带上 [param places]（走到过几处新地方）与 [param seen]（预览里已经到过的点）；不给就按现在的
## GLOVE-01：[param cuts] = 预览里已经少付过几次（毡靴）；账单里的 `cut` = 这一步少付的
## NIGHT-EVENT-01：[param gone] = 预览里这一步之前已经走了几步
## STAR-LINES-02：[param stars] = 前几步星轨的账（账单里的 `stars` 接着往下传），`star_cut` = 这一步星轨少花的
## BAG-EVEN-02：[param backs] = 前几步已经免过几步回头路（账单里的 `backs` 接着往下传）
## SIGN-01：[param signs] = 前几步已经用掉牌子的点（账单里的 `sign` = 这一步靠牌子免的）
## TECH-TUNE-01：[param spares] = 预览里已经靠配重扣抵过几次超重（一趟只抵一次）
## TROPHY-01：[param foot] = 预览里这一步之前步行过几段
## MAP07-A：[param at] = 迈这一步时的行动钟（连着算几步的预览要给），不给就是现在
func quote(intent: MoveIntent, paid: int, places: int = -1, seen: Dictionary = {}, at: int = -1, cuts: int = 0, stars: int = 0, gone: int = 0, backs: int = 0, signs: Dictionary = {}, spares: int = 0, foot: int = 0) -> Dictionary:
	var had := new_places if places < 0 else places
	var fresh := new_place_every > 0 and intent.kind == MoveIntent.STEP and not arrivals.has(intent.to_id) and not seen.has(intent.to_id)
	var gift := fresh and had + 1 >= new_place_every
	var led := intent.kind == MoveIntent.STEP and steps_given.is_valid() and int(steps_given.call()) > gone
	var given: bool = led or (climb_free.is_valid() and climb_free.call(intent))
	var signed: bool = not given and sign_free.is_valid() and not signs.has(intent.from_id) and sign_free.call(intent)
	if given or signed:     # 天候、数星星、牌子免的这一步不用掉别的免费步，新地方照数
		return {"actions": 0, "paid": paid, "distance": 1 + intent.passes_through.size(), "new_places": had + int(fresh), "spared": false, "cut": 0, "star_used": false, "star_cut": 0, "stars": stars + StarRoad.STEP, "backs": backs, "sign": signed}
	var now := 0 if gift else had + int(fresh)
	if gift:     # 这一步由挎包免，不动「熟门熟路」的计数，两样不会挤在同一步上
		return {"actions": 0, "paid": paid, "distance": 1 + intent.passes_through.size(), "new_places": now, "spared": false, "cut": 0, "star_used": false, "star_cut": 0, "stars": stars + StarRoad.STEP, "backs": backs}
	if backs_given.is_valid() and int(backs_given.call()) > backs and walks_back(intent):     # 折返包免的这一步也不动别的计数
		return {"actions": 0, "paid": paid, "distance": 1 + intent.passes_through.size(), "new_places": now, "spared": false, "cut": 0, "star_used": false, "star_cut": 0, "stars": stars + StarRoad.STEP, "backs": backs + 1}
	var free := next_step_free(paid)
	var mult := action_cost_mult
	if step_mult.is_valid():
		mult = int(step_mult.call(intent))
	var star := {"mult": mult, "used": false, "stars": stars}
	if star_step.is_valid():
		star = star_step.call(intent, 1 if free else mult, stars)
	var star_cut: int = 0 if free else intent.action_cost * (mult - int(star["mult"]))
	mult = mult if free else int(star["mult"])
	var spared: bool = not free and mult > 1 and spares == 0 and step_spare.is_valid() and step_spare.call(intent)
	if spared:
		mult = 1
	var more := 0
	if step_extra.is_valid() and not free:
		more = int(step_extra.call(intent, at if at >= 0 else (clock.total if clock != null else 0), foot))
	if crowd.is_valid() and not free and intent.kind == MoveIntent.STEP:
		more += int(crowd.call(intent.to_id))
	if slow_every > 0 and not free and intent.kind == MoveIntent.STEP and (paid + 1) % slow_every == 0:
		more += 1
	var cut := 0
	if not free and mult > 1 and intent.action_cost > 0 and load_cuts.is_valid() and int(load_cuts.call()) > cuts:
		cut = 1
	if step_waive.is_valid() and not free and intent.action_cost * (mult - 1) > cut:     # CARGO-01：靴子免掉的那一点先算
		more -= int(step_waive.call(intent.action_cost * (mult - 1) - cut, paid))
	return {"actions": 0 if free else intent.action_cost * maxi(1, mult) - cut + more,
		"paid": 0 if free else paid + 1, "distance": 1 + intent.passes_through.size(), "new_places": now, "spared": spared, "cut": cut,
		"star_used": star["used"], "star_cut": star_cut, "stars": star["stars"], "backs": backs}


## 找路专用的定格：账和现在一样，各处给的规矩同样的问题只问一次。只能拿来 [method quote]，不能走
func still() -> MapTravel:
	var out := MapTravel.new(graph, clock, current_id)
	for p in get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value: Variant = get(p["name"])
			out.set(p["name"], _asked_once(value) if value is Callable and (value as Callable).is_valid() else value)
	return out


static func _asked_once(ask: Callable) -> Callable:
	var told := {}
	return func(...args: Array) -> Variant:
		if not told.has(args):
			told[args] = ask.callv(args)
		return told[args]


## BAG-HAUL-01：路段的键（不分方向）
static func seg_key(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


static func _chain(intent: MoveIntent) -> Array[int]:
	var chain: Array[int] = [intent.from_id]
	chain.append_array(intent.passes_through)
	chain.append(intent.to_id)
	return chain


## BAG-HAUL-01：这一步是不是走回头路 —— 步行，两端都到过，沿途每一段都实际走过
func walks_back(intent: MoveIntent) -> bool:
	if intent == null or intent.kind != MoveIntent.STEP:
		return false
	for id: int in [intent.from_id, intent.to_id]:
		if not arrivals.has(id) and not _ahead_seen.has(id):
			return false
	var chain := _chain(intent)
	for i in chain.size() - 1:
		var key := seg_key(chain[i], chain[i + 1])
		if not walked.has(key) and not _ahead_walked.has(key):
			return false
	return true


## 接下来问的 [method quote] 把预览里前几步到过的点 [param seen]、走过的路段 [param trod] 也当成走过；问完要用空的还回来
func suppose(seen: Dictionary = {}, trod: Dictionary = {}) -> void:
	_ahead_seen = seen
	_ahead_walked = trod


## 一步走过的路段记进 [param into]
static func tread(intent: MoveIntent, into: Dictionary) -> void:
	if intent.kind != MoveIntent.STEP:
		return
	var chain := _chain(intent)
	for i in chain.size() - 1:
		into[seg_key(chain[i], chain[i + 1])] = true


## 实走与预览共用，后者只传地点表副本。返回本次新增探索步数。
static func register_arrival(intent: MoveIntent, seen: Dictionary) -> int:
	if seen.has(intent.to_id):
		return 0
	seen[intent.to_id] = true
	return int(intent.kind == MoveIntent.STEP)


func accepts(intent: MoveIntent) -> bool:
	return _refusal(intent).is_empty()


## 136：下一步是不是免费的（熟门熟路：付过 free_step_every 步之后的那一步）
func next_step_free(paid: int = -1) -> bool:
	return free_step_every > 0 and (paid_steps if paid < 0 else paid) >= free_step_every


## PAGES-01：还要走到几处新地方才轮到免的那一处（1 = 下一处就是）；没带挎包返回 0
func new_places_left() -> int:
	return maxi(1, new_place_every - new_places) if new_place_every > 0 else 0


## 有没有会让某一步不花行动点的东西（找路估下界时用）
func may_step_free() -> bool:
	return free_step_every > 0 or new_place_every > 0 or climb_free.is_valid() or sign_free.is_valid() or (backs_given.is_valid() and int(backs_given.call()) > 0) or (steps_given.is_valid() and int(steps_given.call()) > 0)


## 是否满足「赴约」：付费徒步首访自己改过的节点。refund 按 CountdownModule 提供的前后实差。
func _appointment_refund_data(intent: MoveIntent, dest: MapNode, first_visit: bool, start_total: int, end_total: int) -> Dictionary:
	var eligible := false
	var refund := 0
	if appointment_used < _appointment_rank() and intent.kind == MoveIntent.STEP and first_visit and dest != null and dest.content != null and dest.content.get("recharted", false) == true:
		if last_cost > 0:     # 免费步不占名额
			eligible = true
			if appointment_delta_provider.is_valid():
				refund = int(appointment_delta_provider.call(start_total, end_total))
			else:
				refund = int(end_total - start_total)
	return {"eligible": true, "refund": refund} if eligible and refund > 0 else {}


func _appointment_rank() -> int:
	if not appointment_rank_provider.is_valid():
		return 0
	return maxi(0, int(appointment_rank_provider.call()))


func _notify_settlement() -> void:
	if settlement_hook.is_valid():
		settlement_hook.call()


## 节点事件结束后由事件系统调：这个点用过了，以后只能穿行。
func mark_visited(id: int) -> void:
	var n := graph.get_node(id) if graph != null else null
	if n != null:
		n.state = MapNode.State.VISITED


## 186：走不了的几种（[signal refused] 的 code）
const NOT_ADJACENT := &"not_adjacent"
const STALE := &"stale"
const NO_NODE := &"no_node"


## 这个意图走不了的话：[给开发看的原因, [signal refused] 的 code]；合法返回空
func _refusal(intent: MoveIntent) -> Array:
	if is_holding():
		return ["待处理的进点尚未结束", STALE]
	if graph == null or intent == null:
		return ["没有地图", NO_NODE]
	if intent.kind != MoveIntent.STEP and intent.kind != MoveIntent.TELEPORT:
		return ["还不认识 %s 这种移动方式 —— 底层现在实现 step 与 teleport（8-1）" % intent.kind, STALE]
	if intent.from_id != current_id:
		return ["意图过期：它以为在 %d，人在 %d" % [intent.from_id, current_id], STALE]
	if not graph.has_node(intent.to_id) or intent.to_id == intent.from_id:
		return ["没有点 %d 可去" % intent.to_id, NO_NODE]
	# 走一步得有那条路；传送信任解析方（传送点边、事件的后果）—— 它不需要边（8-3）
	if intent.kind == MoveIntent.STEP and MapNavigator.edge_for_step(graph, intent.from_id, intent.to_id) == null:
		return ["从 %d 走不到 %d" % [intent.from_id, intent.to_id], NOT_ADJACENT]
	if intent.action_cost < 0:
		return ["步数不能是负的", STALE]
	return []


## 原地耗掉几个行动点（8-3：事件里扎营、等人）。不挪人，但时间照走：计数 → 侵蚀推进 → 站的这个点照结算。
## 顺序和 apply 一样，出于同一个理由：等到侵蚀推进的那一步，脚下的点得立刻结算
func wait(actions: int, reason: StringName = &"wait") -> void:
	if actions <= 0 or graph == null:
		return
	clock.spend(actions, reason)
	if erosion != null:
		erosion.on_action(clock, graph)
		if graph.has_node(current_id):
			_settle_penalty(graph.get_node(current_id), false)     # 320 A9：待着不算走进
	waited.emit(actions)


func _settle_penalty(node: MapNode, entered: bool = true) -> void:
	if node != null:
		erosion.settle(node, entered)     # 本体（075）自己结算：效果构件过门


#region 存档
func to_dict() -> Dictionary:
	var out := {"current": current_id, "history": history.duplicate(), "clock": clock.to_dict()}
	out["arrivals"] = arrivals.keys()
	out["distance"] = distance
	out["exploration"] = exploration
	if paid_steps > 0:
		out["paid_steps"] = paid_steps     # 136
	if new_places > 0:
		out["new_places"] = new_places     # PAGES-01
	if not walked.is_empty():
		var keys: Array = walked.keys()
		keys.sort()
		out["walked"] = keys
	if appointment_used > 0:
		out["appointment_used"] = appointment_used
	if appointment_refund_countdown > 0:
		out["appointment_refund_countdown"] = appointment_refund_countdown
	if not held.is_empty():
		var h := {"intent": (held["intent"] as MoveIntent).to_dict(), "first": bool(held["first"])}     # 134
		var appt: Dictionary = held.get("appointment", {})
		if not appt.is_empty():
			h["appointment"] = appt
		out["held"] = h
	return out


## 图另存（它自己有 to_dict），这里只还原「人在哪、走过哪、花了多少」。
static func from_dict(d: Dictionary, p_graph: MapGraph) -> MapTravel:
	var t := MapTravel.new(p_graph, ActionClock.from_dict(d.get("clock", {})), int(d.get("current", -1)))
	for v in d.get("history", []):
		t.history.append(int(v))
	for id in d.get("arrivals", t.history):
		t.arrivals[int(id)] = true
	t.distance = int(d.get("distance", maxi(0, t.history.size() - 1)))
	t.exploration = int(d.get("exploration", 0))
	t.paid_steps = int(d.get("paid_steps", 0))
	t.new_places = maxi(0, int(d.get("new_places", 0)))
	for k in d.get("walked", []):
		t.walked[String(k)] = true
	t.appointment_used = int(d.get("appointment_used", 0))
	t.appointment_refund_countdown = int(d.get("appointment_refund_countdown", 0))
	var h = d.get("held", {})
	if h is Dictionary and not (h as Dictionary).is_empty():
		t.held = {"intent": MoveIntent.from_dict(h.get("intent", {})), "first": bool(h.get("first", false))}
		var appt = h.get("appointment", {})
		if appt is Dictionary and not (appt as Dictionary).is_empty():
			t.held["appointment"] = appt
		else:
			t.held["appointment"] = {}
	return t
#endregion
