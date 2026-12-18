## MOD-356：按局抽样与配对差值区间。照 BalanceStatistics 的口径独立重算入样明细：
## 按局抽整组时每组实际进了几个值、哪几行没进、为什么没进；逐对取差时每对的差值或丢掉的原因；
## 分位的插值位置。原统计只读，同种子另跑一次对照端点；不重做对战，不改原结果。
class_name Mod356Clusters
extends RefCounted

const K := preload("res://core/run/mod_356/mod356_keys.gd")
const S := preload("res://core/run/calibration/balance_statistics.gd")


## 一个值能不能入样：null → missing；不是数 → not_number；非有限（NaN / 无限）→ not_finite；否则 ok
static func _why(v: Variant) -> String:
	if v == null:
		return "missing"
	if not (v is int or v is float):
		return "not_number"
	if not is_finite(float(v)):
		return "not_finite"
	return "ok"


## 估计方向：没有样本 → none；等于 0 → zero；大于 0 → up；小于 0 → down
static func dir_of(v: Variant) -> String:
	if v == null:
		return "none"
	var f := float(v)
	if not is_finite(f):
		return "none"
	if f == 0.0:
		return "zero"
	return "up" if f > 0.0 else "down"


## 分位插值明细：{n, p, h, lo, hi, w, value}；空表 value 为 null
static func quantile_view(values: Array, p: float) -> Dictionary:
	var s := S.clean(values)
	var n := s.size()
	var out := {"n": n, "p": p, "h": null, "lo": null, "hi": null, "w": null, "value": null}
	if n == 0:
		return out
	var h := (n - 1) * clampf(p, 0.0, 1.0)
	var lo := floori(h)
	var hi := mini(lo + 1, n - 1)
	out["h"] = h
	out["lo"] = lo
	out["hi"] = hi
	out["w"] = h - lo
	out["value"] = s[lo] + (h - lo) * (s[hi] - s[lo])
	return out


## 按组明细。[param values] 与 [param clusters] 一一对应；多出来的行单列 unpaired_rows。
## 返回 {groups: [{id, rows, kept, dropped: [{row, why}], n, sum, mean}], order, n, clusters, row_mean, group_mean,
##       unpaired_rows, dropped, bad_kept}
## bad_kept = 原 cluster_bootstrap 会收进组里、但不是有限数的行（它只滤 null）
static func clusters_view(values: Array, clusters: Array) -> Dictionary:
	var by := {}
	var order: Array = []
	var dropped: Array = []
	var bad_kept: Array = []
	var m := mini(values.size(), clusters.size())
	for i in m:
		var why := _why(values[i])
		if why != "missing" and why != "ok":
			bad_kept.append({"row": i, "why": why})
		if why != "ok":
			dropped.append({"row": i, "why": why, "cluster": clusters[i]})
		var c: Variant = clusters[i]
		if not by.has(c):
			by[c] = {"id": c, "rows": [], "kept": [], "dropped": []}
			order.append(c)
		var g: Dictionary = by[c]
		(g["rows"] as Array).append(i)
		if why == "ok":
			(g["kept"] as Array).append(float(values[i]))
		else:
			(g["dropped"] as Array).append({"row": i, "why": why})
	var groups: Array = []
	var total := 0.0
	var n := 0
	var gm_sum := 0.0
	var gm_n := 0
	for c in order:
		var g: Dictionary = by[c]
		var kept: Array = g["kept"]
		var sum := 0.0
		for v in kept:
			sum += float(v)
		g["n"] = kept.size()
		g["sum"] = sum
		g["mean"] = null
		if not kept.is_empty():
			g["mean"] = sum / kept.size()
		total += sum
		n += kept.size()
		if not kept.is_empty():
			gm_sum += sum / kept.size()
			gm_n += 1
		groups.append(g)
	var full: Array = []
	for g in groups:
		if int(g["n"]) > 0:
			full.append(g["id"])
	var unpaired := {"values": maxi(0, values.size() - m), "clusters": maxi(0, clusters.size() - m)}
	var row_mean: Variant = null
	if n > 0:
		row_mean = total / n
	var group_mean: Variant = null
	if gm_n > 0:
		group_mean = gm_sum / gm_n
	return {
		"groups": groups, "order": order, "with_samples": full, "n": n, "clusters": full.size(),
		"row_mean": row_mean, "group_mean": group_mean,
		"unpaired_rows": unpaired, "dropped": dropped, "bad_kept": bad_kept,
	}


## 同种子独立重抽整组：只抽有样本的组；每轮实际入样数单记。返回 {mean, lo, hi, iters, seed, draws_n: {min, max}}
static func cluster_draw(view: Dictionary, iters: int, p_seed: int) -> Dictionary:
	var gs: Array = []
	for g in view["groups"]:
		if int(g["n"]) > 0:
			gs.append(g)
	var out := {"mean": view["row_mean"], "lo": null, "hi": null, "iters": iters, "seed": p_seed, "draws_n": {"min": null, "max": null}}
	if gs.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var stats: Array[float] = []
	var mn := -1
	var mx := -1
	for _i in iters:
		var t := 0.0
		var k := 0
		for _j in gs.size():
			var g: Dictionary = gs[rng.randi_range(0, gs.size() - 1)]
			t += float(g["sum"])
			k += int(g["n"])
		stats.append(t / k)
		mn = k if mn < 0 else mini(mn, k)
		mx = maxi(mx, k)
	stats.sort()
	out["lo"] = S.quantile_sorted(stats, 0.025)
	out["hi"] = S.quantile_sorted(stats, 0.975)
	out["draws_n"] = {"min": mn, "max": mx}
	return out


## 逐对明细：每对 {k, a, b, diff, why}；why = ok / short / missing_a / missing_b / not_number / not_finite
static func pairs_view(pairs: Array) -> Dictionary:
	var rows: Array = []
	var d: Array[float] = []
	var bad_kept: Array = []
	for k in pairs.size():
		var a: Array = pairs[k] if pairs[k] is Array else []
		var row := {"k": k, "a": null, "b": null, "diff": null, "why": "ok"}
		if a.size() < 2:
			row["why"] = "short"
		else:
			row["a"] = a[0]
			row["b"] = a[1]
			var wa := _why(a[0])
			var wb := _why(a[1])
			if wa == "missing":
				row["why"] = "missing_a"
			elif wb == "missing":
				row["why"] = "missing_b"
			elif wa != "ok" or wb != "ok":
				row["why"] = wa if wa != "ok" else wb
				bad_kept.append(k)
			else:
				row["diff"] = float(a[0]) - float(a[1])
				d.append(float(row["diff"]))
		rows.append(row)
	var mean_v: Variant = S.mean(d)
	var same := true
	for v in d:
		if v != d[0]:
			same = false
	return {"rows": rows, "n": d.size(), "diffs": d, "diff": mean_v, "dir": dir_of(mean_v), "all_same": same and not d.is_empty(), "bad_kept": bad_kept}


## 同种子独立重抽差值
static func pair_draw(view: Dictionary, iters: int, p_seed: int) -> Dictionary:
	var d: Array[float] = view["diffs"]
	var out := {"diff": view["diff"], "lo": null, "hi": null, "iters": iters, "seed": p_seed}
	if d.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var stats: Array[float] = []
	for _i in iters:
		var t := 0.0
		for _j in d.size():
			t += d[rng.randi_range(0, d.size() - 1)]
		stats.append(t / d.size())
	stats.sort()
	out["lo"] = S.quantile_sorted(stats, 0.025)
	out["hi"] = S.quantile_sorted(stats, 0.975)
	return out


static func _close(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == null and b == null
	var fa := float(a)
	var fb := float(b)
	if not is_finite(fa) or not is_finite(fb):
		return is_nan(fa) and is_nan(fb) or fa == fb
	return absf(fa - fb) < 1e-9


## 按局：明细 + 原 cluster_bootstrap + 独立重抽，逐项对照。原输入不改。
static func by_runs(values: Array, clusters: Array, iters: int = S.BOOT_ITERS, p_seed: int = S.BOOT_SEED, raw: Variant = null) -> Dictionary:
	var key := K.resolve(raw)
	if not key["on"]:
		return key
	var view := clusters_view(values, clusters)
	var orig := S.cluster_bootstrap(values, clusters, iters, p_seed)
	var mine := cluster_draw(view, iters, p_seed)
	var why := "ok"
	if values.is_empty() and clusters.is_empty():
		why = "no_rows"
	elif view["n"] == 0:
		why = "no_samples"
	var same := {
		"n": int(orig["n"]) == int(view["n"]),
		"clusters": int(orig["clusters"]) == int(view["clusters"]),
		"mean": _close(orig["mean"], view["row_mean"]),
		"lo": _close(orig["lo"], mine["lo"]),
		"hi": _close(orig["hi"], mine["hi"]),
	}
	return {
		"on": true, "why": why, "view": view, "orig": orig, "mine": mine, "same": same,
		"dir": dir_of(view["row_mean"]), "orig_clusters_counted": orig["clusters"],
	}


## 逐对：明细 + 原 paired_bootstrap + 独立重抽，逐项对照。
static func by_pairs(pairs: Array, iters: int = S.BOOT_ITERS, p_seed: int = S.BOOT_SEED, raw: Variant = null) -> Dictionary:
	var key := K.resolve(raw)
	if not key["on"]:
		return key
	var view := pairs_view(pairs)
	var orig := S.paired_bootstrap(pairs, iters, p_seed)
	var mine := pair_draw(view, iters, p_seed)
	var why := "ok"
	if pairs.is_empty():
		why = "no_rows"
	elif int(view["n"]) == 0:
		why = "no_samples"
	var same := {
		"n": int(orig["n"]) == int(view["n"]),
		"diff": _close(orig["diff"], view["diff"]),
		"lo": _close(orig["lo"], mine["lo"]),
		"hi": _close(orig["hi"], mine["hi"]),
	}
	return {"on": true, "why": why, "view": view, "orig": orig, "mine": mine, "same": same, "dir": view["dir"]}


## 两侧对调：每对 [b, a]
static func swapped(pairs: Array) -> Array:
	var out: Array = []
	for p in pairs:
		var a: Array = p if p is Array else []
		out.append([a[1], a[0]] if a.size() >= 2 else a.duplicate())
	return out
