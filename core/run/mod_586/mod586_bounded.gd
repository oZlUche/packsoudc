## MOD-586：环图类型分配的有界副本。只换掉配额那一步：选法、候选池、随机流用法与原来一字不差，
## 另外算一份「排除本来就是该类型的点」的有效候选，逐次记账，并在原循环会原地打转时合法退出。
## 正式的 [RingTypeAssigner] 不动；bounded 为假时直接走原来的配额步骤（拿来对照）。
class_name Mod586Bounded
extends RingTypeAssigner

## 退出原因
const DONE := "补够"
const EMPTY := "候选为空"
const ONLY_SAME := "只有原类型"
const CAPPED := "达到有界上限"

## 真：走本卡的有界副本；假：走原来的配额步骤
var bounded := true
## 副本单个循环最多抽几次（只管副本，正式循环不加上限）
var cap := 4096
## 每次抽取一行：{ring, type, step, deficit, pool, eff, pick, took, next_pool, next_eff, dropped}
var trace: Array = []
## 每个补缺循环一行：{ring, type, need, start, got, exit, steps, noop, draws, contended, adjacent_drops, tags}
var loops: Array = []
## 配额那一步一共抽了几次随机数（含超上限那半）
var draws := 0
## 配额那一步里补缺改过的点：id → 改成的类型
var _filled: Dictionary = {}


## 照 assign 开头那几行把字段摆好，不往下走（小图遍历用）
func prepare(g: MapGraph, cfg: RingMapConfig, rng: RandomNumberGenerator) -> void:
	_g = g
	_cfg = cfg
	_rng = rng
	_fixed = {}
	_assigned = {}
	_haven = _sorted_keys(cfg.coverage)
	_mandatory = []
	for t in cfg.mandatory_types:
		_mandatory.append(String(t))
	_index_routes()
	_by_ring = {}
	_counts = {}
	for id in g.node_ids():
		var r := _ring(id)
		if not _by_ring.has(r):
			_by_ring[r] = [] as Array[int]
			_counts[r] = {}
		(_by_ring[r] as Array[int]).append(id)
		_bump(r, String(g.get_node(id).type), 1)
	for id in g.goal_ids:
		_fixed[id] = true
	for id in g.entry_ids:
		_put_type(id, &"spawn", true)


## 只跑配额那一步（小图用，先 prepare）
func quota_only() -> void:
	_enforce_quota()


func _enforce_quota() -> void:
	if not bounded:
		super._enforce_quota()
		return
	for r in range(_cfg.ring_count(), 0, -1):
		var spec := _cfg.spec_for_ring(r)
		if spec == null or spec.quota.is_empty():
			continue
		var ring_ids := _ring_ids(r)
		for t in _sorted_keys(spec.quota):
			var lim := _quota(r, t)
			while _count_in_ring(r, t) > lim.y:
				var before := _rng.state
				var victim := _pick_of_type(ring_ids, t)
				if _rng.state != before:
					draws += 1
				if victim < 0:
					break
				var alt := _replacement_type(victim, [t])
				if alt == &"":
					break
				_put_type(victim, alt, false)
		for t in _sorted_keys(spec.quota):
			_fill(r, t, ring_ids)


## 一个类型的补缺循环。抽法照原样：pool 含本来就是该类型的点，下标在整个 pool 上抽
func _fill(r: int, t: String, ring_ids: Array[int]) -> void:
	var lim := _quota(r, t)
	var row := {"ring": r, "type": t, "need": lim.x, "start": _count_in_ring(r, t), "got": 0, "exit": DONE,
		"steps": 0, "noop": 0, "draws": 0, "contended": [], "adjacent_drops": 0, "tags": []}
	if _count_in_ring(r, t) >= lim.x:
		row.got = _count_in_ring(r, t)
		return
	var pool := pool_of(ring_ids, t)
	var eff := eff_of(pool, t)
	while _count_in_ring(r, t) < lim.x:
		if pool.is_empty():
			row.exit = EMPTY
			break
		if eff.is_empty():
			row.exit = ONLY_SAME     # 原循环在这里会一直抽本来就是该类型的点，个数不再变
			break
		if int(row.steps) >= cap:
			row.exit = CAPPED
			break
		var deficit := lim.x - _count_in_ring(r, t)
		var pick: int = pool[_rng.randi_range(0, pool.size() - 1)]
		draws += 1
		row.draws = int(row.draws) + 1
		row.steps = int(row.steps) + 1
		var took := _g.get_node(pick).type != StringName(t)
		_put_type(pick, StringName(t), false)
		if took:
			_filled[pick] = t
		else:
			row.noop = int(row.noop) + 1
		var next_pool := pool_of(ring_ids, t)
		var next_eff := eff_of(next_pool, t)
		var dropped: Array = []
		for id in eff:
			if id != pick and not next_eff.has(id):
				var why := why_not(id, StringName(t))
				dropped.append([id, why])
				if why == "禁邻":
					row.adjacent_drops = int(row.adjacent_drops) + 1
		trace.append({"ring": r, "type": t, "step": row.steps, "deficit": deficit, "pool": pool, "eff": eff,
			"pick": pick, "took": took, "next_pool": next_pool, "next_eff": next_eff, "dropped": dropped})
		pool = next_pool
		eff = next_eff
	row.got = _count_in_ring(r, t)
	if row.exit != DONE:
		# 抢用：本环里被别的配额类型补走、现在因为「已是必须型」改不动的点
		for id in ring_ids:
			if _filled.has(id) and String(_filled[id]) != t and why_not(id, StringName(t)) == "必须型":
				(row.contended as Array).append(id)
	var tags: Array = []
	if row.exit == ONLY_SAME:
		tags.append("只有原类型")
	if int(row.noop) > 0 and row.exit != ONLY_SAME:
		tags.append("尚有可改点但本次没进展")
	elif int(row.noop) > 0:
		tags.append("没进展后只剩原类型")
	if not (row.contended as Array).is_empty():
		tags.append("多个类型抢最后一处")
	if int(row.adjacent_drops) > 0:
		tags.append("动态禁邻")
	row.tags = tags
	loops.append(row)


## 原循环的候选：本环里 _can_become 的点（含本来就是该类型的）
func pool_of(ring_ids: Array[int], t: String) -> Array[int]:
	var pool: Array[int] = []
	for id in ring_ids:
		if _can_become(id, StringName(t)):
			pool.append(id)
	return pool


## 排除同型点后的有效候选
func eff_of(pool: Array[int], t: String) -> Array[int]:
	var eff: Array[int] = []
	for id in pool:
		if _g.get_node(id).type != StringName(t):
			eff.append(id)
	return eff


## 本卡自己说一个点为什么改不成 type（顺序照 _can_become）；能改返回空，本来就是返回「同型」
func why_not(id: int, type: StringName) -> String:
	if _fixed.has(id):
		return "固定"
	var n := _g.get_node(id)
	if n.type == type:
		return "同型"
	if _mandatory.has(String(n.type)):
		return "必须型"
	var t := String(type)
	if type == &"extract" and (_mandatory.has(String(n.type)) or _haven.has(String(n.type))):
		return "撤离点不盖"
	if type == &"extract" and n.zone != 0:
		return "撤离点不进高危"
	var r := _ring(id)
	if _count_in_ring(r, t) >= _quota(r, t).y:
		return "新类型满"
	var old := String(n.type)
	if _count_in_ring(r, old) <= _quota(r, old).x:
		return "旧类型到下限"
	if n.danger > _cfg.no_haven_in_danger_above and _haven.has(t):
		return "高危不放喘气处"
	if _absorbed(id) and _mandatory.has(t):
		return "路线吸收"
	if not _share_allows_leaving(id, old):
		return "路线占比"
	for other in _g.neighbors(id):
		if MapNodeTypes.pair_forbidden(_cfg.no_adjacent, type, _g.get_node(other).type):
			return "禁邻"
	return ""


## 小图遍历：按原来的顺序（环从外往里、类型按名字）只用 _can_become 允许的改法，问能不能把下限都补够。
## 返回 {result: 有解/无解/未决, states, plan}；budget 是访问状态数上限（超了就是未决）
func brute(budget: int) -> Dictionary:
	var pairs: Array = []
	for r in range(_cfg.ring_count(), 0, -1):
		var spec := _cfg.spec_for_ring(r)
		if spec == null:
			continue
		for t in _sorted_keys(spec.quota):
			pairs.append([r, t])
	var box := {"states": 0, "over": false, "seen": {}, "plan": []}
	var ok := _dfs(pairs, 0, budget, box)
	var res := "有解" if ok else ("未决" if box.over else "无解")
	return {"result": res, "states": int(box.states), "plan": box.plan}


func _dfs(pairs: Array, k: int, budget: int, box: Dictionary) -> bool:
	while k < pairs.size() and _count_in_ring(int(pairs[k][0]), String(pairs[k][1])) >= _quota(int(pairs[k][0]), String(pairs[k][1])).x:
		k += 1
	if k >= pairs.size():
		return true
	var key := "%d|%s" % [k, _types_key()]
	if (box.seen as Dictionary).has(key):
		return false
	if int(box.states) >= budget:
		box.over = true
		return false
	box.states = int(box.states) + 1
	(box.seen as Dictionary)[key] = true
	var r := int(pairs[k][0])
	var t := String(pairs[k][1])
	for id in _ring_ids(r):
		if _g.get_node(id).type == StringName(t) or not _can_become(id, StringName(t)):
			continue
		var old := _g.get_node(id).type
		_put_type(id, StringName(t), false)
		(box.plan as Array).append(id)
		if _dfs(pairs, k, budget, box):
			return true
		(box.plan as Array).pop_back()
		_put_type(id, old, false)
		if box.over:
			return false
	return false


func _types_key() -> String:
	var parts: PackedStringArray = []
	for id in _g.node_ids():
		parts.append(String(_g.get_node(id).type))
	return ",".join(parts)
