## P05-3b（Codex 49a9235cb 复核）：散货摊有限路线按「整批」核算 ——
## [EconomyCheck] 的闭环是几条路线按倍数（可以是小数，比如 1/15）拼起来的；真去做得凑成整数：
## 每条路线做整数次，炼化一批 B 件的路线次数还得是 B 的倍数。约到最小整数批后，要的散货带件数（同一件按各路线次数累加），
## 净额、投入、回收都按整批算；等多少批也按整批的件数去攒（共同库存：买到的能留仓库）。
## 序列 [param seq] 是一批一批的散货摊货单：每批 {id: 这批里有几件}。
class_name LooseBatch
extends RefCounted

const MAX_SCALE := 10000


## 最小整数倍 k：每条路线 k·mult[i] 是整数，且是该路线炼化批量 batches[i] 的倍数；找不到（> [constant MAX_SCALE]）返回 -1
static func integer_scale(mult: Array, batches: Array = []) -> int:
	for k in range(1, MAX_SCALE + 1):
		var ok := true
		for i in mult.size():
			var x := float(k) * float(mult[i])
			var n := roundi(x)
			var b := int(batches[i]) if i < batches.size() else 1
			if absf(x - float(n)) > 0.000001 or n <= 0 or n % maxi(1, b) != 0:
				ok = false
				break
		if ok:
			return k
	return -1


## 一个 [EconomyCheck] 闭环约成整批：{"scale", "runs"（每条路线做几次）, "need"（{id: 件数}）, "net_f", "net_d", "in_f", "in_d", "out_f", "out_d"}；约不成整数 "scale" = -1
static func whole(loop: Dictionary) -> Dictionary:
	var rs: Array = loop["routes"]
	var batches: Array = []
	for r in rs:
		var b := 1
		for op in r["ops"]:
			if String(op["op"]) == "dissolve":
				b = maxi(b, int(op.get("batch", 1)))
		batches.append(b)
	var k := integer_scale(loop["mult"], batches)
	var out := {"scale": k, "runs": [], "need": {}, "net_f": 0.0, "net_d": 0.0, "in_f": 0, "in_d": 0, "out_f": 0.0, "out_d": 0.0}
	if k < 0:
		return out
	for i in rs.size():
		var r: Dictionary = rs[i]
		var times := roundi(float(k) * float(loop["mult"][i]))
		out["runs"].append(times)
		for op in r["ops"]:
			if String(op["op"]) == "buy_loose":
				var id := String(op["id"])
				out["need"][id] = int(out["need"].get(id, 0)) + times
		out["in_f"] = int(out["in_f"]) + times * int(r["in_f"])
		out["in_d"] = int(out["in_d"]) + times * int(r["in_d"])
		out["out_f"] = float(out["out_f"]) + float(times) * float(r["out_f"])
		out["out_d"] = float(out["out_d"]) + float(times) * float(r["out_d"])
	out["net_f"] = float(out["out_f"]) - float(out["in_f"])
	out["net_d"] = float(out["out_d"]) - float(out["in_d"])
	return out


## 需求的键（带件数，同一 id 不同件数是不同组合）："a×1+b×15"
static func need_key(need: Dictionary) -> String:
	var ids := need.keys()
	ids.sort()
	return "+".join(ids.map(func(id: Variant) -> String: return "%s×%d" % [id, int(need[id])]))


## 同一批就凑齐（每件都 ≥ 要的件数）的批占比
static func joint_rate(seq: Array, need: Dictionary) -> float:
	if seq.is_empty():
		return 0.0
	var hit := 0
	for g in seq:
		if need.keys().all(func(id: Variant) -> bool: return int((g as Dictionary).get(id, 0)) >= int(need[id])):
			hit += 1
	return float(hit) / float(seq.size())


## 同一批里这件最多见过几件（同批上限的实测）
static func batch_max(seq: Array, id: String) -> int:
	var m := 0
	for g in seq:
		m = maxi(m, int((g as Dictionary).get(id, 0)))
	return m


## 跨批攒齐：从每个起点往后数，买下每批里的目标件（共同库存，一批里有几件买几件，不超过还差的），攒够 [param need] 要几批。
## 返回 {"starts"（起点数）, "done"（攒齐的起点数）, "unfinished"（到序列末尾还没攒齐的起点数）, "mean"（攒齐的平均批数，没有攒齐的 -1）, "max"}
static func collect(seq: Array, need: Dictionary, step: int = 1) -> Dictionary:
	var total := 0
	var done := 0
	var starts := 0
	var worst := 0
	for start in range(0, seq.size(), maxi(1, step)):
		starts += 1
		var have := {}
		for i in range(start, seq.size()):
			var g: Dictionary = seq[i]
			for id in need:
				have[id] = mini(int(need[id]), int(have.get(id, 0)) + int(g.get(id, 0)))
			if need.keys().all(func(id: Variant) -> bool: return int(have.get(id, 0)) >= int(need[id])):
				total += i - start + 1
				worst = maxi(worst, i - start + 1)
				done += 1
				break
	return {"starts": starts, "done": done, "unfinished": starts - done, "mean": float(total) / float(done) if done > 0 else -1.0, "max": worst}
