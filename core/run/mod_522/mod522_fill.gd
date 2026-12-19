## MOD-522：不同环槽数下内环投影与实际填点。
## 独立推导：锚点按整数算（内环槽 s 与本环槽 t 的距离 = |t × 内环槽数 − s × 本环槽数| 折成环，
## 有锚 <=> 2 × 距离 ≤ (2 × edge_max_slot_offset + 1) × 内环槽数），按同一随机状态重放理想位置、逐步找锚、避重和退回理想槽，
## 与原 _choose_filled_slots / _anchored 的所选槽、随机状态逐项比；浮点与整数在半槽临界处不一致的另列。
## 实图再按选中的槽核「可接」（有锚）与候选、成图里的实际向内连边。只读，不改宿主。
class_name Mod522Fill
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"


#region 小工具
## 整数判锚：内环槽 s（共 n_in）与本环槽 t（共 n）之间的距离 × n_in
static func dist_scaled(t: int, s: int, n: int, n_in: int) -> int:
	var m := n * n_in
	var f := posmod(t * n_in - s * n, m)
	return mini(f, m - f)


static func anchored_exact(t: int, inner: Array, n: int, n_in: int, max_slot: int) -> bool:
	for s in inner:
		if 2 * dist_scaled(t, int(s), n, n_in) <= (2 * max_slot + 1) * n_in:
			return true
	return false


## 本环槽 t 向内够得着的内环槽（整数判）
static func reach_of(t: int, inner: Array, n: int, n_in: int, max_slot: int) -> Array:
	var out: Array = []
	for s in inner:
		if 2 * dist_scaled(t, int(s), n, n_in) <= (2 * max_slot + 1) * n_in:
			out.append(int(s))
	return out


static func cap_of(slots: int, fill_cap: float) -> int:
	var cap := mini(slots - 1, floori(float(slots) * fill_cap))
	return maxi(1, cap)


## 浮点判锚（独立写一遍原来的算法：投影成小数再量环形距离），只用来解释半槽临界处的差别
static func anchored_float(t: int, inner: Array, n: int, n_in: int, max_slot: int) -> bool:
	for s in inner:
		var a := float(int(s)) / float(n_in) * float(n)
		var diff := fposmod(float(t) - a, float(n))
		if minf(diff, float(n) - diff) <= float(max_slot) + 0.5:
			return true
	return false


static func host_anchored(t: int, inner: Array, n: int, n_in: int, max_slot: int) -> bool:
	var anchors: Array[float] = []
	for s in inner:
		anchors.append(float(int(s)) / float(maxi(1, n_in)) * float(n))
	return RingMapGenerator._anchored(t, anchors, float(max_slot) + 0.5, n)
#endregion


#region 独立推导
## rng 已摆到原状态
static func my_fill(slots: int, want: int, inner: Array, inner_slots: int, max_slot: int, fill_cap: float,
		rng: RandomNumberGenerator, exact: bool = true) -> Dictionary:
	var cap := cap_of(slots, fill_cap)
	var n := cap if want <= 0 or want >= slots else want
	n = mini(n, cap)
	var row := {"slots": slots, "want": want, "cap": cap, "n": n, "inner": inner.duplicate(), "inner_slots": inner_slots,
		"full": false, "offset": -1.0, "stride": 0.0, "steps": [], "out": []}
	if n >= slots:
		row["full"] = true
		for s in slots:
			(row["out"] as Array).append(s)
		return row
	var stride := float(slots) / float(n)
	var offset := rng.randf() * stride
	row["stride"] = stride
	row["offset"] = offset
	var picked := {}
	for k in n:
		var ideal := offset + float(k) * stride
		var base := posmod(roundi(ideal), slots)
		var best := -1
		var d := 0
		var looked: Array = []
		while d <= floori(stride) and best < 0:
			for sign_ in [1, -1]:
				var s := posmod(base + sign_ * d, slots)
				if picked.has(s):
					looked.append("%d 已占" % s)
					continue
				var ok := anchored_exact(s, inner, slots, maxi(1, inner_slots), max_slot) if exact \
					else anchored_float(s, inner, slots, maxi(1, inner_slots), max_slot)
				if not ok:
					looked.append("%d 无锚" % s)
					continue
				best = s
				break
			d += 1
		var how := "有锚"
		var moved := 0
		if best < 0:
			how = "退回理想槽"
			best = base
			var tries := 0
			while picked.has(best) and tries < slots:
				best = posmod(best + 1, slots)
				tries += 1
			moved = tries
			if moved > 0:
				how = "退回理想槽后往后挪 %d" % moved
		picked[best] = true
		(row["steps"] as Array).append({"k": k, "ideal": ideal, "base": base, "pick": best, "how": how, "step": d - 1 if how == "有锚" else -1,
			"looked": looked, "reach": reach_of(best, inner, slots, maxi(1, inner_slots), max_slot)})
	for s in slots:
		if picked.has(s):
			(row["out"] as Array).append(s)
	return row
#endregion


#region 宿主（合成）
static func synth_cfg(max_slot: int, fill_cap: float) -> RingMapConfig:
	var cfg := RingMapConfig.new()
	cfg.edge_max_slot_offset = max_slot
	cfg.fill_cap = fill_cap
	return cfg


static func host_fill(slots: int, want: int, inner: Array, inner_slots: int, max_slot: int, fill_cap: float, sd: int) -> Dictionary:
	var gen := RingMapGenerator.new()
	gen._cfg = synth_cfg(max_slot, fill_cap)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	gen._rng = rng
	var typed: Array[int] = []
	for s in inner:
		typed.append(int(s))
	var out := Array(gen._choose_filled_slots(slots, want, typed, inner_slots))
	return {"out": out, "rng_after": rng.state}


## 一格：原选法 + 独立重放，逐项比；另记浮点判锚与整数判锚不同的槽
static func check(slots: int, want: int, inner: Array, inner_slots: int, max_slot: int, fill_cap: float, sd: int) -> Dictionary:
	var h := host_fill(slots, want, inner, inner_slots, max_slot, fill_cap, sd)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var mine := my_fill(slots, want, inner, inner_slots, max_slot, fill_cap, rng)
	var bad: Array = []
	var by_float := false
	if str(h["out"]) != str(mine["out"]):
		# 半槽临界：整数判与浮点判不同时，用浮点判再放一遍；一致就记「浮点临界」，不算不一致
		var r2 := RandomNumberGenerator.new()
		r2.seed = sd
		var alt := my_fill(slots, want, inner, inner_slots, max_slot, fill_cap, r2, false)
		if str(h["out"]) == str(alt["out"]) and not float_diff(slots, inner, inner_slots, max_slot).is_empty():
			by_float = true
			mine["float_out"] = alt["out"]
		else:
			bad.append("所选槽：原 %s，独立 %s" % [h["out"], mine["out"]])
	if int(h["rng_after"]) != rng.state:
		bad.append("随机状态不同")
	mine["by_float"] = by_float
	mine["float_diff"] = float_diff(slots, inner, inner_slots, max_slot)
	mine["host_out"] = h["out"]
	mine["rng_used"] = 0 if bool(mine["full"]) else 1
	mine["seed"] = sd
	mine["bad"] = bad
	return mine


## 浮点判锚与整数判锚不同的槽
static func float_diff(slots: int, inner: Array, inner_slots: int, max_slot: int) -> Array:
	var out: Array = []
	for t in slots:
		var a := host_anchored(t, inner, slots, maxi(1, inner_slots), max_slot)
		var b := anchored_exact(t, inner, slots, maxi(1, inner_slots), max_slot)
		if a != b:
			out.append({"slot": t, "float": a, "exact": b})
	return out
#endregion


#region 情形
static func scenes() -> Array:
	return [
		{"name": "跨零", "slots": 12, "want": 3, "inner": [0], "inner_slots": 6, "max_slot": 1, "cap": 0.9, "seed": 5221},
		{"name": "半槽临界", "slots": 5, "want": 2, "inner": [1], "inner_slots": 2, "max_slot": 1, "cap": 0.9, "seed": 5222},
		{"name": "不同槽数", "slots": 16, "want": 10, "inner": [0, 2, 3, 5, 7, 8], "inner_slots": 10, "max_slot": 1, "cap": 0.9, "seed": 5223},
		{"name": "内环无锚", "slots": 10, "want": 4, "inner": [], "inner_slots": 6, "max_slot": 1, "cap": 0.9, "seed": 5224},
		{"name": "锚在一步之外", "slots": 12, "want": 6, "inner": [3], "inner_slots": 6, "max_slot": 0, "cap": 0.9, "seed": 5225},
		{"name": "相邻理想槽抢同一锚", "slots": 12, "want": 6, "inner": [0], "inner_slots": 4, "max_slot": 1, "cap": 0.9, "seed": 5226},
		{"name": "退回理想槽撞占", "slots": 8, "want": 7, "inner": [0], "inner_slots": 8, "max_slot": 0, "cap": 0.9, "seed": 5227},
		{"name": "填充上限·要得太多", "slots": 10, "want": 12, "inner": [0, 3, 6], "inner_slots": 9, "max_slot": 1, "cap": 0.6, "seed": 5228},
		{"name": "填充上限·自动", "slots": 10, "want": 0, "inner": [0, 3, 6], "inner_slots": 9, "max_slot": 1, "cap": 0.9, "seed": 5229},
		{"name": "浮点半槽临界", "slots": 39, "want": 13, "inner": [15], "inner_slots": 26, "max_slot": 0, "cap": 0.9, "seed": 5231},
		{"name": "一个槽的环全填", "slots": 1, "want": 1, "inner": [0], "inner_slots": 1, "max_slot": 1, "cap": 0.9, "seed": 5230},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


static func run_scene(s: Dictionary) -> Dictionary:
	var r := check(int(s["slots"]), int(s["want"]), s["inner"], int(s["inner_slots"]), int(s["max_slot"]), float(s["cap"]), int(s["seed"]))
	r["name"] = s["name"]
	r["max_slot"] = s["max_slot"]
	return r
#endregion


## 随机槽表：本环 4～30 槽、内环 1～30 槽随机占、要 0～槽数+2、edge_max_slot_offset 0～2、fill_cap 0.5～0.95
static func fuzz(count: int, sd: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var out := {"runs": 0, "bad": 0, "by_float": 0, "fallback": 0, "moved": 0, "far": 0, "first_bad": []}
	for i in count:
		var n := r.randi_range(4, 30)
		var nin := r.randi_range(1, 30)
		var inner: Array = []
		for s in nin:
			if r.randf() < 0.55:
				inner.append(s)
		var c := check(n, r.randi_range(0, n + 2), inner, nin, r.randi_range(0, 2), r.randf_range(0.5, 0.95), r.randi())
		out["runs"] += 1
		if not (c["bad"] as Array).is_empty():
			out["bad"] += 1
			if (out["first_bad"] as Array).is_empty():
				out["first_bad"] = [c]
		if c["by_float"]:
			out["by_float"] += 1
		for st: Dictionary in c["steps"]:
			if String(st["how"]).begins_with("退回"):
				out["fallback"] += 1
			if String(st["how"]).contains("挪"):
				out["moved"] += 1
			if int(st["step"]) >= 2:
				out["far"] += 1
	return out


#region 正式环图
static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	if scale == "":
		return cfg
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


static func _inward(g: MapGraph, id: int) -> Array:
	var r := int(g.get_node(id).layout.get("ring", 0))
	var out: Array = []
	for e in g.edges:
		var o := -1
		if e.from_id == id:
			o = e.to_id
		elif e.to_id == id:
			o = e.from_id
		if o >= 0 and int(g.get_node(o).layout.get("ring", 0)) == r - 1:
			out.append(o)
	out.sort()
	return out


## 一次生成：每环选槽逐项重放；成图（最后一轮）每个点：可接的内环槽、候选连边与成图实际向内连边
static func real(sd: int, scale: String = "") -> Dictionary:
	var gen := Mod522Gen.new()
	var made := gen.generate(config(scale), sd)
	if gen.calls.is_empty():
		return {"seed": sd, "scale": scale, "made": false, "bad": ["没跑到选槽"]}
	var rows: Array = []
	var bad: Array = []
	for c: Dictionary in gen.calls:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(c["rng"]["seed"])
		rng.state = int(c["rng"]["state"])
		var mine := my_fill(int(c["slots"]), int(c["want"]), c["inner"], int(c["inner_slots"]), int(c["max_slot"]), float(c["fill_cap"]), rng)
		var row := {"slots": c["slots"], "want": c["want"], "n": mine["n"], "cap": mine["cap"], "inner_slots": c["inner_slots"],
			"inner": c["inner"], "out": c["out"], "steps": mine["steps"], "full": mine["full"], "same": str(mine["out"]) == str(c["out"]),
			"rng_same": rng.state == int(c["rng_after"])}
		if not bool(row["same"]):
			var r2 := RandomNumberGenerator.new()
			r2.seed = int(c["rng"]["seed"])
			r2.state = int(c["rng"]["state"])
			var alt := my_fill(int(c["slots"]), int(c["want"]), c["inner"], int(c["inner_slots"]), int(c["max_slot"]), float(c["fill_cap"]), r2, false)
			row["by_float"] = str(alt["out"]) == str(c["out"])
			if not bool(row["by_float"]):
				bad.append("选槽：原 %s，独立 %s" % [c["out"], mine["out"]])
		if not bool(row["rng_same"]):
			bad.append("随机状态不同")
		rows.append(row)
	# 成图：只核最后一轮（同一轮里 _make_ring_nodes 由内向外，calls 末尾 ring_count 次就是它）
	var nodes: Array = []
	var stats := {"nodes": 0, "core": 0, "anchored": 0, "unanchored": 0, "cand_in": 0, "cand_none": 0, "final_in": 0, "final_none": 0,
		"anchored_no_cand": 0, "unanchored_cand": 0, "cand_outside": 0, "core_final_none": 0}
	if made != null:
		var rc := int(made.layout_meta.get("ring_count", 0))
		var last: Array = gen.calls.slice(gen.calls.size() - rc)
		var cand := MapGraph.from_dict(gen.linked)
		var ms := int(made.layout_meta.get("edge_max_slot_offset", 1))
		for i in rc:
			var r := i + 1
			var c: Dictionary = last[i]
			var chosen := {}
			for id in made.node_ids():
				var n := made.get_node(id)
				if int(n.layout.get("ring", -1)) == r:
					chosen[int(n.layout["order"])] = id
			var keys: Array = chosen.keys()
			keys.sort()
			if str(keys) != str(c["out"]):
				bad.append("第 %d 环成图槽 %s != 选槽 %s" % [r, keys, c["out"]])
			for t in keys:
				var id := int(chosen[t])
				var reach: Array = reach_of(int(t), c["inner"], int(c["slots"]), maxi(1, int(c["inner_slots"])), ms)
				var cin := _inward(cand, id)
				var fin := _inward(made, id)
				var cand_slots: Array = cin.map(func(x: Variant) -> int: return int(cand.get_node(int(x)).layout.get("order", 0)))
				var row := {"ring": r, "slot": t, "id": id, "reach": reach if r > 1 else ["核心"], "cand": cand_slots if r > 1 else (["核心"] if not cin.is_empty() else []),
					"final": fin.size()}
				nodes.append(row)
				stats["nodes"] += 1
				if r == 1:
					stats["core"] += 1
					if fin.is_empty():
						stats["core_final_none"] += 1
					continue
				if reach.is_empty():
					stats["unanchored"] += 1
				else:
					stats["anchored"] += 1
				if cin.is_empty():
					stats["cand_none"] += 1
				else:
					stats["cand_in"] += 1
				if fin.is_empty():
					stats["final_none"] += 1
				else:
					stats["final_in"] += 1
				if not reach.is_empty() and cin.is_empty():
					stats["anchored_no_cand"] += 1
				if reach.is_empty() and not cin.is_empty():
					stats["unanchored_cand"] += 1
				for cs in cand_slots:
					if not reach.has(int(cs)):
						stats["cand_outside"] += 1
	return {"seed": sd, "scale": scale, "made": made != null, "attempts": gen.attempts_used, "calls": gen.calls.size(), "rows": rows,
		"nodes": nodes, "stats": stats, "bad": bad}
#endregion


static func scan(scale: String, start: int, span: int) -> Dictionary:
	var out := {"scale": scale, "maps": 0, "made": 0, "calls": 0, "steps": 0, "fallback": 0, "moved": 0, "far": 0, "by_float": 0, "bad": 0}
	var keys := ["nodes", "core", "anchored", "unanchored", "cand_in", "cand_none", "final_in", "final_none", "anchored_no_cand", "unanchored_cand", "cand_outside", "core_final_none"]
	for k in keys:
		out[k] = 0
	for sd in range(start, start + span):
		var r := real(sd, scale)
		out["maps"] += 1
		out["bad"] += (r["bad"] as Array).size()
		if not r.get("made", false):
			continue
		out["made"] += 1
		for c: Dictionary in r["rows"]:
			out["calls"] += 1
			if c.get("by_float", false):
				out["by_float"] += 1
			for st: Dictionary in c["steps"]:
				out["steps"] += 1
				if String(st["how"]).begins_with("退回"):
					out["fallback"] += 1
				if String(st["how"]).contains("挪"):
					out["moved"] += 1
				if int(st["step"]) >= 2:
					out["far"] += 1
		for k in keys:
			out[k] += int(r["stats"][k])
	return out


static func look(cfg: Mod522Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod522Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	var real_rows: Array = []
	for p: Array in REAL:
		real_rows.append(real(int(p[0]), String(p[1])))
	return {"rows": rows, "real": real_rows}


const REAL := [[5221, ""], [5222, "small"], [5223, "medium"], [5224, "large"]]
