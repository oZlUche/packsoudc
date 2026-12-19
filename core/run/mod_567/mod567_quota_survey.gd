## MOD-567：容量检查的对照。三档原配置照生成器重试法逐次 build（不经 generate），在成功那一次的填类型之前重放，
## 冻结补配额前的每一环做检查，和分配器补完的结果比；变体配额只在冻结点上送检查，不交给分配器。
## 另有手搭小环（逐个边界情形）与随机小环全部列举对照。只读：不改配置，不写文件。
class_name Mod567QuotaSurvey
extends RefCounted

const CAP := preload("res://core/run/mod_567/mod567_quota_capacity.gd")
const FREEZE := preload("res://core/run/mod_567/mod567_freeze.gd")
const GEN := preload("res://core/run/mod_567/mod567_capture_gen.gd")

## 变体配额（每环都一样）：只送检查
const VARIANTS := {
	"必须型各恰好 1": {"elite": [1, 1], "rest": [1, 1], "shop": [1, 1]},
	"精英至少 3": {"elite": [3, 3], "rest": [0, 2], "shop": [0, 1]},
	"精英 2、休息 2、商店 1": {"elite": [2, 2], "rest": [2, 2], "shop": [1, 1]},
}


static func configs() -> Array:
	var real: RingMapConfig = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source.generator_config
	return [["小型样例 5 环", RingMapConfig.sample(5)], ["自由模式真实配置 6 环", real], ["大型样例 9 环", RingMapConfig.sample(9)]]


## 照生成器的重试法逐次 build；返回成功那次 {graph, cap: {pre, seed, state}}，失败返回空
static func build_like_generate(cfg: RingMapConfig, s: int) -> Dictionary:
	var gen = GEN.new()
	var rng := RandomNumberGenerator.new()
	for i in MapGenerator.MAX_ATTEMPTS:
		rng.seed = MapGenerator.derive_seed(s, i)
		var had: int = gen.tries.size()
		var g: MapGraph = gen.build(cfg, rng)
		if g == null:
			continue
		var v := MapValidation.new()
		gen.validate(g, v)
		if v.ok() and gen.tries.size() > had:
			return {"graph": g, "cap": gen.tries[-1]}
	return {}


## 在填类型之前那一刻重放，冻结并当场检查
static func replay(cfg: RingMapConfig, cap: Dictionary, check_on := true) -> Dictionary:
	var g := MapGraph.from_dict((cap.pre as Dictionary).duplicate(true))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cap.seed)
	rng.state = int(cap.state)
	var f = FREEZE.new()
	f.check_on = check_on
	f.variants = VARIANTS
	f.assign(g, cfg, rng)
	return {"graph": g, "freeze": f}


static func types_of(g: MapGraph) -> Array:
	var out: Array = []
	for id in g.node_ids():
		out.append(String(g.get_node(id).type))
	return out


## 一套配置跑 seeds 个种子
static func run(cfg: RingMapConfig, seed0: int, seeds: int) -> Dictionary:
	var k := {"maps": 0, "replay_bad": 0, "readonly_bad": 0, "off_bad": 0, "rings": 0, "configured": 0, "need_rings": 0, "feasible": 0,
		"short": 0, "fixed_over": 0, "met_after": 0, "met_final": 0, "agree": 0, "check_yes_gen_no": 0, "check_no_gen_yes": 0,
		"unresolved_adjacent": 0, "unresolved_share": 0}
	var first := {}
	var per_type := {}
	var variants := {}
	for name in VARIANTS:
		variants[name] = {"rings": 0, "feasible": 0, "short": 0, "fixed_over": 0, "example": {}, "over_example": {}}
	for s in range(seed0, seed0 + seeds):
		var b := build_like_generate(cfg, s)
		if b.is_empty():
			continue
		k.maps += 1
		var rp := replay(cfg, b.cap)
		var f = rp.freeze
		if types_of(rp.graph) != types_of(b.graph):
			k.replay_bad += 1
		if not bool(f.readonly_ok):
			k.readonly_bad += 1
		# 单关：不检查时分配结果与原生成一样
		if types_of(replay(cfg, b.cap, false).graph) != types_of(b.graph):
			k.off_bad += 1
		var finals: Dictionary = f.final_counts()
		for r in f.frozen:
			k.rings += 1
			var res: Dictionary = f.checked[r]
			if not bool(res.configured):
				continue
			k.configured += 1
			if int(res.need_total) > 0:
				k.need_rings += 1
				_first(first, "need_rings", s, r)
			for t in res.rows:
				var row: Dictionary = res.rows[t]
				var pt: Dictionary = per_type.get_or_add(t, {"need": 0, "need_max": 0, "cand_min": BIG(), "alone_short": 0})
				pt.need += int(row.need)
				pt.need_max = maxi(int(pt.need_max), int(row.need))
				pt.cand_min = mini(int(pt.cand_min), (row.candidates as Array).size())
				if int(row.alone) < int(row.need):
					pt.alone_short += 1
			if bool(res.feasible):
				k.feasible += 1
			if not bool(res.lower_ok):
				k.short += 1
				_first(first, "short", s, r)
			if not bool(res.upper_ok):
				k.fixed_over += 1
			var met_a := _met(f.frozen[r].quota, f.after_quota.get(r, {}))
			var met_f := _met(f.frozen[r].quota, finals.get(r, {}))
			k.met_after += 1 if met_a else 0
			k.met_final += 1 if met_f else 0
			if bool(res.feasible) == met_a:
				k.agree += 1
			elif bool(res.feasible):
				k.check_yes_gen_no += 1
				_first(first, "check_yes_gen_no", s, r)
			else:
				k.check_no_gen_yes += 1
				_first(first, "check_no_gen_yes", s, r)
			for u in (res.unresolved as Array):
				if String(u).ends_with(":adjacent"):
					k.unresolved_adjacent += 1
				elif String(u).ends_with(":share"):
					k.unresolved_share += 1
		for name in VARIANTS:
			var vv: Dictionary = variants[name]
			for r in (f.frozen_variants[name] as Dictionary):
				var vr := CAP.check(f.frozen_variants[name][r])
				vv.rings += 1
				if bool(vr.feasible):
					vv.feasible += 1
				if not bool(vr.lower_ok):
					vv.short += 1
					if (vv.example as Dictionary).is_empty():
						vv.example = {"seed": s, "ring": r, "short": vr.short, "rows": _brief(vr.rows)}
				if not bool(vr.upper_ok):
					vv.fixed_over += 1
					if (vv.over_example as Dictionary).is_empty():
						vv.over_example = {"seed": s, "ring": r, "over": _over(f.frozen_variants[name][r], vr.rows)}
	return {"counts": k, "first": first, "per_type": per_type, "variants": variants}


## 超上限的固定点：{类型: [点 id…]}
static func _over(ring: Dictionary, rows: Dictionary) -> Dictionary:
	var out := {}
	for t in rows:
		if int(rows[t].fixed_over) > 0:
			var ids: Array = []
			for n in ring.nodes:
				if String(n.type) == String(t) and bool(n.fixed):
					ids.append(int(n.id))
			out[t] = ids
	return out


static func BIG() -> int:
	return CAP.BIG


static func _first(first: Dictionary, key: String, s: int, r: int) -> void:
	if not first.has(key):
		first[key] = "种子 %d 第 %d 环" % [s, r]


static func _met(quota: Dictionary, counts: Dictionary) -> bool:
	for t in quota:
		var n := int(counts.get(String(t), 0))
		if n < int(quota[t][0]) or n > int(quota[t][1]):
			return false
	return true


static func _brief(rows: Dictionary) -> Dictionary:
	var out := {}
	for t in rows:
		var r: Dictionary = rows[t]
		out[t] = {"have": r.have, "need": r.need, "cand": (r.candidates as Array).size(), "alone": r.alone}
	return out


## 一环的详情（逐类必要条件、未决约束、样例或不足集合）
static func detail(cfg: RingMapConfig, s: int, r: int, variant := "") -> Dictionary:
	var b := build_like_generate(cfg, s)
	if b.is_empty():
		return {}
	var f = replay(cfg, b.cap).freeze
	var ring: Dictionary = f.frozen[r] if variant == "" else f.frozen_variants[variant][r]
	return {"ring": ring, "res": CAP.check(ring), "after": f.after_quota.get(r, {}), "final": f.final_counts().get(r, {})}


## 手搭的小环。n(id, type, fixed, danger, absorbed)
static func _n(id: int, type: String, fixed := false, danger := 0, absorbed := false) -> Dictionary:
	return {"id": id, "type": type, "fixed": fixed, "danger": danger, "zone": 0, "absorbed": absorbed, "unresolved": []}


static func _ring(quota: Dictionary, nodes: Array) -> Dictionary:
	return {"ring": 1, "quota": quota, "haven": ["rest", "shop"], "mandatory": ["elite", "shop", "rest"], "haven_danger": 1, "nodes": nodes}


## 边界情形：[名字, 一环, 期望 feasible, 说明]
static func cases() -> Array:
	return [
		["固定点超上限", _ring({"elite": [0, 1]}, [_n(1, "elite", true), _n(2, "elite", true), _n(3, "battle")]), false,
			"两个固定的精英，上限 1：改不动"],
		["非固定超上限", _ring({"elite": [0, 1]}, [_n(1, "elite", true), _n(2, "elite"), _n(3, "battle")]), true,
			"超出的那个不固定，补配额会改掉它"],
		["总量不足", _ring({"elite": [4, 4]}, [_n(1, "battle"), _n(2, "battle"), _n(3, "elite", true), _n(4, "search", true)]), false,
			"已有 1 个（固定），还缺 3 个，能改的只有 2 个点"],
		["单类够但两类抢同一点", _ring({"elite": [1, 1], "shop": [1, 1]}, [_n(1, "battle"), _n(2, "battle", false, 2, false), _n(3, "spawn", true)]), true,
			"点 2 高危只能当精英，点 1 两样都行：分开就够"],
		["两类抢同一点且不够", _ring({"elite": [1, 1], "shop": [1, 1]}, [_n(1, "battle"), _n(2, "battle", true), _n(3, "spawn", true)]), false,
			"每类单独都够（都能用点 1），一起就差一个"],
		["已有同类不重复计数", _ring({"elite": [1, 2], "shop": [1, 1]}, [_n(1, "elite"), _n(2, "spawn", true)]), false,
			"点 1 已是精英，算进精英的 1 个；它是必须型，也不能再当商店"],
		["恰好够", _ring({"elite": [2, 2]}, [_n(1, "battle"), _n(2, "search"), _n(3, "spawn", true)]), true,
			"还缺 2 个，正好 2 个点能改"],
		["原类型让不出", _ring({"elite": [1, 1], "search": [2, 3]}, [_n(1, "search"), _n(2, "search"), _n(3, "spawn", true)]), false,
			"能改的两个都是搜索点，搜索点下限 2，一个都让不出"],
		["被吸收的路线点不当必须型", _ring({"elite": [1, 1]}, [_n(1, "battle", false, 0, true), _n(2, "spawn", true)]), false,
			"唯一能动的点是被高危区吸收的路线点"],
		["缺配置", _ring({}, [_n(1, "battle")]), true, "这一环没配配额：不检查"],
	]


## 随机小环：flow 与全部列举逐个比。返回 {total, agree, first_bad}
static func fuzz(count: int, seed_: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var kinds := ["battle", "search", "elite", "shop", "rest"]
	var agree := 0
	var bad := {}
	var infeasible := 0
	for i in count:
		var nodes: Array = []
		for id in rng.randi_range(2, 7):
			nodes.append(_n(id + 1, kinds[rng.randi_range(0, kinds.size() - 1)], rng.randf() < 0.2, rng.randi_range(0, 2), rng.randf() < 0.15))
		var quota := {}
		for t in ["elite", "shop", "rest", "search"]:
			if rng.randf() < 0.6:
				var lo := rng.randi_range(0, 3)
				quota[t] = [lo, lo + rng.randi_range(0, 2)]
		var ring := _ring(quota, nodes)
		var res := CAP.check(ring)
		if not bool(res.configured):
			agree += 1
			continue
		var b := CAP.brute(ring)
		if not bool(res.lower_ok):
			infeasible += 1
		if b == int(res.filled):
			agree += 1
		elif bad.is_empty():
			bad = {"i": i, "ring": ring, "flow": res.filled, "brute": b}
	return {"total": count, "agree": agree, "first_bad": bad, "infeasible": infeasible}
