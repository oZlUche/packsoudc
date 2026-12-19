## MOD-587 类型分配的独立副本：只换覆盖补位这一步，其余各步原样调父类。
## mode：
## - orig：照原贪心（与宿主 _enforce_coverage 同一写法），逐次记选点 —— 用来先重放、核对与原图一致；
## - undo：同原贪心，但某一类的某一个原选点不许再选（= 撤回那一次、从那里起重选；之前各步选的不变）；
## - mrv：最少候选优先 —— 每轮先找剩余合法选择最少的超距点，在它的候选里挑能盖住最多超距点的；
## - brute：缩小后的暴力 —— 配额结束时每个超距点的合法候选（点, 类型）各是一项，逐个子集按 id 次序写上去（每写一个都重问合法），
##   看两类覆盖是否都满足；与 dfs 用不同的走法互相核对。项数超过 brute_cap 不做（brute_result = skipped）；
## - dfs：完整搜索（每层都先找候选最少的超距点，逐个候选试），节点预算内走完 = 这张图在这一刻真无解。
## 合法 = 宿主 _can_become 现问：固定点、必须型不盖、配额上下限、高危区、被吸收的路线点、路线比例（min_share）、禁止相邻，
## 每选一个点都重算；两类覆盖每轮都按现图重算。道路与之前各步的占位一律不动。
class_name Mod587Typer
extends RingTypeAssigner

var mode := "orig"
## undo：{类型: 不许再选的点}
var ban := {}
## dfs：最多展开几个节点
var budget := 20000
## 本副本覆盖补位里依次选的点：{t, id, gain, u（mrv / dfs 先照顾的超距点）, n（那个点的候选数）}
var picks: Array = []
## 配额结束时（覆盖补位前）、覆盖补位后、类型分配全部结束后：{types, state, uncovered}
var at_quota := {}
var after_cov := {}
var at_end := {}
var dfs_nodes := 0
## dfs：found / none / budget
var dfs_result := ""
var cov_us := 0
var brute_cap := 16
## brute：found / none / skipped；项数、试过的子集数
var brute_result := ""
var brute_items := 0
var brute_sets := 0
## mrv / dfs：卡住时那个超距点（没有任何合法候选）
var stuck: Array = []


func _state() -> Dictionary:
	var types := {}
	for id in _g.node_ids():
		types[id] = String(_g.get_node(id).type)
	var unc := {}
	for t in _haven:
		unc[t] = _uncovered(t)
	return {"types": types, "state": _rng.state, "uncovered": unc}


func _enforce_coverage() -> void:
	at_quota = _state()
	var t0 := Time.get_ticks_usec()
	match mode:
		"mrv":
			for t in _haven:
				_mrv(t)
		"brute":
			_brute()
		"dfs":
			dfs_nodes = 0
			var ok := _dfs()
			dfs_result = "found" if ok else ("budget" if dfs_nodes >= budget else "none")
		_:
			for t in _haven:
				_greedy(t)
	cov_us = Time.get_ticks_usec() - t0
	after_cov = _state()


func _calibrate_routes() -> void:
	super()
	at_end = _state()


## 还超距的点（高危区里的不算），按 id 排
func _uncovered(t: String) -> Array[int]:
	var k := int(_cfg.coverage[t])
	var dist := MapNavigator.distances_to_type(_g, StringName(t))
	var out: Array[int] = []
	for id in _g.node_ids():
		if int(dist.get(id, 1 << 20)) > k and _needs_haven(_g.get_node(id)):
			out.append(id)
	out.sort()
	return out


## 能盖住 u 的合法候选（u 的 k 步之内、现在不是 t、_can_become 答应），按 id 排
func _cands(u: int, t: String) -> Array[int]:
	var out: Array[int] = []
	for id in MapNavigator.within_steps(_g, u, int(_cfg.coverage[t])):
		if _g.get_node(int(id)).type != StringName(t) and _can_become(int(id), StringName(t)):
			out.append(int(id))
	out.sort()
	return out


func _gains(unc: Array[int], t: String) -> Dictionary:
	var gain := {}
	for u in unc:
		for id in MapNavigator.within_steps(_g, u, int(_cfg.coverage[t])):
			gain[int(id)] = int(gain.get(int(id), 0)) + 1
	return gain


## 原贪心（宿主 _enforce_coverage 的同一写法，多一个 ban）
func _greedy(t: String) -> void:
	var banned := int(ban.get(t, -1))
	for _guard in _g.node_count():
		var unc := _uncovered(t)
		if unc.is_empty():
			break
		var gain := _gains(unc, t)
		var best := -1
		var best_gain := 0
		for id in _g.node_ids():
			var g_: int = gain.get(id, 0)
			if g_ <= best_gain or _g.get_node(id).type == StringName(t) or id == banned or not _can_become(id, StringName(t)):
				continue
			best = id
			best_gain = g_
		if best < 0:
			break
		_put_type(best, StringName(t), false)
		picks.append({"t": t, "id": best, "gain": best_gain})


## 候选最少的超距点：[u, 候选]
func _tightest(unc: Array[int], t: String) -> Array:
	var bu := -1
	var bc: Array[int] = []
	for u in unc:
		var c := _cands(u, t)
		if bu < 0 or c.size() < bc.size():
			bu = u
			bc = c
		if bc.is_empty():
			break
	return [bu, bc]


## 候选按能盖住的超距点数从多到少（同分按 id）
func _by_gain(c: Array[int], gain: Dictionary) -> Array[int]:
	var out := c.duplicate()
	out.sort_custom(func(a: int, b: int) -> bool:
		var ga := int(gain.get(a, 0))
		var gb := int(gain.get(b, 0))
		return ga > gb or (ga == gb and a < b))
	return out


func _mrv(t: String) -> void:
	for _guard in _g.node_count():
		var unc := _uncovered(t)
		if unc.is_empty():
			return
		var tc := _tightest(unc, t)
		var c: Array[int] = tc[1]
		if c.is_empty():
			stuck.append({"t": t, "u": int(tc[0])})
			return
		var pick := _by_gain(c, _gains(unc, t))[0]
		_put_type(pick, StringName(t), false)
		picks.append({"t": t, "id": pick, "gain": int(_gains(unc, t).get(pick, 0)), "u": int(tc[0]), "n": c.size()})


## 完整搜索：先补完前一类再下一类；每层先照顾候选最少的超距点，它的每个候选都试。
## 可行与否只看最后改成 t 的点集（配额、相邻、比例都只和集合有关，与先后无关），所以「每个超距点总得被它的某个候选盖住」的分支是完整的
func _dfs() -> bool:
	if dfs_nodes >= budget:
		return false
	dfs_nodes += 1
	for t in _haven:
		var unc := _uncovered(t)
		if unc.is_empty():
			continue
		var tc := _tightest(unc, t)
		var c: Array[int] = tc[1]
		if c.is_empty():
			if stuck.size() < 8:
				stuck.append({"t": t, "u": int(tc[0])})
			return false
		var gain := _gains(unc, t)
		for id in _by_gain(c, gain):
			var old := _g.get_node(id).type
			var had := _assigned.has(id)
			_put_type(id, StringName(t), false)
			picks.append({"t": t, "id": id, "gain": int(gain.get(id, 0)), "u": int(tc[0]), "n": c.size()})
			if _dfs():
				return true
			picks.pop_back()
			_put_type(id, old, false)
			if not had:
				_assigned.erase(id)
			if dfs_nodes >= budget:
				return false
		return false
	return true


func _brute() -> void:
	# 只取有用的项：配额结束时每个超距点 u 的候选（u 的 k 步之内、_can_become 答应）。别的点改成喘气处盖不到任何超距点，
	# 又只会让配额、相邻、比例更紧（这些条件都只随点集增大而变严），所以有解必有只用这些项的解
	var seen := {}
	var items: Array = []
	for t in _haven:
		for u in _uncovered(t):
			for id in _cands(u, t):
				var key := "%d:%s" % [id, t]
				if not seen.has(key):
					seen[key] = true
					items.append([id, t])
	items.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	brute_items = items.size()
	if items.size() > brute_cap:
		brute_result = "skipped"
		return
	brute_result = "none"
	for mask in range(1 << items.size()):
		brute_sets += 1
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
				if not _uncovered(t).is_empty():
					hit = false
					break
		if hit:
			brute_result = "found"
			for d in done:
				picks.append({"t": String(_g.get_node(int(d[0])).type), "id": int(d[0]), "gain": 0})
			return
		done.reverse()
		for d in done:
			_put_type(int(d[0]), d[1], false)
			if not bool(d[2]):
				_assigned.erase(int(d[0]))


## 小图遍举用：只做 assign 开头的准备（索引、环计数、固定点），不跑任何一步；之后可直接调 solve(mode)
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


## 准备好之后只跑覆盖补位这一步（mode 同上）；返回两类覆盖是否都满足
func solve(p_mode: String) -> bool:
	mode = p_mode
	picks = []
	_enforce_coverage()
	for t in _haven:
		if not _uncovered(t).is_empty():
			return false
	return true
