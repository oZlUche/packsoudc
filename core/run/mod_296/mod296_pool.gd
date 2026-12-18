## MOD-296 主题奖励池资格与有放回抽取：按章节、深度、难度把池里每一行拆开说 —— 基础权重、为什么不合格（zero_weight / no_def / chapter / too_shallow）、
## 深度倍率、难度倍率、稀有度倾斜、最终权重，并逐行与原 [method RewardPool.weight_of] 对账；同一道具几行合起来的理论概率与原 [method RewardPool.probabilities] 对账。
## 抽取只在随机数副本上复演原 [method RewardPool.draw]：每次的掷数、落在哪一行、哪件，再与原 draw（另一份副本）逐次比较，最后比两边的下一个随机值。
## 理论概率就是归一化权重，不用抽样频次代替。不写节点、不碰冻结与定价（MOD-289），调用方的随机数一步不动。
class_name Mod296Pool
extends RefCounted


static func _clone(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var c := RandomNumberGenerator.new()
	c.seed = rng.seed
	c.state = rng.state
	return c


## 一行的拆解（与原 weight_of 同一套判断次序）
static func row(pool: RewardPool, i: int, items: ItemDatabase, chapter: StringName, depth: float, level: int) -> Dictionary:
	var e: RewardPoolEntry = pool.entries[i]
	var d := clampf(depth, 0.0, 1.0)
	var lv := maxi(0, level)
	var out := {"i": i, "item": String(e.item) if e != null else "", "base": e.weight if e != null else 0.0, "min_depth": e.min_depth if e != null else 0.0,
		"depth": d, "relax": pool.level_depth_relax * float(lv), "deep": 0.0, "hard": 0.0, "tilt": 1.0, "rarity": -1, "weight": 0.0}
	if e == null or e.weight <= 0.0:
		out["why"] = "zero_weight"
	elif items != null and items.get_def(e.item) == null:
		out["why"] = "no_def"
	elif not e.chapters.is_empty() and not e.chapters.has(chapter):
		out["why"] = "chapter"
	elif d + pool.level_depth_relax * float(lv) < e.min_depth - 0.000001:
		out["why"] = "too_shallow"
	else:
		out["why"] = ""
		out["deep"] = lerpf(1.0, e.deep_mult, d)
		out["hard"] = pow(e.hard_mult, lv)
		if items != null:
			out["rarity"] = items.get_def(e.item).rarity
			if pool.level_rarity_gain > 0.0:
				out["tilt"] = 1.0 + pool.level_rarity_gain * float(lv) * float(maxi(0, int(out["rarity"])))
		out["weight"] = e.weight * float(out["deep"]) * float(out["hard"]) * float(out["tilt"])
	out["orig"] = pool.weight_of(e, items, chapter, depth, level)
	out["match"] = is_equal_approx(float(out["weight"]), float(out["orig"]))
	return out


## 全池：逐行、按道具合计（几行、权重和、理论概率），与原 probabilities 对账。[param cfg] 关 / 非布尔：只给原 probabilities
static func explain(pool: RewardPool, items: ItemDatabase, chapter: StringName, depth: float, level: int, cfg: Mod296Config = null) -> Dictionary:
	if pool == null:
		return {"ok": false, "why": "no_pool", "rows": [], "items": {}, "orig": {}}
	var orig := pool.probabilities(items, chapter, depth, level)
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": true, "why": "plain:" + cw, "rows": [], "items": {}, "orig": orig}
	var rows: Array = []
	var total := 0.0
	var per := {}
	var diff: Array = []
	for i in pool.entries.size():
		var r := row(pool, i, items, chapter, depth, level)
		rows.append(r)
		if not bool(r["match"]):
			diff.append({"what": "weight", "i": i, "mine": r["weight"], "orig": r["orig"]})
		var w := float(r["weight"])
		if w > 0.0:
			total += w
			var k := String(r["item"])
			if not per.has(k):
				per[k] = {"rows": [], "weight": 0.0, "p": 0.0}
			(per[k]["rows"] as Array).append(i)
			per[k]["weight"] = float(per[k]["weight"]) + w
	for k in per:
		per[k]["p"] = float(per[k]["weight"]) / total
		var o := float(orig.get(StringName(k), -1.0))
		if not is_equal_approx(o, float(per[k]["p"])):
			diff.append({"what": "p", "item": k, "mine": per[k]["p"], "orig": o})
	if per.size() != orig.size():
		diff.append({"what": "count", "mine": per.size(), "orig": orig.size()})
	return {"ok": diff.is_empty(), "why": "empty" if per.is_empty() else "", "rows": rows, "items": per, "total": total, "orig": orig, "diff": diff}


## 逐次复演原 draw（随机数副本）：掷数、落行、件、连着同一件第几次；另一副本跑原 draw 逐次比；两边的下一随机值比。调用方 rng 不动
static func draws(pool: RewardPool, items: ItemDatabase, chapter: StringName, depth: float, level: int, rng: RandomNumberGenerator, n: int = 1) -> Dictionary:
	if pool == null or rng == null:
		return {"ok": false, "why": "no_pool" if pool == null else "no_rng", "draws": [], "orig": []}
	var state0 := rng.state
	var mine_rng := _clone(rng)
	var ref_rng := _clone(rng)
	var cands: Array = []
	var weights: Array[float] = []
	for i in pool.entries.size():
		var w := pool.weight_of(pool.entries[i], items, chapter, depth, level)
		if w > 0.0:
			cands.append(i)
			weights.append(w)
	var total := 0.0
	for w in weights:
		total += w
	var out: Array = []
	var prev := ""
	var run_len := 0
	if not cands.is_empty():
		for k in maxi(0, n):
			var roll := mine_rng.randf()
			var left := roll * total
			var at := weights.size() - 1
			for j in weights.size():
				left -= weights[j]
				if left <= 0.0:
					at = j
					break
			var item := String(pool.entries[cands[at]].item)
			run_len = run_len + 1 if item == prev else 1
			prev = item
			out.append({"k": k, "roll": roll, "row": cands[at], "item": item, "streak": run_len})
	var orig := pool.draw(items, chapter, depth, level, ref_rng, n)
	var diff: Array = []
	for k in maxi(out.size(), orig.size()):
		var a := String(out[k]["item"]) if k < out.size() else ""
		var b := String(orig[k]) if k < orig.size() else ""
		if a != b:
			diff.append({"what": "draw", "k": k, "mine": a, "orig": b})
	var next_mine := mine_rng.randi()
	var next_orig := ref_rng.randi()
	if next_mine != next_orig:
		diff.append({"what": "next", "mine": next_mine, "orig": next_orig})
	if rng.state != state0:
		diff.append({"what": "caller_rng"})
	var why := ""
	if cands.is_empty():
		why = "empty"
	elif n <= 0:
		why = "zero"
	return {"ok": diff.is_empty(), "why": why, "draws": out, "orig": orig.map(func(x): return String(x)), "next": next_orig,
		"consumed": out.size(), "max_streak": out.reduce(func(m, d): return maxi(m, int(d["streak"])), 0), "diff": diff}
