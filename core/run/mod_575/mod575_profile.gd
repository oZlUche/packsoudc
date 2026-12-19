## MOD-575 环图候选连边的搜索与交叉判断开销：根种子 5301～5380 在 large 与 medium，同一进程、原配置。
## 原版 = RingMapGenerator.generate（无采样）；采样版 = Mod575Gen.generate（只计时、O(1) 计数）；计数版 = Mod575Gen 且 detail（多走一遍边数、
## 重复查询、长度上限调用，不计时用）；重放 = 自己按 derive_seed 逐次设种子直接调原 build 与 validate（无采样）。
## 预热后每根两轮：第一轮原版先、第二轮采样版先（交错）。对齐：最终图、尝试次数、失败规则（原版 / 采样版 / 计数版），
## 逐次随机状态、出图、拒因与最终边序（采样版、计数版 对 重放），候选连边结束时的边序（采样版 对 计数版）。只读，不改图、不改候选顺序。
class_name Mod575Profile
extends RefCounted

const G := preload("res://core/run/mod_575/mod575_gen.gd")
const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["large", "medium"]
const FIRST := 5301
const COUNT := 80
const WARM := [5391, 5392, 5393]
const FOCUS := 5377


static func look(c: Mod575Config) -> Dictionary:
	return {"why": c.why()}


static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


static func my_seed(base: int, attempt: int) -> int:
	return hash("%d:%d" % [base, attempt])


static func rules_of(fails: Array) -> Dictionary:
	var out := {}
	for f: Dictionary in fails:
		var r := String(f["rule"])
		out[r] = int(out.get(r, 0)) + 1
	return out


static func sorted(d: Dictionary) -> Array:
	var ks: Array = d.keys()
	ks.sort()
	return ks.map(func(k: Variant) -> String: return "%s:%s" % [k, d[k]])


static func _tally(gen: MapGenerator) -> Array:
	var tally := {}
	for k in gen.failure_tally:
		tally[String(k)] = int(gen.failure_tally[k])
	return sorted(tally)


static func run_original(cfg: RingMapConfig, sd: int) -> Dictionary:
	var gen := RingMapGenerator.new()
	var t0 := Time.get_ticks_usec()
	var g := gen.generate(cfg, sd)
	var t := Time.get_ticks_usec() - t0
	return {"us": t, "attempts": gen.attempts_used, "tally": _tally(gen), "graph": str(g.to_dict()) if g != null else ""}


static func run_sampled(cfg: RingMapConfig, sd: int, detail: bool = false) -> Dictionary:
	var gen := Mod575Gen.new()
	gen.detail = detail
	var t0 := Time.get_ticks_usec()
	var g := gen.generate(cfg, sd)
	var t := Time.get_ticks_usec() - t0
	return {"us": t, "attempts": gen.attempts_used, "tally": _tally(gen), "graph": str(g.to_dict()) if g != null else "", "tries": gen.tries}


static func run_replay(cfg: RingMapConfig, sd: int) -> Dictionary:
	var gen := RingMapGenerator.new()
	var per: Array = []
	for i in MapGenerator.MAX_ATTEMPTS:
		var rng := RandomNumberGenerator.new()
		rng.seed = my_seed(sd, i)
		gen.build_note = ""
		var g := gen.build(cfg, rng)
		var state := rng.state
		var v := MapValidation.new()
		if g == null:
			v.fail(&"build", gen.build_note if gen.build_note != "" else "x")
		else:
			gen.validate(g, v)
		per.append([str(state), g != null, sorted(rules_of(v.failures)), Mod575Gen.edge_order(g).md5_text()])
		if g != null and v.ok():
			break
	return {"attempts": per.size(), "per": per}


static func per_of(tries: Array) -> Array:
	return tries.map(func(t: Dictionary) -> Array:
		var f: Array = t["fails"]
		if not bool(t["built"]):
			f = [{"rule": "build"}]
		return [str(t["state"]), bool(t["built"]), sorted(rules_of(f)), String(t.get("edges_final", "")).md5_text()])


## 不一致列出来；空 = 全对齐
static func align(o: Dictionary, m: Dictionary, d: Dictionary, r: Dictionary) -> Array:
	var bad: Array = []
	for x: Dictionary in [m, d]:
		if int(o["attempts"]) != int(x["attempts"]):
			bad.append("尝试次数 %d / %d" % [int(o["attempts"]), int(x["attempts"])])
		if str(o["tally"]) != str(x["tally"]):
			bad.append("失败规则不同")
		if String(o["graph"]) != String(x["graph"]):
			bad.append("最终图不同")
		if str(per_of(x["tries"])) != str(r["per"]):
			bad.append("逐次随机状态、出图、拒因或边序不同")
	var mt: Array = m["tries"]
	var dt: Array = d["tries"]
	if mt.size() == dt.size():
		for i in mt.size():
			if String(mt[i]["edges_after"]) != String(dt[i]["edges_after"]):
				bad.append("第 %d 次候选连边后的边序不同" % i)
	return bad


static func warm() -> void:
	for sc: String in SCALES:
		var cfg := config(sc)
		for sd: int in WARM:
			run_original(cfg, sd)
			run_sampled(cfg, sd)
			run_sampled(cfg, sd, true)
			run_replay(cfg, sd)


## 全部根：偶数根 large 先、奇数根 medium 先；每根两轮（第一轮原版先、第二轮采样版先），计数版与重放放最后（不计时）
static func measure(first: int = FIRST, count: int = COUNT) -> Dictionary:
	var cfgs := {}
	for sc: String in SCALES:
		cfgs[sc] = config(sc)
	var rows := {"large": [], "medium": []}
	for k in count:
		var sd := first + k
		var order: Array = SCALES.duplicate() if sd % 2 == 0 else [SCALES[1], SCALES[0]]
		for sc: String in order:
			var cfg: RingMapConfig = cfgs[sc]
			var o1 := run_original(cfg, sd)
			var m1 := run_sampled(cfg, sd)
			var m2 := run_sampled(cfg, sd)
			var o2 := run_original(cfg, sd)
			var d := run_sampled(cfg, sd, true)
			var r := run_replay(cfg, sd)
			var bad := align(o1, m1, d, r)
			if str(o1["graph"]) != str(o2["graph"]) or str(per_of(m1["tries"])) != str(per_of(m2["tries"])):
				bad.append("两轮不同")
			rows[sc].append({"seed": sd, "attempts": m1["attempts"], "o_us": [o1["us"], o2["us"]], "m_us": [m1["us"], m2["us"]],
				"tries": [m1["tries"], m2["tries"]], "detail": d["tries"], "bad": bad})
	return rows


## 不能挂的那块：邻接索引整张重建一次的耗时，在给定图上直接量 [param n] 次（每次先让索引失效），返回 {edges, per_us, per_edge_ns}
static func rebuild_cost(g: MapGraph, n: int = 200) -> Dictionary:
	var any: int = g.edges[0].from_id if not g.edges.is_empty() else 0
	g.edges_of(any)
	var t0 := Time.get_ticks_usec()
	for i in n:
		g.set("_index_valid", false)
		g.edges_of(any)
	var us := float(Time.get_ticks_usec() - t0) / float(n)
	return {"edges": g.edges.size(), "per_us": us, "per_edge_ns": us * 1000.0 / maxf(float(g.edges.size()), 1.0)}


#region 统计
static func pct(xs: Array, p: float) -> float:
	if xs.is_empty():
		return 0.0
	var s := xs.duplicate()
	s.sort()
	return float(s[clampi(ceili(p * float(s.size())) - 1, 0, s.size() - 1)])


static func median(xs: Array) -> float:
	if xs.is_empty():
		return 0.0
	var s := xs.duplicate()
	s.sort()
	var n := s.size()
	@warning_ignore("integer_division")
	return float(s[n / 2]) if n % 2 == 1 else (float(s[n / 2 - 1]) + float(s[n / 2])) / 2.0


static func pearson(xs: Array, ys: Array) -> float:
	var n := mini(xs.size(), ys.size())
	if n < 2:
		return 0.0
	var mx := 0.0
	var my := 0.0
	for i in n:
		mx += float(xs[i])
		my += float(ys[i])
	mx /= n
	my /= n
	var sxy := 0.0
	var sxx := 0.0
	var syy := 0.0
	for i in n:
		var dx := float(xs[i]) - mx
		var dy := float(ys[i]) - my
		sxy += dx * dy
		sxx += dx * dx
		syy += dy * dy
	return sxy / sqrt(sxx * syy) if sxx > 0.0 and syy > 0.0 else 0.0


static func env() -> Dictionary:
	var load_avg := ""
	var f := FileAccess.open("/proc/loadavg", FileAccess.READ)
	if f != null:
		load_avg = f.get_line().strip_edges()
		f.close()
	return {"engine": Engine.get_version_info()["string"], "os": OS.get_name(), "cpu": OS.get_processor_name(), "cores": OS.get_processor_count(),
		"debug": OS.is_debug_build(), "loadavg": load_avg}


## 一次尝试的各环计数合计
static func ring_total(t: Dictionary) -> Dictionary:
	var out := Mod575Gen._blank_ring()
	for r in t["rings"]:
		for k in t["rings"][r]:
			out[k] = int(out[k]) + int(t["rings"][r][k])
	return out


## 两轮采样的全部尝试：各块互斥时间合计（微秒）、候选连边总时、build 总时；块合计与候选连边总时之差 = 余项（栈外的记账）
static func block_sum(rows: Array) -> Dictionary:
	var blocks := {}
	var lc := 0
	var build := 0
	var n := 0
	for r: Dictionary in rows:
		for rnd: Array in r["tries"]:
			for t: Dictionary in rnd:
				n += 1
				lc += int(t["lc_us"])
				build += int(t["build_us"])
				for b in t["time"]:
					blocks[b] = int(blocks.get(b, 0)) + int(t["time"][b])
	var sum := 0
	for b in blocks:
		sum += int(blocks[b])
	return {"blocks": blocks, "lc": lc, "build": build, "tries": n, "rest": lc - sum}


## 计数版各环合计（全部尝试）
static func ring_sum(rows: Array) -> Dictionary:
	var out := {}
	for r: Dictionary in rows:
		for t: Dictionary in r["detail"]:
			for ring in t["rings"]:
				if not out.has(int(ring)):
					out[int(ring)] = Mod575Gen._blank_ring()
				for k in t["rings"][ring]:
					out[int(ring)][k] = int(out[int(ring)][k]) + int(t["rings"][ring][k])
	return out


## 每次尝试一对：计数版的数（扫描边数、真正算几何的边数、交叉查询次数）与两轮采样的交叉判断互斥时间（取两轮小者）
static func pairs(rows: Array) -> Dictionary:
	var scanned: Array = []
	var geom: Array = []
	var calls: Array = []
	var us: Array = []
	var lc: Array = []
	for r: Dictionary in rows:
		var d: Array = r["detail"]
		var a: Array = r["tries"][0]
		var b: Array = r["tries"][1]
		for i in d.size():
			if not bool(d[i]["reached_lc"]):
				continue
			var tot := ring_total(d[i])
			scanned.append(int(tot["edges_scanned"]))
			geom.append(int(tot["edges_rings"]))
			calls.append(int(tot["cross_calls"]))
			us.append(mini(int(a[i]["time"].get("交叉判断", 0)), int(b[i]["time"].get("交叉判断", 0))))
			lc.append(mini(int(a[i]["lc_us"]), int(b[i]["lc_us"])))
	return {"scanned": scanned, "geom": geom, "calls": calls, "us": us, "lc": lc}
#endregion
