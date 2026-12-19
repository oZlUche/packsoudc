## MOD-577 休息与商店覆盖失败最早可判断的阶段（离线评估）：free_mode 环图原配置，large / medium，根 5301～5380。
## 每根：原版 RingMapGenerator.generate 一次、Mod577Gen.generate 两轮（隔离：各自新建生成器与随机数）；对齐最终图、尝试次数、拒因统计，
## 逐次核离线副本的最终类型 = 原图最终类型。每次尝试在 13 个步骤点各用四种口径判一次，与原校验的覆盖拒因逐次对比。
class_name Mod577Profile
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["large", "medium"]
const FIRST := 5301
const COUNT := 80
const FOCUS := 5377


static func look(c: Mod577Config) -> Dictionary:
	return {"why": c.why()}


static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


static func rules_of(fails: Array) -> Array:
	var out := {}
	for f: Dictionary in fails:
		out[String(f["rule"])] = true
	var ks: Array = out.keys()
	ks.sort()
	return ks


static func _tally(gen: MapGenerator) -> String:
	var ks: Array = gen.failure_tally.keys()
	ks.sort()
	return ",".join(ks.map(func(k: Variant) -> String: return "%s:%s" % [k, gen.failure_tally[k]]))


## 一根：{seed, attempts, rows, bad}；rows = 每次尝试（到了类型分配的）的判定行
static func run_root(cfg: RingMapConfig, sd: int) -> Dictionary:
	var o := RingMapGenerator.new()
	var og := o.generate(cfg, sd)
	var m1 := Mod577Gen.new()
	var g1 := m1.generate(cfg, sd)
	var m2 := Mod577Gen.new()
	var g2 := m2.generate(cfg, sd)
	var bad: Array = []
	var os := str(og.to_dict()) if og != null else ""
	if os != (str(g1.to_dict()) if g1 != null else ""):
		bad.append("最终图：原版 不同于 第一轮")
	if os != (str(g2.to_dict()) if g2 != null else ""):
		bad.append("最终图：原版 不同于 第二轮")
	if o.attempts_used != m1.attempts_used or o.attempts_used != m2.attempts_used:
		bad.append("尝试次数 %d / %d / %d" % [o.attempts_used, m1.attempts_used, m2.attempts_used])
	if _tally(o) != _tally(m1) or _tally(o) != _tally(m2):
		bad.append("拒因统计不同")
	var rows: Array = []
	for i in m1.tries.size():
		var att: Dictionary = m1.tries[i]
		if not bool(att["reached_typing"]):
			continue
		var row := analyse(cfg, att)
		row["seed"] = sd
		row["i"] = i
		var tr2: Dictionary = m2.tries[i] if i < m2.tries.size() else {}
		if str(_digest(att)) != str(_digest(tr2)):
			bad.append("第 %d 次：两轮快照不同" % i)
		if not bool(row["aligned"]):
			bad.append("第 %d 次：副本最终类型 不同于 原图" % i)
		rows.append(row)
	return {"seed": sd, "attempts": o.attempts_used, "rows": rows, "bad": bad}


static func _digest(att: Dictionary) -> Array:
	if att.is_empty():
		return []
	return (att["snaps"] as Array).map(func(s: Dictionary) -> String: return str(s["types"]).md5_text() + str(s["fixed"].keys()))


## 一次尝试：原校验拒因、各口径每一步判没判必败、首个判出的步、天真口径「被救回」的步、各步耗时与判定开销
static func analyse(cfg: RingMapConfig, att: Dictionary) -> Dictionary:
	var g: MapGraph = att["graph"]
	var snaps: Array = att["snaps"]
	var rules := rules_of(att["fails"])
	var cov := rules.has("coverage")
	var by_mode := {}
	for mode: String in Mod577Bound.MODES:
		var steps: Array = []
		var first := -1
		var us: Array = []
		var miss_at := {}
		for k in snaps.size():
			var j := Mod577Bound.judge(g, cfg, snaps[k], mode, k, snaps[0]["absorbed"])
			steps.append(bool(j["fail"]))
			us.append(int(j["us"]))
			if bool(j["fail"]) and first < 0:
				first = k
				miss_at = j["by"]
		by_mode[mode] = {"steps": steps, "first": first, "us": us, "by": miss_at}
	var final_by: Dictionary = Mod577Bound.judge(g, cfg, snaps[-1], "naive", snaps.size() - 1)["by"]
	return {"built": bool(att["built"]), "rules": rules, "coverage": cov, "aligned": str(att["copy_types"]) == str(att["final_types"]),
		"modes": by_mode, "step_us": (snaps as Array).map(func(s: Dictionary) -> int: return int(s["us"])),
		"made": (snaps as Array).map(func(s: Dictionary) -> Dictionary: return s["made"]), "gone": (snaps as Array).map(func(s: Dictionary) -> Dictionary: return s["gone"]),
		"fixed_changed": Mod577Bound.fixed_changed(snaps), "final_by": final_by, "danger_havens": _danger_havens(g, cfg, snaps[-1]),
		"build_us": int(att.get("build_us", 0)) - int(att.get("copy_us", 0)), "rest_us": int(att["typing_rest_us"]), "validate_us": int(att["validate_us"]),
		"nodes": g.node_count(), "need": Mod577Bound.needs(g, cfg).size()}


static func _danger_havens(g: MapGraph, cfg: RingMapConfig, snap: Dictionary) -> int:
	var n := 0
	for id in g.node_ids():
		if g.get_node(id).danger > cfg.no_haven_in_danger_above and cfg.coverage.has(String(snap["types"][id])):
			n += 1
	return n


static func measure(first: int = FIRST, count: int = COUNT, scales: Array = SCALES) -> Dictionary:
	var out := {}
	for sc: String in scales:
		var cfg := config(sc)
		var roots: Array = []
		for k in count:
			roots.append(run_root(cfg, first + k))
		out[sc] = roots
	return out


## 一档汇总：每种口径 × 每步：判必败次数、其中原校验覆盖拒的（对）、覆盖没拒的（误判，再分「别的规则拒」与「整张通过」）；
## 首个判出步的分布；覆盖拒了却到最后都没判出的（未判出）；天真口径被救回的；各步新增 / 移除喘气处次数
static func summary(roots: Array) -> Dictionary:
	var n := Mod577Typer.STEPS.size()
	var rows: Array = []
	var bad: Array = []
	for r: Dictionary in roots:
		rows.append_array(r["rows"])
		for b in r["bad"]:
			bad.append("%d：%s" % [r["seed"], b])
	var per := {}
	var first := {}
	var undetected := {}
	for mode: String in Mod577Bound.MODES:
		var cells: Array = []
		for k in n:
			cells.append({"hit": 0, "right": 0, "other_rule": 0, "passed": 0})
		per[mode] = cells
		first[mode] = {}
		undetected[mode] = 0
	var cov_n := 0
	var made := {}
	var gone := {}
	var fixed_bad: Array = []
	var danger_havens := 0
	var judge_us := {}
	var step_us: Array = []
	for k in n:
		step_us.append([])
	var tail_us := []
	var val_us := []
	var build_us := []
	for row: Dictionary in rows:
		var cov := bool(row["coverage"])
		var passed := (row["rules"] as Array).is_empty()
		if cov:
			cov_n += 1
		for k in n:
			(step_us[k] as Array).append(int(row["step_us"][k]))
			for t in row["made"][k]:
				made["%s|%s" % [Mod577Typer.STEPS[k], t]] = int(made.get("%s|%s" % [Mod577Typer.STEPS[k], t], 0)) + (row["made"][k][t] as Array).size()
			for t in row["gone"][k]:
				gone["%s|%s" % [Mod577Typer.STEPS[k], t]] = int(gone.get("%s|%s" % [Mod577Typer.STEPS[k], t], 0)) + (row["gone"][k][t] as Array).size()
		tail_us.append(int(row["rest_us"]))
		val_us.append(int(row["validate_us"]))
		build_us.append(int(row["build_us"]))
		fixed_bad.append_array(row["fixed_changed"])
		danger_havens += int(row["danger_havens"])
		for mode: String in Mod577Bound.MODES:
			var md: Dictionary = row["modes"][mode]
			for k in n:
				(judge_us.get_or_add("%s|%d" % [mode, k], []) as Array).append(int(md["us"][k]))
				if bool(md["steps"][k]):
					var c: Dictionary = per[mode][k]
					c["hit"] += 1
					if cov:
						c["right"] += 1
					elif passed:
						c["passed"] += 1
					else:
						c["other_rule"] += 1
			var f := int(md["first"])
			if cov:
				if f < 0:
					undetected[mode] += 1
				else:
					first[mode][f] = int(first[mode].get(f, 0)) + 1
	return {"attempts": rows.size(), "coverage_fails": cov_n, "per": per, "first": first, "undetected": undetected, "made": made, "gone": gone,
		"fixed_bad": fixed_bad, "danger_havens": danger_havens, "judge_us": judge_us, "step_us": step_us, "rest_us": tail_us, "validate_us": val_us,
		"build_us": build_us, "bad": bad, "rows": rows}


static func median(xs: Array) -> float:
	if xs.is_empty():
		return 0.0
	var s := xs.duplicate()
	s.sort()
	var m := floori(s.size() / 2.0)
	return float(s[m]) if s.size() % 2 == 1 else (float(s[m - 1]) + float(s[m])) / 2.0


static func env() -> Dictionary:
	var load_avg := ""
	var f := FileAccess.open("/proc/loadavg", FileAccess.READ)
	if f != null:
		load_avg = f.get_line().strip_edges()
		f.close()
	return {"engine": Engine.get_version_info()["string"], "os": OS.get_name(), "cpu": OS.get_processor_name(), "cores": OS.get_processor_count(),
		"debug": OS.is_debug_build(), "loadavg": load_avg}
