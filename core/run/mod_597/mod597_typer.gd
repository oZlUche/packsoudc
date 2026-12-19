## MOD-597 类型分配的独立副本：配额那一步照宿主 _enforce_quota 逐句重写，每改一次型记一行；其余各步原样调父类。
## - 每次改型记：第几次、超额 / 补缺、环、类型、改的点、原类型 → 新类型、这一次的合法候选、改前改后的随机状态；
## - check_each：配额前与每次改型后，问一次「休息与商店这时还能不能同时满足覆盖」（完整搜索，节点预算内；不动图、不动随机数）；
## - swap_at / swap_to：第 swap_at 次改型照样抽一次随机数（随机流不变），只把选中的点换成 swap_to（须是那一次的合法候选），
##   后面的配额、覆盖、相邻、撤离、材料、校准全按宿主原样往下走。
## 合法候选：超额时 = 本环该类型的非固定点里、有可替换类型的；补缺时 = 宿主的候选池（_can_become 答应的）。
class_name Mod597Typer
extends RingTypeAssigner

var swap_at := -1
var swap_to := -1
## 小图遍举：{第几次改型: 换成哪个点}（与 swap_at 同一规矩，可多次）
var plan := {}
## 换的那一次实际换成了没有（swap_to 不在合法候选里就不换，记 swap_refused）
var swapped := false
var swap_refused := false
var check_each := false
## 只要配额结束那一刻的可行性（全树用）
var quota_feas := false
## 构造：进配额前先把这些点改成指定类型（{id: type}），用来在真实拓扑上让喘气处超配额
var inject := {}
## 完整搜索每问最多展开几个节点；超了 = 未知
var budget := 4000
## 每次改型：{i, phase, ring, t, id, from, to, cands, state_before, state_after, feas}
var changes: Array = []
## 进配额前：{types, state, feas}；配额结束（覆盖前）；覆盖后；全部结束
var at_entry := {}
var at_quota := {}
var after_cov := {}
var at_end := {}
var quota_us := 0
var cov_us := 0
var check_us := 0
var _nodes := 0
var _stuck: Array = []


#region 宿主同一写法的配额（多了记录与替换）
func _enforce_quota() -> void:
	for id in inject:
		_put_type(int(id), StringName(inject[id]), false)
	at_entry = _snap(true)
	var t0 := Time.get_ticks_usec()
	var c0 := check_us
	for r in range(_cfg.ring_count(), 0, -1):
		var spec := _cfg.spec_for_ring(r)
		if spec == null or spec.quota.is_empty():
			continue
		var ring_ids := _ring_ids(r)
		for t in _sorted_keys(spec.quota):
			var lim := _quota(r, t)
			while _count_in_ring(r, t) > lim.y:
				var pool: Array[int] = []
				for id in ring_ids:
					if not _fixed.has(id) and _g.get_node(id).type == StringName(t):
						pool.append(id)
				if pool.is_empty():
					break
				var s0 := _rng.state
				var victim := pool[_rng.randi_range(0, pool.size() - 1)]
				var cands: Array[int] = []
				for id in pool:
					if _replacement_type(id, [t]) != &"":
						cands.append(id)
				victim = _maybe_swap(victim, cands)
				var alt := _replacement_type(victim, [t])
				if alt == &"":
					break
				var from := String(_g.get_node(victim).type)
				_put_type(victim, alt, false)
				_log("over", r, t, victim, from, String(alt), pool, cands, s0)
		for t in _sorted_keys(spec.quota):
			var lim := _quota(r, t)
			while _count_in_ring(r, t) < lim.x:
				var pool: Array[int] = []
				for id in ring_ids:
					if _can_become(id, StringName(t)):
						pool.append(id)
				if pool.is_empty():
					break
				var s0 := _rng.state
				var pick := pool[_rng.randi_range(0, pool.size() - 1)]
				pick = _maybe_swap(pick, pool)
				var from := String(_g.get_node(pick).type)
				_put_type(pick, StringName(t), false)
				_log("under", r, t, pick, from, t, pool, pool, s0)
	quota_us = Time.get_ticks_usec() - t0 - (check_us - c0)
	at_quota = _snap(true)


func _maybe_swap(chosen: int, cands: Array[int]) -> int:
	var want := swap_to if changes.size() == swap_at else int(plan.get(changes.size(), -1))
	if want < 0:
		return chosen
	if not cands.has(want):
		swap_refused = true
		return chosen
	swapped = swapped or want != chosen
	return want


func _log(phase: String, r: int, t: String, id: int, from: String, to: String, pool: Array[int], cands: Array[int], s0: int) -> void:
	var row := {"i": changes.size(), "phase": phase, "ring": r, "t": t, "id": id, "from": from, "to": to, "pool": pool.duplicate(), "cands": cands.duplicate(),
		"state_before": s0, "state_after": _rng.state, "swapped": changes.size() == swap_at or plan.has(changes.size())}
	if check_each:
		row["feas"] = feasible()
	changes.append(row)
#endregion


func _enforce_coverage() -> void:
	var t0 := Time.get_ticks_usec()
	super()
	cov_us = Time.get_ticks_usec() - t0
	after_cov = _snap(false)


func _calibrate_routes() -> void:
	super()
	at_end = _snap(false)


#region 覆盖能不能同时满足（只读）
## {types, state, uncovered, feas?}
func _snap(with_feas: bool) -> Dictionary:
	var types := {}
	for id in _g.node_ids():
		types[id] = String(_g.get_node(id).type)
	var unc := {}
	for t in _haven:
		unc[t] = uncovered(t)
	var out := {"types": types, "state": _rng.state, "uncovered": unc}
	if with_feas and (check_each or quota_feas or swap_at >= 0):
		out["feas"] = feasible()
		var whys: Array = []
		for st: Dictionary in out["feas"]["stuck"]:
			whys.append({"t": st["t"], "u": st["u"], "why": why_stuck(int(st["u"]), String(st["t"]))})
		out["why"] = whys
	return out


## 完整搜索：从现在的图起，只把点改成休息 / 商店（宿主 _can_become 现问），能否让两类覆盖都满足。
## 结果 found / none / budget（未知）；stuck = 先卡死的超距点与它的类型；搜完把图、计数、已分配标记全部还原，不碰随机数
func feasible() -> Dictionary:
	var t0 := Time.get_ticks_usec()
	_nodes = 0
	_stuck = []
	var s0 := _rng.state
	var before := str(_snap_types())
	var ok := _dfs()
	var res := "found" if ok else ("budget" if _nodes >= budget else "none")
	var clean := str(_snap_types()) == before and _rng.state == s0
	check_us += Time.get_ticks_usec() - t0
	return {"res": res, "nodes": _nodes, "stuck": _stuck.duplicate(), "clean": clean, "us": Time.get_ticks_usec() - t0}


func _snap_types() -> Array:
	var out: Array = []
	for id in _g.node_ids():
		out.append(String(_g.get_node(id).type))
	return out


func _dfs() -> bool:
	if _nodes >= budget:
		return false
	_nodes += 1
	for t in _haven:
		var unc := uncovered(t)
		if unc.is_empty():
			continue
		var bu := -1
		var bc: Array[int] = []
		for u in unc:
			var c := cands_for(u, t)
			if bu < 0 or c.size() < bc.size():
				bu = u
				bc = c
			if bc.is_empty():
				break
		if bc.is_empty():
			var key := {"t": t, "u": bu}
			if _stuck.size() < 6 and not _stuck.has(key):
				_stuck.append(key)
			return false
		for id in bc:
			var old := _g.get_node(id).type
			var had := _assigned.has(id)
			_put_type(id, StringName(t), false)
			var ok := _dfs()
			_put_type(id, old, false)
			if not had:
				_assigned.erase(id)
			if ok:
				return true
			if _nodes >= budget:
				return false
		return false
	return true


## 这个点为什么不能改成 t（与宿主 _can_become 同一次序，第一条不过的原因；空 = 能）
func why_not(id: int, t: String) -> String:
	if _fixed.has(id):
		return "固定点"
	var n := _g.get_node(id)
	if String(n.type) == t:
		return ""
	if _mandatory.has(String(n.type)):
		return "已是必须型 " + String(n.type)
	var r := _ring(id)
	if _count_in_ring(r, t) >= _quota(r, t).y:
		return "本环 %s 已到上限" % t
	var old := String(n.type)
	if _count_in_ring(r, old) <= _quota(r, old).x:
		return "本环 %s 已到下限" % old
	if n.danger > _cfg.no_haven_in_danger_above and _haven.has(t):
		return "高危区"
	if _absorbed(id) and _mandatory.has(t):
		return "被吸收的路线点"
	if not _share_allows_leaving(id, old):
		return "路线比例"
	for other in _g.neighbors(id):
		if MapNodeTypes.pair_forbidden(_cfg.no_adjacent, StringName(t), _g.get_node(other).type):
			return "禁止相邻"
	return ""


## 卡死的超距点 u：它 k 步之内每个点不能改成 t 的原因计数
func why_stuck(u: int, t: String) -> Dictionary:
	var out := {}
	for id in MapNavigator.within_steps(_g, u, int(_cfg.coverage[t])):
		var why := why_not(int(id), t)
		if why != "":
			out[why] = int(out.get(why, 0)) + 1
	return out


## 还超距的点（高危区里的不算），按 id 排
func uncovered(t: String) -> Array[int]:
	var k := int(_cfg.coverage[t])
	var dist := MapNavigator.distances_to_type(_g, StringName(t))
	var out: Array[int] = []
	for id in _g.node_ids():
		if int(dist.get(id, 1 << 20)) > k and _needs_haven(_g.get_node(id)):
			out.append(id)
	out.sort()
	return out


## 能盖住 u 的合法候选（u 的 k 步之内、现在不是 t、_can_become 答应），按 id 排
func cands_for(u: int, t: String) -> Array[int]:
	var out: Array[int] = []
	for id in MapNavigator.within_steps(_g, u, int(_cfg.coverage[t])):
		if _g.get_node(int(id)).type != StringName(t) and _can_become(int(id), StringName(t)):
			out.append(int(id))
	out.sort()
	return out
#endregion


#region 小图：只做准备，再单跑配额 + 判覆盖
func prepare(g: MapGraph, cfg: RingMapConfig, rng: RandomNumberGenerator, fixed: Array = []) -> void:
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
	for id in fixed:
		_fixed[int(id)] = true


## 准备好之后只跑配额；返回配额结束时的覆盖可行性
func quota_only() -> Dictionary:
	_enforce_quota()
	return feasible()


## 子集暴力（与完整搜索不同的走法）：配额结束时每个超距点的合法候选各是一项，逐个子集写上去（每写一个都重问合法），
## 看两类覆盖是否都满足；项数超过 cap 记 skipped。写完都还原
func brute(cap: int = 18) -> String:
	var seen := {}
	var items: Array = []
	for t in _haven:
		for u in uncovered(t):
			for id in cands_for(u, t):
				var key := "%d:%s" % [id, t]
				if not seen.has(key):
					seen[key] = true
					items.append([id, t])
	if items.size() > cap:
		return "skipped"
	var res := "none"
	for mask in range(1 << items.size()):
		var done: Array = []
		var legal := true
		for j in items.size():
			if mask & (1 << j) == 0:
				continue
			var id: int = items[j][0]
			var t: String = items[j][1]
			if _g.get_node(id).type != StringName(t) and not _can_become(id, StringName(t)):
				legal = false
				break
			done.append([id, _g.get_node(id).type, _assigned.has(id)])
			_put_type(id, StringName(t), false)
		var hit := legal
		if hit:
			for t in _haven:
				if not uncovered(t).is_empty():
					hit = false
					break
		done.reverse()
		for d in done:
			_put_type(int(d[0]), d[1], false)
			if not bool(d[2]):
				_assigned.erase(int(d[0]))
		if hit:
			res = "found"
			break
	return res
#endregion
