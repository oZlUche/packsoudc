## MOD-645：全部对照例 × 种子 × 声明顺序（原序 / 交换）× 入口（原入口 / 两遍副本）走一遍，按坐标对齐
class_name Mod645Survey
extends RefCounted

const SEEDS: Array[int] = [6451, 6452, 6453, 6454, 6455]


## 一个例、一个种子：四次构建与对照。{case, seed, runs: {入口: {declared, swapped}}, diffs: {入口: 差异}, untouched}
static func one(base: LatticeShape, c: Dictionary, seed_v: int) -> Dictionary:
	var xs: Array = c["extras"]
	var sw := Mod645Cases.swapped(xs, c["study"])
	var runs := {}
	var diffs := {}
	var untouched := true
	var rng_same := true
	for entry in [Mod645Probe.ORIGINAL, Mod645Probe.TWO_PASS]:
		var pair := {}
		var states: Array = []
		for order in ["declared", "swapped"]:
			var list: Array = xs if order == "declared" else sw
			var b := Mod645Probe.build(base, list, seed_v, entry)
			untouched = untouched and b["extras_before"] == b["extras_after"]
			states.append(b["rng_state"])
			if not b["ok"]:
				pair[order] = {"ok": false, "note": b["note"]}
				continue
			var g: MapGraph = b["graph"]
			var snap := Mod645Probe.snapshot(g)
			pair[order] = {"ok": true, "snap": snap, "rows": Mod645Probe.extra_rows(g, list, c["study"]),
				"check": Mod645Probe.verdict(b["gen"], g), "edges": g.edges.size(), "nodes": g.node_count()}
		rng_same = rng_same and states[0] == states[1]
		runs[entry] = pair
		if pair["declared"]["ok"] and pair["swapped"]["ok"]:
			diffs[entry] = Mod645Probe.diff(pair["declared"]["snap"], pair["swapped"]["snap"])
	var cross := {}
	for order in ["declared", "swapped"]:
		var a: Dictionary = runs[Mod645Probe.ORIGINAL][order]
		var b2: Dictionary = runs[Mod645Probe.TWO_PASS][order]
		if a["ok"] and b2["ok"]:
			cross[order] = Mod645Probe.diff(a["snap"], b2["snap"])
	return {"case": c, "seed": seed_v, "runs": runs, "diffs": diffs, "cross": cross,
		"untouched": untouched, "rng_same": rng_same}


static func all(base: LatticeShape, cfg: HourglassMapConfig) -> Array:
	var out: Array = []
	for c in Mod645Cases.all(base, cfg):
		for s in SEEDS:
			out.append(one(base, c, s))
	return out


## 一组结果里「交换顺序后边集变了」的次数（按入口）；[param skip] 里的例不计
static func order_changes(results: Array, entry: StringName, skip: Array = []) -> int:
	var n := 0
	for res in results:
		if skip.has(res["case"]["id"]):
			continue
		var d: Dictionary = res["diffs"].get(entry, {})
		if d.is_empty() or not (d["only_a"] as Array).is_empty() or not (d["only_b"] as Array).is_empty():
			n += 1
	return n


## 两个入口在同一顺序下边集不同的次数（[param only] 非空时只看这些例）
static func entry_gaps(results: Array, only: Array = []) -> int:
	var n := 0
	for res in results:
		if not only.is_empty() and not only.has(res["case"]["id"]):
			continue
		for order in ["declared", "swapped"]:
			var d: Dictionary = res["cross"].get(order, {})
			if d.is_empty() or not (d["only_a"] as Array).is_empty() or not (d["only_b"] as Array).is_empty():
				n += 1
	return n
