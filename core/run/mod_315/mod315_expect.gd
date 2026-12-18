## MOD-315：敌人掉落预估与实际统计口径（只读）。照 DropResolver.expected_count 的固定种子与样本数，
## 用同一条自建随机流逐轮复演原 roll，按轮记持有物（dropped）与珍宝（treasure）件数，再给均值、分布与原预估比对。
## single 用节点自己的掉落种子（照 NodeEvents._rng_for 的「content_seed:loot」）掷一场，说明单场实得与均值差在哪。
## 原均值不含打赢后另算的额外奖励（bounty_drop、精英宝箱、首领券），这里也不算。不碰主随机流、内容与正式 UID。
class_name Mod315Expect
extends RefCounted

const K := preload("res://core/run/mod_315/mod315_keys.gd")


static func _plain(a: Variant) -> Array:
	var out: Array = []
	for x in a:
		out.append(String(x))
	return out


static func _row(i: int, r: Dictionary) -> Dictionary:
	var d: Array = r["dropped"]
	var tre: Array = r["treasure"]
	return {"i": i, "dropped": d.size(), "treasure": tre.size(), "total": d.size() + tre.size(),
		"missing": int(r.get("treasure_missing", 0)), "dropped_ids": _plain(d), "treasure_ids": _plain(tre)}


## 节点真掉落用的种子（与 NodeEvents._rng_for(node, "loot") 同式）
static func node_seed(content_seed: int) -> int:
	return hash("%d:%s" % [content_seed, "loot"])


## {on, why, samples, seed, rows, dropped_sum, treasure_sum, total, mean, dropped_mean, treasure_mean, min, max, hist, zero_rounds,
##  missing_sum, original, same, extra_counted}
static func explain(content: Dictionary, rule: DropRule, ctx: LootContext, items: ItemDatabase,
		boss: bool = false, elite: bool = false, regular: bool = false, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	var original := DropResolver.expected_count(content, rule, ctx, items, boss, elite, regular)
	if rule == null or items == null:
		return {"on": true, "why": "no_rule", "samples": 0, "rows": [], "mean": 0.0, "original": original, "same": is_equal_approx(original, 0.0)}
	var rng := RandomNumberGenerator.new()
	rng.seed = DropResolver.EXPECT_SEED
	var rows: Array = []
	var ds := 0
	var ts := 0
	var miss := 0
	var lo := 1 << 30
	var hi := -1
	var hist := {}
	var zero := 0
	for i in DropResolver.EXPECT_SAMPLES:
		var row := _row(i, DropResolver.roll(content, rule, ctx, items, rng, boss, elite, regular))
		rows.append(row)
		ds += int(row["dropped"])
		ts += int(row["treasure"])
		miss += int(row["missing"])
		var n := int(row["total"])
		lo = mini(lo, n)
		hi = maxi(hi, n)
		hist[n] = int(hist.get(n, 0)) + 1
		if n == 0:
			zero += 1
	var s := float(DropResolver.EXPECT_SAMPLES)
	var mean := float(ds + ts) / s
	return {"on": true, "why": "ok", "samples": DropResolver.EXPECT_SAMPLES, "seed": DropResolver.EXPECT_SEED, "rows": rows,
		"dropped_sum": ds, "treasure_sum": ts, "total": ds + ts, "mean": mean, "dropped_mean": float(ds) / s,
		"treasure_mean": float(ts) / s, "min": lo, "max": hi, "hist": hist, "zero_rounds": zero, "missing_sum": miss,
		"original": original, "same": is_equal_approx(mean, original), "extra_counted": false}


## 单场实得：用 [param sd] 的新随机流掷一次原 roll（真掉落传 [method node_seed]）。
## 与 [param view]（[method explain] 的结果）比：差多少、落没落在样本的最小最大之间、样本里出现过几次同样件数
static func single(content: Dictionary, rule: DropRule, ctx: LootContext, items: ItemDatabase, sd: int,
		boss: bool = false, elite: bool = false, regular: bool = false, view: Dictionary = {}) -> Dictionary:
	if rule == null or items == null:
		return {"why": "no_rule", "total": 0}
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var row := _row(-1, DropResolver.roll(content, rule, ctx, items, rng, boss, elite, regular))
	row.erase("i")
	row["why"] = "ok"
	row["seed"] = sd
	row["extra_counted"] = false
	if view.has("mean"):
		var n := int(row["total"])
		row["vs_mean"] = float(n) - float(view["mean"])
		row["within"] = n >= int(view.get("min", 0)) and n <= int(view.get("max", -1))
		row["seen"] = int((view.get("hist", {}) as Dictionary).get(n, 0))
	return row
