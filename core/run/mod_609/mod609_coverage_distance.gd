## MOD-609：环图类型分配补覆盖（[method RingTypeAssigner._enforce_coverage]）里，到休息区 / 商店的步数表
## 由「每轮整张重算」改成「每类第一次整张算，之后只按新增的同类点局部更新」—— 在隔离副本里逐轮对照原做法。
##
## 独立重放：[Capture] 照原生成器生成，每次尝试在拓扑齐了、类型还没填时（_fix_crossings 之后）存一份图和随机状态，
## 填完类型（_add_portals 之前）存一份类型；[Probe] 继承 [RingTypeAssigner]，在副本上从同一份图、同一随机状态重放 assign，
## 只替换 _enforce_coverage 这一步（照抄原循环，步数表的来源可切换），别的步骤原样走 super。
##
## 局部更新（mode = local）：
## - 每类型第一次进循环：整张算（[method MapNavigator.distances_to_type]，多源、沿可走方向）。
## - 之后每轮：确认「拓扑没变（边数、每条边两端与可走方向的签名）」且「这一类的来源 = 上一轮的来源 + 刚改成这一类的那一个点」，
##   才从新来源出发按同一方向做一次剪枝广搜：新步数 < 旧步数才写、才往下走；否则（旧来源消失、换了类型、拓扑或方向对不上）整张重算并记原因。
## - 超标集合、候选得分（每个超标点 K 步内各记一分）、并列顺序、合法性（_can_become）、改型（_put_type）照原样，候选搜索不改。
class_name Mod609CoverageDistance
extends RefCounted

const MODES: Array[String] = ["base", "local"]
const FAR := 1 << 20


## 照原样生成，存下每次尝试类型分配前后的状态
class Capture extends RingMapGenerator:
	var shots: Array[Dictionary] = []

	func _fix_crossings() -> void:
		super()
		shots.append({"graph": _graph.to_dict(), "seed": _rng.seed, "state": _rng.state, "cfg": _cfg})

	func _add_portals() -> void:
		if not shots.is_empty():
			shots[-1]["types"] = Mod609CoverageDistance.types_of(_graph)
			shots[-1]["rng_after"] = _rng.state
		super()


class Probe extends RingTypeAssigner:
	var mode := "base"
	var record := true
	## 每轮一行：类型|轮|步数表摘要|超标集合|得分摘要|选中|得分
	var rows: Array[String] = []
	## 每轮的完整步数表（只在 record 时存，测试拿来逐项比）
	var tables: Array[Dictionary] = []
	var visits := 0
	var full_runs := 0
	var local_runs := 0
	var fallbacks := {}
	var cover_usec := 0
	var rounds := 0
	## 每类型循环结束时还有几个超标点（0 = 补齐了；>0 = 没有候选能改善，交给校验）
	var left := {}
	var _last_sources: Array[int] = []
	var _sig := ""

	func _enforce_coverage() -> void:
		var t0 := Time.get_ticks_usec()
		for t in _haven:
			var k := int(_cfg.coverage[t])
			var dist := {}
			var fresh := true
			var just := -1
			for _guard in _g.node_count():
				if fresh:
					dist = _full(StringName(t), "首轮")
					fresh = false
				elif mode == "local":
					var why := _local_ok(StringName(t), just)
					if why == "":
						_local(dist, just)
					else:
						dist = _full(StringName(t), why)
				else:
					dist = _full(StringName(t), "")
				var uncovered: Array[int] = []
				for id in _g.node_ids():
					if int(dist.get(id, FAR)) > k and _needs_haven(_g.get_node(id)):
						uncovered.append(id)
				rounds += 1
				if uncovered.is_empty():
					left[t] = 0
					_row(t, dist, uncovered, {}, -1, 0)
					break
				var gain := {}
				for u in uncovered:
					for id in MapNavigator.within_steps(_g, u, k):
						gain[id] = int(gain.get(id, 0)) + 1
				var best := -1
				var best_gain := 0
				for id in _g.node_ids():
					var g_: int = gain.get(id, 0)
					if g_ <= best_gain or _g.get_node(id).type == StringName(t) or not _can_become(id, StringName(t)):
						continue
					best = id
					best_gain = g_
				_row(t, dist, uncovered, gain, best, best_gain)
				if best < 0:
					left[t] = uncovered.size()
					break
				_put_type(best, StringName(t), false)
				just = best
		cover_usec += Time.get_ticks_usec() - t0

	func _row(t: String, dist: Dictionary, uncovered: Array[int], gain: Dictionary, best: int, best_gain: int) -> void:
		if not record:
			return
		tables.append(dist.duplicate())
		rows.append("%s|%d|%s|%s|%s|%d|%d" % [t, rounds, Mod609CoverageDistance.digest(dist), str(uncovered), Mod609CoverageDistance.digest(gain), best, best_gain])

	## 整张重算（原做法），顺带记访问量和这一刻的来源与拓扑签名
	func _full(t: StringName, why: String) -> Dictionary:
		full_runs += 1
		if why != "":
			fallbacks[why] = int(fallbacks.get(why, 0)) + 1
		var d := MapNavigator.distances_to_type(_g, t)
		visits += d.size()
		_last_sources = _sources(t)
		_sig = Mod609CoverageDistance.topology(_g) if mode == "local" else ""
		return d

	## 能不能局部更新；能 = 空串，不能 = 原因
	func _local_ok(t: StringName, just: int) -> String:
		if just < 0:
			return "无法确认新增点"
		if Mod609CoverageDistance.topology(_g) != _sig:
			return "拓扑或方向变了"
		var now := _sources(t)
		var want := _last_sources.duplicate()
		if not want.has(just):
			want.append(just)
		want.sort()
		if now != want:
			return "旧来源消失或换了类型"
		_last_sources = now
		return ""

	## 从新来源出发、同一方向剪枝广搜：只写更近的，只从更近的点往下走
	func _local(dist: Dictionary, src: int) -> void:
		local_runs += 1
		if int(dist.get(src, FAR)) == 0:
			return
		dist[src] = 0
		var queue: Array[int] = [src]
		var head := 0
		while head < queue.size():
			var id := queue[head]
			head += 1
			visits += 1
			var nd := int(dist[id]) + 1
			for n in _g.neighbors(id):
				if nd < int(dist.get(n, FAR)):
					dist[n] = nd
					queue.append(n)

	func _sources(t: StringName) -> Array[int]:
		var out: Array[int] = []
		for id in _g.node_ids():
			if _g.get_node(id).type == t:
				out.append(id)
		out.sort()
		return out


## 原版（不替换 _enforce_coverage）也包一层计时，好和两种模式比
class Orig extends RingTypeAssigner:
	var cover_usec := 0

	func _enforce_coverage() -> void:
		var t0 := Time.get_ticks_usec()
		super()
		cover_usec += Time.get_ticks_usec() - t0


static func types_of(g: MapGraph) -> Array[String]:
	var out: Array[String] = []
	for id in g.node_ids():
		out.append("%d:%s" % [id, g.get_node(id).type])
	return out


## 字典的稳定摘要（按键排序）
static func digest(d: Dictionary) -> String:
	var ks := d.keys()
	ks.sort()
	var parts: PackedStringArray = []
	for k in ks:
		parts.append("%s=%s" % [k, d[k]])
	return str(hash(",".join(parts)))


## 拓扑与方向签名：每条边的两端与两个方向可不可走
static func topology(g: MapGraph) -> String:
	var parts: PackedStringArray = []
	for e in g.edges:
		parts.append("%d>%d:%d%d" % [e.from_id, e.to_id, int(e.passable_from(e.from_id)), int(e.passable_from(e.to_id))])
	return "%d|%d|%d" % [g.node_count(), parts.size(), hash(",".join(parts))]


static func capture(cfg: Resource, base_seed: int) -> Dictionary:
	var c := Capture.new()
	var g := c.generate(cfg, base_seed)
	return {"ok": g != null, "used": c.attempts_used, "shots": c.shots, "final": types_of(g) if g != null else []}


## 一份快照重放一次 assign。mode = orig（原版）/ base（照抄、整张重算）/ local（局部更新）
static func replay(shot: Dictionary, mode: String, record: bool = true) -> Dictionary:
	var g := MapGraph.from_dict(shot["graph"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(shot["seed"])
	rng.state = int(shot["state"])
	var t0 := Time.get_ticks_usec()
	if mode == "orig":
		var o := Orig.new()
		o.assign(g, shot["cfg"], rng)
		return {"types": types_of(g), "rng": rng.state, "usec": Time.get_ticks_usec() - t0, "cover": o.cover_usec, "valid": _valid(g)}
	var p := Probe.new()
	p.mode = mode
	p.record = record
	p.assign(g, shot["cfg"], rng)
	var usec := Time.get_ticks_usec() - t0
	return {"types": types_of(g), "rng": rng.state, "usec": usec, "cover": p.cover_usec, "rows": p.rows, "tables": p.tables,
		"visits": p.visits, "full": p.full_runs, "local": p.local_runs, "fallbacks": p.fallbacks, "rounds": p.rounds, "left": p.left,
		"valid": _valid(g), "scores": g.routes.map(func(r: Dictionary) -> String: return "%s/%s" % [r.get("risk_x100", ""), r.get("reward_x100", "")])}


## 填完类型后的类型校验：问题条数（0 = 过）
static func _valid(g: MapGraph) -> int:
	var v := MapValidation.new()
	RingTypeAssigner.validate(g, v)
	return v.failures.size()


## 第一处不同（[param a] = base）；没有 = 空
static func first_diff(a: Dictionary, b: Dictionary) -> String:
	var xs: Array = a["rows"]
	var ys: Array = b["rows"]
	for j in mini(xs.size(), ys.size()):
		if xs[j] != ys[j]:
			var ta: Dictionary = a["tables"][j]
			var tb: Dictionary = b["tables"][j]
			for id in ta.keys():
				if int(tb.get(id, FAR)) != int(ta[id]):
					return "第 %d 轮（%s）：点 %s 步数 %s / %s" % [j + 1, String(xs[j]).split("|")[0], id, ta[id], tb.get(id, "到不了")]
			for id in tb.keys():
				if not ta.has(id):
					return "第 %d 轮：点 %s 原来到不了，局部算出 %s" % [j + 1, id, tb[id]]
			return "第 %d 轮：%s / %s" % [j + 1, xs[j], ys[j]]
	if xs.size() != ys.size():
		return "轮数 %d / %d" % [xs.size(), ys.size()]
	for key in ["types", "rng", "scores", "valid"]:
		if str(a[key]) != str(b[key]):
			return "%s 不同" % key
	return ""


## 小图上直接比：整张重算 vs 一次局部更新（测试用；src 是刚改成 type 的点）
static func local_vs_full(g: MapGraph, type: StringName, src: int) -> Dictionary:
	var before := MapNavigator.distances_to_type(g, type)
	g.get_node(src).type = type
	var full := MapNavigator.distances_to_type(g, type)
	var p := Probe.new()
	p._g = g
	var d := before.duplicate()
	p._local(d, src)
	return {"full": full, "local": d, "same": digest(full) == digest(d), "visits": p.visits}
