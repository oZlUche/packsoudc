## 先算后走：在副本上照 [method MapTravel.apply] 一步一步算钟，不改真的那一局、不抽随机数。
##
## 画路和浮窗（[ActionPreview]）、占星师的星路（StarGuide）、探险日志袋、锁着的仓库找退路都用这一份：
## 免费步只免剩下的几次、校钟室欠的头两步还、拨回倒计时的那几步，都在这里记，别处不另记。
## 走一步的花费多了一样会变的，只在 [method step] 里接上
class_name WalkAhead
extends RefCounted

## 走到这里时的行动钟
var total := 0
## 走了几步
var gone := 0
var paid := 0
var places := 0
var cuts := 0
var stars := 0
var backs := 0
## 配重扣抵过几次超重
var spares := 0
## 步行过几段（途经的点也各算一段）
var foot := 0
## 走过的路段（不含以前走过的）
var trod := {}
## 星轨一共少花的
var star_cut := 0
## 走到过的点（连同以前到过的）
var seen := {}
## 已经用掉「往前走」的点
var signs := {}
## 校钟室还欠着的，一步还一份
var debt: Array[int] = []
## 拨回的倒计时
var refund := 0

var _from := 0
var _travel: MapTravel
var _run: RunState
var _cd: CountdownModule
var _road := {}
var _appointments := 0


## 从现在脚下起。[param run] 不给就只算行动点，不算倒计时
static func from(travel: MapTravel, run: RunState = null) -> WalkAhead:
	var w := WalkAhead.new()
	w._travel = travel
	w.total = travel.clock.total if travel.clock != null else 0
	w._from = w.total
	w.paid = travel.paid_steps
	w.places = travel.new_places
	w.seen = travel.arrivals.duplicate()
	if travel.debt_parts.is_valid():
		w.debt.assign(travel.debt_parts.call())
	w._run = run
	if run != null:
		w._cd = CountdownModule.of(run)
		w._road = RoleRun.of(run).step_state(run)
		w._appointments = travel.appointment_used
	return w


## [param travel] 不给就还照原来那份规矩算
func copy(travel: MapTravel = null) -> WalkAhead:
	var w := WalkAhead.new()
	w.total = total
	w.gone = gone
	w.paid = paid
	w.places = places
	w.cuts = cuts
	w.stars = stars
	w.backs = backs
	w.spares = spares
	w.foot = foot
	w.trod = trod.duplicate()
	w.star_cut = star_cut
	w.refund = refund
	w._from = _from
	w._travel = travel if travel != null else _travel
	w._run = _run
	w._cd = _cd
	w._appointments = _appointments
	w.seen = seen.duplicate()
	w.signs = signs.duplicate()
	w.debt = debt.duplicate()
	w._road = _road.duplicate(true)
	return w


## 往后每一步怎么收钱，只看这几样：两份账的 outlook 一样，接着走同样的路就花一样多（没到过的点、没用过的牌子也一样时）。
## [method step] 多记一样，这里也要多一样；不会再变的数收成同一个，免得同样的账分成许多份
func outlook() -> Array:
	var every := _travel.free_step_every
	var turn := maxi(1, _travel.slow_every) * (2 if _travel.step_waive.is_valid() else 1)
	return [mini(paid, every) if every > 0 else paid % turn, mini(places, maxi(0, _travel.new_place_every - 1)), cuts, StarRoad.fold(_travel.graph, stars),
		mini(gone, int(_travel.steps_given.call())) if _travel.steps_given.is_valid() else 0, backs, debt.duplicate(), spares, foot % _travel.extra_every if _travel.extra_every > 0 else 0]


## 不走回头路时，预览里走过的点和用过的牌子往后都碰不到，忘掉，复制起来也轻。
## 真到过的点 [method MapTravel.quote] 自己会查；忘掉以后 [method step] 报的探索数不能用
func forget() -> void:
	seen.clear()
	trod.clear()
	signs.clear()


## 走一步，返回 [method MapTravel.quote] 的账单；多两项：`debt` = 这一步还校钟的，`exploration` = 这一步的探索
func step(intent: MoveIntent) -> Dictionary:
	_travel.suppose(seen, trod)
	var bill := _travel.quote(intent, paid, places, seen, total, cuts, stars, gone, backs, signs, spares, foot)
	_travel.suppose()
	MapTravel.tread(intent, trod)
	if intent.kind == MoveIntent.STEP:
		foot += intent.passes_through.size() + 1
	spares += int(bill.spared)
	if bill.get("sign", false):
		signs[intent.from_id] = true
	gone += 1
	paid = int(bill.paid)
	places = int(bill.new_places)
	cuts += int(bill.cut)
	stars = int(bill.stars)
	star_cut += int(bill.star_cut)
	backs = int(bill.backs)
	var start := total
	total += int(bill.actions)
	if _cd != null:
		_give_back(intent, start, int(bill.actions))
	var repay := BellModule.due(debt, intent)
	debt.assign(repay[1])
	total += int(repay[0])
	bill["debt"] = int(repay[0])
	bill["exploration"] = MapTravel.register_arrival(intent, seen)
	return bill


## 原地花掉的
func wait(n: int) -> void:
	total += n


## 一共花几点行动钟
func actions() -> int:
	return total - _from


## 倒计时一共扣几（累计多扣、向下取整，减去拨回的）；没有倒计时 = -1
func countdown() -> int:
	return maxi(0, _cd.spent_delta(_from, total) - refund) if _cd != null and _cd.has_countdown() else -1


## 轻装赶路、归途、赴约拨回的：和真走一样只看这一步本身，不看还的钟
func _give_back(intent: MoveIntent, start: int, cost: int) -> void:
	var ticket := _cd.road_quote(intent, not seen.has(intent.to_id), start, total, _road)
	if not ticket.is_empty():
		refund += maxi(0, RoleRun.of(_run).step_commit(_road, ticket))
	var dest := _travel.graph.get_node(intent.to_id)
	if cost > 0 and _cd.has_countdown() and dest != null and intent.kind == MoveIntent.STEP and dest.state == MapNode.State.UNVISITED and not seen.has(intent.to_id) \
			and dest.content != null and dest.content.get("recharted", false) == true and _appointments < _cd.appointment_rank():
		refund += _cd.spent_delta(start, total)
		_appointments += 1
