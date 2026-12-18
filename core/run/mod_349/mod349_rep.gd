## MOD-349：探索分段与代表棋盘选取（只读明细）。照 DummyBuilder 的分段（固定段长 / 段位阈值）独立还原每段有哪几份快照
## （按传入顺序的下标）、每份的生命与预估 DPS、段内均值、每份按均值归一后离均值的距离、离得最近的并列者与原工具取的那份
## （严格小于才换 = 并列取先到者），以及代表棋盘取自哪一份；阈值版另列没有快照的空段。recompile 把木桩重新编译读数，
## 与代表快照、与段内均值分开比。只用隔离快照，不写作者表。
class_name Mod349Rep
extends RefCounted

const K := preload("res://core/run/mod_349/mod349_keys.gd")
const EPS := 1e-9


static func _key_bucket(steps: int, bucket: int) -> String:
	@warning_ignore("integer_division")
	return str(steps / maxi(1, bucket))


## mode = "bucket"（param = 段长）或 "brackets"（param = 阈值数组）
static func group(snapshots: Array[Dictionary], items: ItemDatabase, mode: String, param: Variant, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	var thresholds: Array[int] = []
	var bucket := 5
	if mode == "brackets":
		thresholds.assign(param)
	else:
		bucket = int(param)
	var by := {}
	for i in snapshots.size():
		var st := int(snapshots[i].get("steps", 0))
		var k := str(HunterMechanic.bracket_of_steps(thresholds, st)) if mode == "brackets" else _key_bucket(st, bucket)
		(by.get_or_add(k, []) as Array).append(i)
	var segs := {}
	for k in by:
		var idx: Array = by[k]
		var rows: Array = []
		var sh := 0.0
		var sd := 0.0
		for i in idx:
			var m := DummyBuilder.metrics(snapshots[i], items)
			rows.append({"index": i, "steps": int(snapshots[i].get("steps", 0)), "hp": float(m["hp"]), "dps": float(m["dps"])})
			sh += float(m["hp"])
			sd += float(m["dps"])
		var n := idx.size()
		var ah := sh / n
		var ad := sd / n
		var best_d := INF
		var pick := -1
		for r in rows:
			var dh := (float(r["hp"]) - ah) / maxf(1.0, ah)
			var dd := (float(r["dps"]) - ad) / maxf(0.01, ad)
			r["dist"] = dh * dh + dd * dd
			if float(r["dist"]) < best_d:
				best_d = r["dist"]
				pick = int(r["index"])
		var ties: Array = []
		for r in rows:
			if absf(float(r["dist"]) - best_d) < EPS:
				ties.append(r["index"])
		var range_: Array = []
		if mode == "brackets":
			var j := int(k)
			range_ = [thresholds[j], (thresholds[j + 1] - 1) if j + 1 < thresholds.size() else -1]
		else:
			range_ = [int(k) * bucket, (int(k) + 1) * bucket - 1]
		var steps_out := true
		for r in rows:
			var s := int(r["steps"])
			steps_out = steps_out and s >= int(range_[0]) and (int(range_[1]) < 0 or s <= int(range_[1]))
		segs[k] = {"members": idx, "rows": rows, "samples": n, "avg_hp": ah, "avg_dps": ad, "pick": pick, "pick_dist": best_d, "ties": ties,
			"range": range_, "steps_in_range": steps_out}
	var empty: Array = []
	if mode == "brackets":
		for j in thresholds.size():
			if not segs.has(str(j)):
				empty.append(j)
	return {"on": true, "why": "ok" if not snapshots.is_empty() else "no_snapshots", "segments": segs, "empty": empty}


## 原 build 结果的一段与还原的一段逐项比：样本数、两个均值、代表读数、代表棋盘取自 pick 那份
static func same_as(seg: Dictionary, dummy: Dictionary, snapshots: Array[Dictionary]) -> Dictionary:
	var pick: Dictionary = snapshots[int(seg["pick"])]
	var row: Dictionary = {}
	for r in seg["rows"]:
		if int(r["index"]) == int(seg["pick"]):
			row = r
	var out := {
		"samples": int(dummy["samples"]) == int(seg["samples"]),
		"avg": absf(float(dummy["avg_hp"]) - float(seg["avg_hp"])) < 1e-6 and absf(float(dummy["avg_dps"]) - float(seg["avg_dps"])) < 1e-6,
		"pick_reading": absf(float(dummy["hp"]) - float(row["hp"])) < 1e-6 and absf(float(dummy["dps"]) - float(row["dps"])) < 1e-6,
		"board": JSON.stringify(dummy["layout"]) == JSON.stringify(pick.get("layout", [])) and JSON.stringify(dummy["baseline"]) == JSON.stringify(pick.get("baseline", {})),
		"range": JSON.stringify(dummy["steps"]) == JSON.stringify(seg["range"]),
	}
	out["all"] = out.values().all(func(v: bool) -> bool: return v)
	return out


## 木桩重新编译的读数，与代表快照、与段内均值分开：{hp, dps, items, vs_pick: {hp, dps}, vs_avg: {hp, dps}, dropped: 快照里有、木桩没带的键}
static func recompile(dummy: Dictionary, pick_snap: Dictionary, items: ItemDatabase) -> Dictionary:
	var m := DummyBuilder.metrics(dummy, items)
	var p := DummyBuilder.metrics(pick_snap, items)
	var dropped: Array = []
	for k in ["axes", "scoped", "buffs"]:
		if pick_snap.has(k) and not (pick_snap[k] as Variant == null) and not dummy.has(k):
			var v: Variant = pick_snap[k]
			if (v is Dictionary and not (v as Dictionary).is_empty()) or (v is Array and not (v as Array).is_empty()):
				dropped.append(k)
	return {"hp": m["hp"], "dps": m["dps"], "items": m["items"],
		"vs_pick": {"hp": float(m["hp"]) - float(p["hp"]), "dps": float(m["dps"]) - float(p["dps"])},
		"vs_avg": {"hp": float(m["hp"]) - float(dummy["avg_hp"]), "dps": float(m["dps"]) - float(dummy["avg_dps"])},
		"dropped": dropped}
