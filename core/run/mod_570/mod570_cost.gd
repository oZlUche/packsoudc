## MOD-570 大型环图重建各阶段耗时与重复工作：根种子 5301～5380 在 large 与 medium，同一进程、原配置。
## 原版 = 原 RingMapGenerator.generate 整次调用（无采样）；分阶段版 = Mod570Gen.generate（各阶段外包计时）；
## 重放 = 自己按 derive_seed 逐次设种子、直接调原 build 与 validate（无计时），记每次 build 结束时的随机状态与失败规则。
## 三遍对齐最终图、尝试次数、失败规则；分阶段版与重放逐次对齐随机状态、是否出图与失败规则。只读，不调配额、不改重试上限。
class_name Mod570Cost
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["large", "medium"]
const FIRST := 5301
const COUNT := 80
const WARM := [5391, 5392, 5393]


static func look(c: Mod570Config) -> Dictionary:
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


static func env() -> Dictionary:
	var load_avg := ""
	var f := FileAccess.open("/proc/loadavg", FileAccess.READ)
	if f != null:
		load_avg = f.get_line().strip_edges()
		f.close()
	return {"engine": Engine.get_version_info()["string"], "os": OS.get_name(), "cpu": OS.get_processor_name(), "cores": OS.get_processor_count(),
		"debug": OS.is_debug_build(), "loadavg": load_avg}


static func run_timed(cfg: RingMapConfig, sd: int) -> Dictionary:
	var gen := Mod570Gen.new()
	var t0 := Time.get_ticks_usec()
	var g := gen.generate(cfg, sd)
	var t := Time.get_ticks_usec() - t0
	var tally := {}
	for k in gen.failure_tally:
		tally[String(k)] = int(gen.failure_tally[k])
	return {"us": t, "attempts": gen.attempts_used, "tally": sorted(tally), "graph": str(g.to_dict()) if g != null else "",
		"tries": gen.tries, "group": group_of(gen.tries), "nested": gen.nested}


static func run_replay(cfg: RingMapConfig, sd: int) -> Dictionary:
	var gen := RingMapGenerator.new()
	var tally := {}
	var made: MapGraph = null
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
		per.append([str(state), g != null, sorted(rules_of(v.failures))])
		for r in v.tally():
			tally[String(r)] = int(tally.get(String(r), 0)) + int(v.tally()[r])
		if g != null and v.ok():
			made = g
			break
	return {"attempts": per.size(), "tally": sorted(tally), "graph": str(made.to_dict()) if made != null else "", "per": per}


static func per_of(tries: Array) -> Array:
	return tries.map(func(t: Dictionary) -> Array:
		var f: Array = t["fails"]
		if not bool(t["built"]):
			f = [{"rule": "build"}]
		return [str(t["state"]), bool(t["built"]), sorted(rules_of(f))])


static func align(o: Dictionary, m: Dictionary, r: Dictionary) -> Array:
	var bad: Array = []
	if int(o["attempts"]) != int(m["attempts"]) or int(o["attempts"]) != int(r["attempts"]):
		bad.append("尝试次数 %d / %d / %d" % [int(o["attempts"]), int(m["attempts"]), int(r["attempts"])])
	if str(o["tally"]) != str(m["tally"]) or str(o["tally"]) != str(r["tally"]):
		bad.append("失败规则不同")
	if String(o["graph"]) != String(m["graph"]) or String(o["graph"]) != String(r["graph"]):
		bad.append("最终图不同")
	if str(per_of(m["tries"])) != str(r["per"]):
		bad.append("逐次随机状态或拒因不同")
	return bad


static func warm() -> void:
	for sc: String in SCALES:
		var cfg := config(sc)
		for sd: int in WARM:
			run_original(cfg, sd)
			run_timed(cfg, sd)
			run_replay(cfg, sd)


## 全部根：偶数根 large 先、奇数根 medium 先；原版与分阶段版先后按根轮换，重放放最后（不计时）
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
			var o: Dictionary
			var m: Dictionary
			if k % 2 == 0:
				o = run_original(cfg, sd)
				m = run_timed(cfg, sd)
			else:
				m = run_timed(cfg, sd)
				o = run_original(cfg, sd)
			var r := run_replay(cfg, sd)
			rows[sc].append({"seed": sd, "group": m["group"], "attempts": m["attempts"], "o_us": o["us"], "m_us": m["us"],
				"tries": m["tries"], "nested": m["nested"], "bad": align(o, m, r)})
	return rows


## 一组根的阶段汇总：各阶段在全部尝试上的合计（毫秒）与占 build 合计的比例；validate 单列；失败尝试与最后一次分开
static func phase_sum(rows: Array) -> Dictionary:
	var all := {}
	var failed := {}
	var last := {}
	var build := 0
	var build_failed := 0
	var validate := 0
	for r: Dictionary in rows:
		var tries: Array = r["tries"]
		for i in tries.size():
			var t: Dictionary = tries[i]
			build += int(t["build_us"])
			validate += int(t["validate_us"])
			var into: Dictionary = last if i == tries.size() - 1 else failed
			if i < tries.size() - 1:
				build_failed += int(t["build_us"])
			for ph in t["phases"]:
				all[ph] = int(all.get(ph, 0)) + int(t["phases"][ph])
				into[ph] = int(into.get(ph, 0)) + int(t["phases"][ph])
	return {"all": all, "failed": failed, "last": last, "build": build, "build_failed": build_failed, "validate": validate}


## 每根每次尝试的各阶段中位数（毫秒）
static func phase_median(rows: Array, ph: String) -> float:
	var xs: Array = []
	for r: Dictionary in rows:
		for t: Dictionary in r["tries"]:
			xs.append(float(t["phases"].get(ph, 0)) / 1000.0)
	return median(xs)
