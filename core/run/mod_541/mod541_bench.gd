## MOD-541：路线独占点的保底份额与余数分配（_assign_route_mix），以及之后各步的保留。
## 实图：真实生成器（RingMapConfig.sample(N)）原样生成，拓扑齐了、类型分配开始前存下整张图与随机数状态（Mod541Gen），
## 用记录版类型分配（Mod541Typer）以同一随机数状态重跑 assign，核最终类型与路线分 = 真实生成；逐步拍类型表。
## 构造图：按小表手搭（点给环、类型、区），写路线与风格（mix、min_share）、锁定点与种子，宿主实例摆好后只跑 _assign_route_mix。
## 独立账只用路线成员表、风格、这一步开始时的锁定点与随机数状态：逐条路线筛掉共享、锁定、区内点得独占候选，
## 自己算 min_share 向上取整的保底、剩余按比例取整、最大余数（同余数按类型名）补齐，组分配袋，自己洗袋再洗候选，逐个配对；
## 列候选数、各类型份额、分配袋、实落类型、袋比候选多时被挤掉的类型、随机数用量；实图再看每个点到最后还是不是这个类型、被哪一步改走。
class_name Mod541Bench
extends RefCounted

var cfg: Dictionary
var spec: Dictionary = {}
var real := false
var graph: MapGraph = null
var built: MapGraph = null
var typer: Mod541Typer = null
var conf: RingMapConfig = null
var gen: Mod541Gen = null


static func small(p: Dictionary, raw: Variant = {}) -> Mod541Bench:
	var b := Mod541Bench.new()
	b.cfg = Mod541Keys.resolve(raw)
	b.spec = p.duplicate(true)
	if not b.spec.has("fixed"):
		b.spec.fixed = []
	if not b.spec.has("seed"):
		b.spec.seed = 1
	return b


static func real_map(p_seed: int, p_rings: int = 5, raw: Variant = {}) -> Mod541Bench:
	var b := Mod541Bench.new()
	b.cfg = Mod541Keys.resolve(raw)
	b.real = true
	b.spec = {"seed": p_seed, "rings": p_rings}
	return b


#region 宿主
func host() -> Dictionary:
	return _host_real() if real else _host_small()


func _host_small() -> Dictionary:
	graph = MapGraph.new()
	for row in spec.nodes:
		var n := MapNode.new()
		n.id = int(row[0])
		n.layout = {"ring": int(row[1])}
		n.type = StringName(row[2])
		n.zone = int(row[3]) if row.size() > 3 else 0
		graph.add_node(n)
	for r in spec.routes:
		graph.routes.append({"node_ids": (r.ids as Array).duplicate(), "style": String(r.style)})
	conf = RingMapConfig.new()
	for i in 3:
		conf.rings.append(RingSpec.new())
	var styles: Array[RouteStyle] = []
	for sid in spec.styles:
		var s := RouteStyle.new()
		s.id = StringName(sid)
		s.mix = (spec.styles[sid].get("mix", {}) as Dictionary).duplicate()
		s.min_share = (spec.styles[sid].get("min_share", {}) as Dictionary).duplicate()
		styles.append(s)
	conf.routes = styles
	typer = Mod541Typer.new()
	typer._g = graph
	typer._cfg = conf
	typer._rng = RandomNumberGenerator.new()
	typer._rng.seed = int(spec.seed)
	typer._fixed = {}
	typer._assigned = {}
	typer._haven = []
	typer._mandatory = []
	typer._index_routes()
	typer._by_ring = {}
	typer._counts = {}
	for id in graph.node_ids():
		var r := typer._ring(id)
		if not typer._by_ring.has(r):
			typer._by_ring[r] = [] as Array[int]
			typer._counts[r] = {}
		(typer._by_ring[r] as Array[int]).append(id)
		typer._bump(r, String(graph.get_node(id).type), 1)
	for id in spec.fixed:
		typer._fixed[int(id)] = true
	typer._assign_route_mix()
	return {"snaps": typer.snaps, "final": typer.snaps[-1].types}


func _host_real() -> Dictionary:
	gen = Mod541Gen.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = MapGenerator.derive_seed(int(spec.seed), 0)
	conf = RingMapConfig.sample(int(spec.rings))
	built = gen.build(conf, rng)
	if built == null:
		return {"built": false, "note": gen.build_note}
	graph = MapGraph.from_dict(gen.pre)
	typer = Mod541Typer.new()
	var r2 := RandomNumberGenerator.new()
	r2.state = gen.pre_state
	typer.assign(graph, conf, r2)
	var final := {}
	var real_types := {}
	for id in graph.node_ids():
		final[id] = String(graph.get_node(id).type)
		real_types[id] = String(built.get_node(id).type)
	var same := final == real_types
	for i in graph.routes.size():
		for k in ["risk_x100", "reward_x100"]:
			if int(graph.routes[i].get(k, 0)) != int(built.routes[i].get(k, 0)):
				same = false
	var v := MapValidation.new()
	gen.validate(built, v)
	return {"built": true, "snaps": typer.snaps, "final": final, "same": same, "gen_fails": v.tally()}
#endregion


#region 独立账
func own(h: Dictionary) -> Dictionary:
	if not bool(cfg.on):
		return {}
	if typer == null or not typer.mix_ran:
		return {"none": true}
	var fixed := {}
	for id in typer.mix_fixed:
		fixed[int(id)] = true
	var on := {}
	for i in graph.routes.size():
		for id in graph.routes[i]["node_ids"]:
			var key := int(id)
			if not (on.get_or_add(key, []) as Array).has(i):
				(on[key] as Array).append(i)
	var counted := {}
	for i in graph.routes.size():
		for id in graph.routes[i]["node_ids"]:
			counted[int(id)] = int(counted.get(int(id), 0)) + 1
	var rng := RandomNumberGenerator.new()
	rng.state = typer.mix_state_before
	var draws := 0
	var mi := _stage_index("mix")
	var types: Dictionary = (h.snaps[mi - 1].types as Dictionary).duplicate()
	var rows: Array = []
	for i in graph.routes.size():
		var st := _style(i)
		var cand: Array = []
		var out_shared: Array = []
		var out_fixed: Array = []
		var out_zone: Array = []
		for id in graph.routes[i]["node_ids"]:
			var nid := int(id)
			if (on[nid] as Array).size() > 1:
				out_shared.append(nid)
			elif fixed.has(nid):
				out_fixed.append(nid)
			elif graph.get_node(nid).zone != 0:
				out_zone.append(nid)
			else:
				cand.append(nid)
		var row := {"route": i, "style": String(graph.routes[i].get("style", "")), "cand": cand, "shared": out_shared, "fixed": out_fixed, "zone": out_zone}
		rows.append(row)
		if cand.is_empty():
			row.skip = "no_candidates"
			continue
		if st == null or st.mix.is_empty():
			row.skip = "no_mix"
			continue
		var n := cand.size()
		var mix := {}
		for k in st.mix:
			mix[String(k)] = float(st.mix[k])
		var share := {}
		for k in st.min_share:
			share[String(k)] = float(st.min_share[k])
		var keys: Array = mix.keys()
		keys.sort()
		var total := 0.0
		for k in keys:
			total += mix[k]
		var counts := {}
		var floor_of := {}
		var given := 0
		var skeys: Array = share.keys()
		skeys.sort()
		for k in skeys:
			counts[k] = ceili(share[k] * float(n))
			given += int(counts[k])
			if not keys.has(k):
				keys.append(k)
		var base := counts.duplicate()
		var remaining := maxi(0, n - given)
		var rem: Array = []
		for k in keys:
			var exact: float = float(mix.get(k, 0.0)) / maxf(total, 0.001) * float(remaining)
			counts[k] = int(counts.get(k, 0)) + floori(exact)
			floor_of[k] = floori(exact)
			given += floori(exact)
			rem.append([exact - floorf(exact), k])
		rem.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
		var extra: Array = []
		for r in rem:
			if given >= n:
				break
			counts[r[1]] = int(counts[r[1]]) + 1
			given += 1
			extra.append(r[1])
		var bag: Array = []
		for k in keys:
			for _c in int(counts[k]):
				bag.append(k)
		var bag0 := bag.duplicate()
		draws += maxi(0, bag.size() - 1) + maxi(0, n - 1)
		bag = _shuffle(bag, rng)
		var order := _shuffle(cand, rng)
		var put: Array = []
		for j in order.size():
			types[order[j]] = bag[j]
			put.append([order[j], bag[j]])
		var landed := {}
		for p in put:
			landed[p[1]] = int(landed.get(p[1], 0)) + 1
		row.n = n
		row.base = base
		row.floor = floor_of
		row.remainders = rem.map(func(x): return [snappedf(x[0], 0.0001), x[1]])
		row.extra = extra
		row.counts = counts
		row.bag = bag0
		row.put = put
		row.landed = landed
		row.squeezed = bag.slice(n)
		row.dups = cand.size() - _uniq(cand).size()
	var after: Dictionary = h.snaps[mi].types
	return {"rows": rows, "types": types, "state": rng.state, "draws": draws, "same_step": types == after and rng.state == typer.mix_state_after,
		"kept": _kept(h, rows, mi)}


## 这一步配下去的点，之后哪一步改走了；最后还是不是它
func _kept(h: Dictionary, rows: Array, mi: int) -> Dictionary:
	var lost: Array = []
	var total := 0
	for row in rows:
		for p in row.get("put", []):
			total += 1
			for j in range(mi + 1, h.snaps.size()):
				if String(h.snaps[j].types[p[0]]) != String(p[1]):
					lost.append([p[0], p[1], String(h.snaps[j].stage), String(h.snaps[j].types[p[0]])])
					break
	var by_stage := {}
	for l in lost:
		by_stage[l[2]] = int(by_stage.get(l[2], 0)) + 1
	return {"total": total, "lost": lost, "by_stage": by_stage}


func _stage_index(stage: String) -> int:
	for i in typer.snaps.size():
		if String(typer.snaps[i].stage) == stage:
			return i
	return -1


func _style(ri: int) -> RouteStyle:
	var sid := StringName(String(graph.routes[ri].get("style", "")))
	for s in conf.routes:
		if s != null and s.id == sid:
			return s
	return null


## 从后往前，每位与 [0, i] 里随机一位交换
static func _shuffle(items: Array, rng: RandomNumberGenerator) -> Array:
	var out := items.duplicate()
	var i := out.size() - 1
	while i > 0:
		var j := rng.randi_range(0, i)
		var tmp: Variant = out[i]
		out[i] = out[j]
		out[j] = tmp
		i -= 1
	return out


static func _uniq(a: Array) -> Array:
	var out: Array = []
	for x in a:
		if not out.has(x):
			out.append(x)
	return out
#endregion


## 构造图（与测试同形）。三环；路线 0（风格 combat：mix 战5 精1 事1）走 1..7，路线 1（风格 calm：mix 事1 搜1）走 8..12，13 两条共用。
static func preset(name: String, p_seed: int = 1) -> Dictionary:
	var p := {"seed": p_seed, "nodes": [], "routes": [{"ids": [1, 2, 3, 4, 5, 6, 7, 13], "style": "combat"}, {"ids": [8, 9, 10, 11, 12, 13], "style": "calm"}],
		"styles": {"combat": {"mix": {"battle": 5, "elite": 1, "event": 1}}, "calm": {"mix": {"event": 1, "search": 1}}}}
	for id in range(1, 14):
		p.nodes.append([id, 3 - (id % 3), "battle"])
	match name:
		"base":
			pass
		"remainder":
			# 路线 0 只剩 5 个独占点：5/7×5 = 3.57、0.71、0.71，余数补两个；
			# 路线 1 四种各 1 份、5 个点：各 1.25，余数全是 0.25 只补一个，按类型名给 battle
			p.fixed = [6, 7]
			p.styles.calm.mix = {"search": 1, "event": 1, "elite": 1, "battle": 1}
		"zone_shared":
			p.nodes[2] = [3, 2, "battle", 1]
			p.routes[1].ids = [8, 9, 4, 10, 11, 12, 13]
		"share_absent":
			p.styles.calm.min_share = {"elite": 0.4}
		"share_over":
			p.styles.combat.min_share = {"battle": 0.7, "event": 0.6}
		"no_candidates":
			p.fixed = [8, 9, 10, 11, 12]
		"all_fixed":
			p.fixed = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
		"no_mix":
			p.styles.calm.mix = {}
		"dup":
			p.routes[0].ids = [1, 2, 3, 2, 4, 13]
		_:
			return {}
	return p
