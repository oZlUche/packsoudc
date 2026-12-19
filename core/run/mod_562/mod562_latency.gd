## MOD-562 大型环图重试实际耗时与主要开销：同一进程、原配置，根种子 5301～5380 在 large 与 medium 各跑三遍并计时（微秒）：
## 原版 = 原 RingMapGenerator.generate 整次调用；计时版 = 记录用生成器 Mod562Gen 的 generate（每次 build、validate 各计时）；
## 重放 = 自己按 derive_seed 逐次设种子、直接调原 build 与 validate（各计时），通过即停。先预热，再按根种子交替两档与三种跑法的先后。
## 三遍对齐每根的最终图（to_dict 字符串）、尝试次数与失败规则；按首轮通过 / 覆盖重试 / 其他拒因分组给中位数、P95、最大值与偏高根。
## 计时只包住生成调用本身，不含输出、进程启动与证据整理。只读，不调配额、不提前布点、不改重试上限。
class_name Mod562Latency
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["large", "medium"]
const FIRST := 5301
const COUNT := 80
const WARM := [5391, 5392, 5393]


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


## 一根的分组：一次就过 = 首轮通过；有过覆盖拒绝 = 覆盖重试；其余重试 = 其他拒因
static func group_of(tries: Array) -> String:
	if tries.size() == 1:
		return "首轮通过"
	for t: Dictionary in tries:
		if rules_of(t["fails"]).has("coverage"):
			return "覆盖重试"
	return "其他拒因"


static func run_original(cfg: RingMapConfig, sd: int) -> Dictionary:
	var gen := RingMapGenerator.new()
	var t0 := Time.get_ticks_usec()
	var g := gen.generate(cfg, sd)
	var t := Time.get_ticks_usec() - t0
	var tally := {}
	for k in gen.failure_tally:
		tally[String(k)] = int(gen.failure_tally[k])
	return {"us": t, "attempts": gen.attempts_used, "tally": sorted(tally), "graph": str(g.to_dict()) if g != null else ""}


static func run_timed(cfg: RingMapConfig, sd: int) -> Dictionary:
	var gen := Mod562Gen.new()
	var t0 := Time.get_ticks_usec()
	var g := gen.generate(cfg, sd)
	var t := Time.get_ticks_usec() - t0
	var tally := {}
	for k in gen.failure_tally:
		tally[String(k)] = int(gen.failure_tally[k])
	var b := 0
	var v := 0
	for r: Dictionary in gen.tries:
		b += int(r["build_us"])
		v += int(r["validate_us"])
	return {"us": t, "attempts": gen.attempts_used, "tally": sorted(tally), "graph": str(g.to_dict()) if g != null else "",
		"build_us": b, "validate_us": v, "tries": gen.tries, "group": group_of(gen.tries)}


static func run_replay(cfg: RingMapConfig, sd: int) -> Dictionary:
	var gen := RingMapGenerator.new()
	var tally := {}
	var b := 0
	var vt := 0
	var made: MapGraph = null
	var n := 0
	var t0 := Time.get_ticks_usec()
	for i in MapGenerator.MAX_ATTEMPTS:
		n += 1
		var rng := RandomNumberGenerator.new()
		rng.seed = my_seed(sd, i)
		gen.build_note = ""
		var tb := Time.get_ticks_usec()
		var g := gen.build(cfg, rng)
		b += Time.get_ticks_usec() - tb
		var v := MapValidation.new()
		if g == null:
			v.fail(&"build", gen.build_note if gen.build_note != "" else "x")
		else:
			var tv := Time.get_ticks_usec()
			gen.validate(g, v)
			vt += Time.get_ticks_usec() - tv
		for r in v.tally():
			tally[String(r)] = int(tally.get(String(r), 0)) + int(v.tally()[r])
		if g != null and v.ok():
			made = g
			break
	var t := Time.get_ticks_usec() - t0
	return {"us": t, "attempts": n, "tally": sorted(tally), "graph": str(made.to_dict()) if made != null else "", "build_us": b, "validate_us": vt}


## 三遍对齐：最终图、尝试次数、失败规则
static func align(o: Dictionary, m: Dictionary, r: Dictionary) -> Array:
	var bad: Array = []
	if int(o["attempts"]) != int(m["attempts"]) or int(o["attempts"]) != int(r["attempts"]):
		bad.append("尝试次数 %d / %d / %d" % [int(o["attempts"]), int(m["attempts"]), int(r["attempts"])])
	if str(o["tally"]) != str(m["tally"]) or str(o["tally"]) != str(r["tally"]):
		bad.append("失败规则不同")
	if String(o["graph"]) != String(m["graph"]) or String(o["graph"]) != String(r["graph"]):
		bad.append("最终图不同")
	return bad


static func warm() -> void:
	for sc: String in SCALES:
		var cfg := config(sc)
		for sd: int in WARM:
			run_original(cfg, sd)
			run_timed(cfg, sd)
			run_replay(cfg, sd)


## 全部根：每根先后交替（偶数根 large 先、奇数根 medium 先；三种跑法的先后按根轮换）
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
			var res := {}
			for j in 3:
				match (j + k) % 3:
					0:
						res["o"] = run_original(cfg, sd)
					1:
						res["m"] = run_timed(cfg, sd)
					2:
						res["r"] = run_replay(cfg, sd)
			var m: Dictionary = res["m"]
			rows[sc].append({"seed": sd, "group": m["group"], "attempts": m["attempts"], "o_us": res["o"]["us"], "m_us": m["us"],
				"r_us": res["r"]["us"], "build_us": m["build_us"], "validate_us": m["validate_us"],
				"r_build_us": res["r"]["build_us"], "r_validate_us": res["r"]["validate_us"],
				"bad": align(res["o"], m, res["r"]), "per_try": (m["tries"] as Array).map(func(t: Dictionary) -> Array: return [int(t["build_us"]), int(t["validate_us"])])})
	return rows


static func pct(xs: Array, p: float) -> float:
	if xs.is_empty():
		return 0.0
	var s := xs.duplicate()
	s.sort()
	var idx := clampi(ceili(p * float(s.size())) - 1, 0, s.size() - 1)
	return float(s[idx])


static func median(xs: Array) -> float:
	if xs.is_empty():
		return 0.0
	var s := xs.duplicate()
	s.sort()
	var n := s.size()
	@warning_ignore("integer_division")
	return float(s[n / 2]) if n % 2 == 1 else (float(s[n / 2 - 1]) + float(s[n / 2])) / 2.0


## 一组的统计（毫秒）：样本、中位数、P95、最大（根）
static func stats(rows: Array, key: String) -> Dictionary:
	var xs: Array = rows.map(func(r: Dictionary) -> float: return float(r[key]) / 1000.0)
	var top := {}
	for r: Dictionary in rows:
		if top.is_empty() or int(r[key]) > int(top[key]):
			top = r
	return {"n": xs.size(), "median": median(xs), "p95": pct(xs, 0.95), "max": float(top.get(key, 0)) / 1000.0, "max_seed": int(top.get("seed", -1))}


## 偏高根：原版总耗时 超过 该档中位数的 3 倍
static func outliers(rows: Array) -> Array:
	var med := median(rows.map(func(r: Dictionary) -> float: return float(r["o_us"])))
	return rows.filter(func(r: Dictionary) -> bool: return float(r["o_us"]) > 3.0 * med)


static func env() -> Dictionary:
	var load_avg := ""
	var f := FileAccess.open("/proc/loadavg", FileAccess.READ)
	if f != null:
		load_avg = f.get_line().strip_edges()
		f.close()
	return {"engine": Engine.get_version_info()["string"], "os": OS.get_name(), "cpu": OS.get_processor_name(), "cores": OS.get_processor_count(),
		"debug": OS.is_debug_build(), "loadavg": load_avg}


static func look(c: Mod562Config) -> Dictionary:
	if c.why() != "":
		return {"shown": false, "why": c.why()}
	return {"shown": true}
