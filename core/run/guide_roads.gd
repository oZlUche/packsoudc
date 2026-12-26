## 星路找路用的路网：每个点照「接下来怎么收钱」分成几份，同一份往后走一模一样，只问一次账。
##
## 花费全由 [WalkAhead] 算，这里不认识任何一条免费步的规矩；星路不走回头路，走过的点不必记在份里。
## [method lead] 从终点倒着量出每一份至少还要花几点，找路时超出预算的岔路当场不走
extends RefCounted

const FAR := 1 << 30

## 每一份在哪个点上；第 0 份 = 现在脚下
var nodes := PackedInt32Array()
## 每一份能走去哪：[点, 份, 花几点, 意图]，按点的编号排
var ways: Array[Array] = []

var _real: MapTravel
var _calm: MapTravel
var _walks: Array[WalkAhead] = []
var _depths := PackedInt32Array()
var _ids := {}
var _steps := {}
var _back: Array[Array] = []
var _timed := {}


func _init(travel: MapTravel) -> void:
	_real = travel.still()
	_calm = travel.still()
	_calm.step_extra = Callable()     # 看钟点多收的那几点另算，不然份数跟着钟点涨
	var start := WalkAhead.from(_calm)
	start.forget()
	_enter(travel.current_id, start, 0)
	var most := travel.graph.node_ids().size()
	var at := 0
	while at < nodes.size():
		var out: Array = []
		if _depths[at] >= most:     # 不走回头路，走不出这么多步
			ways.append(out)
			at += 1
			continue
		for intent: MoveIntent in steps_from(nodes[at]):
			var walk := _walks[at].copy()
			var before := walk.total
			walk.step(intent)
			walk.forget()
			var to := _enter(intent.to_id, walk, _depths[at] + 1)
			out.append([intent.to_id, to, walk.total - before, intent])
			_back[to].append([at, walk.total - before])
		ways.append(out)
		at += 1


## 从这个点步行一步能到哪，按编号排
func steps_from(node: int) -> Array:
	if not _steps.has(node):
		var out: Array = []
		for next in _real.graph.neighbors(node):
			var intent := MapNavigator.resolve_step(_real.graph, node, next)
			if intent != null and intent.kind == MoveIntent.STEP:
				out.append(intent)
		out.sort_custom(func(a: MoveIntent, b: MoveIntent) -> bool: return a.to_id < b.to_id)
		_steps[node] = out
	return _steps[node]


## 已经花了 [param spent] 点时，从 [param from] 这一份走 [param way] 真要花几点
func cost_of(from: int, way: Array, spent: int) -> int:
	if not _real.step_extra.is_valid():
		return way[2]
	var key := Vector3i(from, int(way[0]), spent)
	if not _timed.has(key):
		var walk := _walks[from].copy(_real)
		walk.total = _walks[0].total + spent
		var before := walk.total
		walk.step(way[3])
		_timed[key] = walk.total - before
	return _timed[key]


func least_cost_of(intent: MoveIntent) -> int:
	return _calm.least_cost_of(intent)


## 每一份到 [param target] 至少还要花几点；到不了 = [constant FAR]。别的核心不能穿过去
func lead(target: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(nodes.size())
	out.fill(FAR)
	var pending := {0: []}
	for i in nodes.size():
		if nodes[i] == target:
			out[i] = 0
			pending[0].append(i)
	var now := 0
	while not pending.is_empty():
		if not pending.has(now):
			now += 1
			continue
		for i: int in pending[now]:
			if out[i] != now or (i != 0 and blocks(nodes[i], target)):
				continue
			for way: Array in _back[i]:
				var sum := now + int(way[1])
				if sum < out[way[0]]:
					out[way[0]] = sum
					if sum == now:
						pending[now].append(way[0])     # 遍历中接着往后排，这一轮就轮到
					elif pending.has(sum):
						pending[sum].append(way[0])
					else:
						pending[sum] = [way[0]]
		pending.erase(now)
	return out


func blocks(node: int, target: int) -> bool:
	return node != target and _real.graph.get_node(node).type == &"core"


func _enter(node: int, walk: WalkAhead, depth: int) -> int:
	var key := [node, walk.outlook()]
	if not _ids.has(key):
		_ids[key] = nodes.size()
		nodes.append(node)
		_walks.append(walk)
		_depths.append(depth)
		_back.append([])
	return _ids[key]
