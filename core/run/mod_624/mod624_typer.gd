## MOD-624：环图类型分配的副本 —— 只换配额那一步：照原样跑（同样的随机调用、同样的 _can_become），逐步记下来；
## 并在补缺开始前把这一刻的图与类型留一份（证人搜索从这里出发）。
## 两个放宽开关只给证人搜索用：relax_share = 不守路线 min_share，relax_mandatory = 允许把已经是必须型的点改走。
## 都关着时 _can_become 直接走原函数。原补缺在「候选只剩本来就是这一型的点」时会原地打转不停 ——
## 副本走到这一步就停下记「卡住」，之前每一步的随机调用都与原函数相同。
class_name Mod624Typer
extends RingTypeAssigner

var relax_share := false
var relax_mandatory := false
## 补缺前一刻：{ring -> {types: {id: type}, counts: {type: n}}}，另有 rng_state
var before := {}
var before_rng := 0
## 逐步：{ring, phase（减 / 补）, type, pool, pick, self（挑中的本来就是这一型）}
var steps: Array = []
## 补缺结束时仍缺的：[{ring, type, have, min, why（无候选 / 卡住）}]
var short: Array = []
## 头一个出缺口（或卡住）那一环补缺开始那一刻，全图各点类型 {id: type}
var ring_start := {}
var _fill_start := {}
## 原函数会不会在这里卡死（候选只剩同型点）
var stalled := false
var stall_at := {}
## 只跑到配额这一步就停（证人用：后面的覆盖、相邻、撤离点不跑）
var stop_after_quota := false
var reached_quota := false


## 手摆小图用：只做 assign 的开头（路线索引、环计数、固定点），不跑任何一步
func prime(g: MapGraph, cfg: RingMapConfig, rng: RandomNumberGenerator) -> void:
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


func fix(id: int) -> void:
	_fixed[id] = true


func graph() -> MapGraph:
	return _g


func config() -> RingMapConfig:
	return _cfg


func ring_ids(r: int) -> Array[int]:
	return _ring_ids(r)


func count_in(r: int, type: String) -> int:
	return _count_in_ring(r, type)


func quota_of(r: int, type: String) -> Vector2i:
	return _quota(r, type)


func is_fixed(id: int) -> bool:
	return _fixed.has(id)


func is_mandatory(type: String) -> bool:
	return _mandatory.has(type)


## 改一个点的类型（证人搜索与回退都走它，计数跟着变）
func put(id: int, type: StringName) -> void:
	_put_type(id, type, false)


## 这一刻能不能把 id 改成 type：开关都关着就是原函数
func can(id: int, type: StringName) -> bool:
	return _can_become(id, type)


func _enforce_quota() -> void:
	reached_quota = true
	before = {}
	before_rng = _rng.state
	for r in range(_cfg.ring_count(), 0, -1):
		var types := {}
		for id in _ring_ids(r):
			types[id] = _g.get_node(id).type
		before[r] = {"types": types, "counts": (_counts.get(r, {}) as Dictionary).duplicate()}
	quota_steps()


## 原 _enforce_quota 的照抄：多出来的减到上限、缺的从本环补；随机调用一次不多一次不少。
## 补的时候候选里只剩本来就是这一型的点 = 原函数会原地打转不停，这里停下记卡住。
func quota_steps() -> void:
	for r in range(_cfg.ring_count(), 0, -1):
		var spec := _cfg.spec_for_ring(r)
		if spec == null or spec.quota.is_empty():
			continue
		var ring_ids_ := _ring_ids(r)
		for t in _sorted_keys(spec.quota):
			var lim := _quota(r, t)
			while _count_in_ring(r, t) > lim.y:
				var victim := _pick_of_type(ring_ids_, t)
				if victim < 0:
					break
				var alt := _replacement_type(victim, [t])
				if alt == &"":
					break
				steps.append({"ring": r, "phase": "减", "type": t, "pool": 0, "pick": victim, "to": String(alt), "self": false})
				_put_type(victim, alt, false)
		_fill_start = {}
		for id in _g.node_ids():
			_fill_start[id] = _g.get_node(id).type
		for t in _sorted_keys(spec.quota):
			var lim := _quota(r, t)
			while _count_in_ring(r, t) < lim.x:
				var pool: Array[int] = []
				var other := 0
				for id in ring_ids_:
					if _can_become(id, StringName(t)):
						pool.append(id)
						if _g.get_node(id).type != StringName(t):
							other += 1
				if pool.is_empty():
					if ring_start.is_empty():
						ring_start = _fill_start
					short.append({"ring": r, "type": t, "have": _count_in_ring(r, t), "min": lim.x, "why": "无候选"})
					break
				if other == 0:
					if ring_start.is_empty():
						ring_start = _fill_start
					stalled = true
					stall_at = {"ring": r, "type": t, "have": _count_in_ring(r, t), "min": lim.x, "pool": pool.size()}
					short.append({"ring": r, "type": t, "have": _count_in_ring(r, t), "min": lim.x, "why": "卡住"})
					return
				var pick := pool[_rng.randi_range(0, pool.size() - 1)]
				steps.append({"ring": r, "phase": "补", "type": t, "pool": pool.size(), "pick": pick,
					"to": t, "self": _g.get_node(pick).type == StringName(t)})
				_put_type(pick, StringName(t), false)


func _enforce_coverage() -> void:
	if stop_after_quota or stalled:
		return
	super._enforce_coverage()


func _enforce_adjacency() -> void:
	if stop_after_quota or stalled:
		return
	super._enforce_adjacency()


func _place_extracts() -> void:
	if stop_after_quota or stalled:
		return
	super._place_extracts()


func _assign_material_kinds() -> void:
	if stop_after_quota or stalled:
		return
	super._assign_material_kinds()


func _calibrate_routes() -> void:
	if stop_after_quota or stalled:
		return
	super._calibrate_routes()


func _write_route_scores() -> void:
	if stop_after_quota or stalled:
		return
	super._write_route_scores()


## 开关都关 = 原函数；开了哪个就只跳过哪一条，其余照原样逐条问
func _can_become(id: int, type: StringName, from_mandatory: bool = false) -> bool:
	if not relax_share and not relax_mandatory:
		return super._can_become(id, type, from_mandatory)
	if _fixed.has(id):
		return false
	var n := _g.get_node(id)
	if n.type == type:
		return true
	if not from_mandatory and not relax_mandatory and _mandatory.has(String(n.type)):
		return false
	var t := String(type)
	if type == &"extract" and (_mandatory.has(String(n.type)) or _haven.has(String(n.type))):
		return false
	if type == &"extract" and n.zone != 0:
		return false
	var r := _ring(id)
	if _count_in_ring(r, t) >= _quota(r, t).y:
		return false
	var old := String(n.type)
	if _count_in_ring(r, old) <= _quota(r, old).x:
		return false
	if n.danger > _cfg.no_haven_in_danger_above and _haven.has(t):
		return false
	if _absorbed(id) and _mandatory.has(t):
		return false
	if not relax_share and not _share_allows_leaving(id, old):
		return false
	for other in _g.neighbors(id):
		if MapNodeTypes.pair_forbidden(_cfg.no_adjacent, type, _g.get_node(other).type):
			return false
	return true


## 这一条拦的是哪一条（给拒因用）：按原函数的顺序逐条问，返回第一条不过的名字；能改返回空
func why_not(id: int, type: StringName) -> String:
	if _fixed.has(id):
		return "固定点"
	var n := _g.get_node(id)
	if n.type == type:
		return ""
	if not relax_mandatory and _mandatory.has(String(n.type)):
		return "已是必须型"
	var t := String(type)
	if type == &"extract" and (_mandatory.has(String(n.type)) or _haven.has(String(n.type))):
		return "撤离点不盖必须型"
	if type == &"extract" and n.zone != 0:
		return "撤离点不进高危区"
	var r := _ring(id)
	if _count_in_ring(r, t) >= _quota(r, t).y:
		return "新类型到上限"
	var old := String(n.type)
	if _count_in_ring(r, old) <= _quota(r, old).x:
		return "旧类型到下限"
	if n.danger > _cfg.no_haven_in_danger_above and _haven.has(t):
		return "高危不放喘气处"
	if _absorbed(id) and _mandatory.has(t):
		return "被吸收的路线点"
	if not relax_share and not _share_allows_leaving(id, old):
		return "路线最低占比"
	for other in _g.neighbors(id):
		if MapNodeTypes.pair_forbidden(_cfg.no_adjacent, type, _g.get_node(other).type):
			return "禁止相邻"
	return ""


## 终态用：不看计数与邻居，只看这个点本身能不能从 orig 换成 type（固定、必须型保护、撤离、高危喘气、吸收）
func static_ok(id: int, orig: String, type: StringName) -> bool:
	if _fixed.has(id):
		return false
	if orig == String(type):
		return true
	var n := _g.get_node(id)
	if not relax_mandatory and _mandatory.has(orig):
		return false
	if type == &"extract" and (_mandatory.has(orig) or _haven.has(orig) or n.zone != 0):
		return false
	if n.danger > _cfg.no_haven_in_danger_above and _haven.has(String(type)):
		return false
	if _absorbed(id) and _mandatory.has(String(type)):
		return false
	return true


## 终态用：经过 ids 里某个点的路线，此刻 min_share 都守住了没（同原函数的分母：只算独占、不固定、不是喘气处与撤离点的点）
func shares_ok(ids: Array) -> bool:
	if relax_share:
		return true
	var touched := {}
	for id in ids:
		for i in _routes_of.get(int(id), []):
			touched[int(i)] = true
	for i in touched:
		var style := _cfg.style_by_id(StringName(_g.routes[i].get("style", "")))
		if style == null or style.min_share.is_empty():
			continue
		var pool := 0
		var have := {}
		for other in (_g.routes[i]["node_ids"] as Array):
			var o := int(other)
			if (_routes_of[o] as Array).size() != 1 or _fixed.has(o):
				continue
			var ty := String(_g.get_node(o).type)
			if _haven.has(ty) or ty == "extract":
				continue
			pool += 1
			have[ty] = int(have.get(ty, 0)) + 1
		for k in style.min_share:
			if float(have.get(k, 0)) < float(style.min_share[k]) * float(pool) - 1e-6:
				return false
	return true


## 终态用：此刻有没有禁止相邻的一对碰在一起（只看 ids 这些点）
func adjacency_ok(ids: Array) -> bool:
	for id in ids:
		for other in _g.neighbors(int(id)):
			if MapNodeTypes.pair_forbidden(_cfg.no_adjacent, _g.get_node(int(id)).type, _g.get_node(other).type):
				return false
	return true


## 原函数本身（只在副本判定不会卡住时调，比对用）
func _enforce_quota_original() -> void:
	super._enforce_quota()
