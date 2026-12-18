## MOD-343：奖励池抽样区间与收益期望（只读明细）。同一个种子照 RewardPool.draw 抽出命中明细，独立数每件命中、比例、
## 原表的区间（正态近似，零命中时按 1e-9 托底）与 Wilson 区间、离理论几个标准差；用生产的 probabilities 重算价值、稀有度、
## 重量、格数与材料占比期望；逐行对照原 cell，把「超出 ±4 个标准差的一次采样波动」与「同一份命中算出来不一样的计算错误」
## 分开。零样本不报命中率（原 cell 在 n = 0 时会除零）。不改概率，不另写抽取。
class_name Mod343Sampling
extends RefCounted

const K := preload("res://core/run/mod_343/mod343_keys.gd")
const Stats := preload("res://core/run/calibration/reward_pool_stats.gd")
const EPS := 1e-9


## 池里同一道具写了几行
static func rows_per_item(pool: RewardPool) -> Dictionary:
	var out := {}
	for e in pool.entries:
		if e != null:
			out[String(e.item)] = int(out.get(String(e.item), 0)) + 1
	return out


static func wilson(k: int, n: int) -> Array:
	if n <= 0:
		return [null, null]
	var z := 1.96
	var p := float(k) / float(n)
	var den := 1.0 + z * z / float(n)
	var mid := (p + z * z / (2.0 * float(n))) / den
	var half := z * sqrt(p * (1.0 - p) / float(n) + z * z / (4.0 * float(n) * float(n))) / den
	return [maxf(0.0, mid - half), minf(1.0, mid + half)]


## 一格：{on, why: ok / empty / no_samples, pool, chapter, depth, level, n, eligible, hits_total, rows: [...], exp, orig, kinds}
static func check(pool: RewardPool, items: ItemDatabase, chapter: StringName, depth: float, level: int, n: int, seed_: int, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	var probs := pool.probabilities(items, chapter, depth, level)
	var out := {"on": true, "why": "ok", "pool": String(pool.id), "chapter": String(chapter), "depth": depth, "level": level, "n": n,
		"eligible": probs.size(), "hits_total": 0, "rows": [], "exp": {}, "kinds": {"ok": 0, "fluctuation": 0, "calc_error": 0},
		"rows_per_item": rows_per_item(pool)}
	if probs.is_empty():
		out["why"] = "empty"
		return out
	out["exp"] = expect(probs, items)
	var ids: Array = probs.keys()
	Ids.sort(ids)
	if n <= 0:
		out["why"] = "no_samples"
		for id in ids:
			(out["rows"] as Array).append({"item": String(id), "p": float(probs[id]), "hits": 0, "rate": null, "lo": null, "hi": null, "wilson": [null, null], "off": null})
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var drawn := pool.draw(items, chapter, depth, level, rng, n)
	var hits := {}
	for id in drawn:
		hits[String(id)] = int(hits.get(String(id), 0)) + 1
	out["hits_total"] = drawn.size()
	var orig := Stats.cell(pool, items, chapter, depth, level, n, seed_)
	var orig_rows := {}
	for r in orig["rows"]:
		orig_rows[String(r["item"])] = r
	out["orig"] = {"eligible": orig["eligible"], "exp": orig["exp"]}
	for id in ids:
		var p := float(probs[id])
		var k := int(hits.get(String(id), 0))
		var rate := float(k) / float(n)
		var sd := sqrt(p * (1.0 - p) / float(n))
		var half := 1.96 * sqrt(maxf(rate * (1.0 - rate), EPS) / float(n))
		var lo := maxf(0.0, rate - half)
		var hi := minf(1.0, rate + half)
		var off := absf(rate - p) > 4.0 * sd + 0.0001
		var o: Dictionary = orig_rows.get(String(id), {})
		var kind := classify({"p": p, "hits": k, "rate": rate, "lo": lo, "hi": hi, "off": off}, o)
		out["kinds"][kind] = int(out["kinds"][kind]) + 1
		var z: Variant = (rate - p) / sd if sd > 0.0 else (0.0 if absf(rate - p) < EPS else INF)
		(out["rows"] as Array).append({"item": String(id), "p": p, "hits": k, "rate": rate, "lo": lo, "hi": hi, "wilson": wilson(k, n),
			"sd": sd, "z": z, "off": off, "kind": kind, "orig": o})
	return out


## 同一份命中独立算的一行与原表那行对得上：偏离 = 一次采样波动；对不上 = 计算错误
static func classify(own: Dictionary, o: Dictionary) -> String:
	var same := not o.is_empty() and int(o["hits"]) == int(own["hits"]) and absf(float(o["rate"]) - float(own["rate"])) < EPS \
		and absf(float(o["lo"]) - float(own["lo"])) < EPS and absf(float(o["hi"]) - float(own["hi"])) < EPS \
		and bool(o["off"]) == bool(own["off"]) and absf(float(o["p"]) - float(own["p"])) < EPS
	return "calc_error" if not same else ("fluctuation" if bool(own["off"]) else "ok")


## 期望：Σ p × 值
static func expect(probs: Dictionary, items: ItemDatabase) -> Dictionary:
	var e := {"rarity": 0.0, "value": 0.0, "weight": 0.0, "cells": 0.0, "material": 0.0}
	for id in probs:
		var p := float(probs[id])
		var d := items.get_def(id)
		e["rarity"] += p * float(d.rarity)
		e["value"] += p * float(ItemValue.of(d))
		e["weight"] += p * float(ItemWeight.of(d))
		e["cells"] += p * float(d.cell_count())
		e["material"] += p * (1.0 if SearchSession.is_material(d) else 0.0)
	return e


## 原 table 的格顺序：池按 id 排、章节照给的顺序、深度、难度
static func order(pools: Dictionary, chapters: Array) -> Array:
	var out: Array = []
	var ids: Array = pools.keys()
	Ids.sort(ids)
	for pid in ids:
		for ch in chapters:
			for d in Stats.DEPTHS:
				for lv in Stats.LEVELS:
					out.append("%s|%s|%.1f|%d" % [pid, ch, d, lv])
	return out


## 从原 table 的结果重新数问题：空格与偏离行（与原 problems 同口径同顺序）
static func problems_of(rows: Array) -> Array:
	var out: Array = []
	for c in rows:
		if bool(c["empty"]):
			out.append(["empty", c["pool"], c["chapter"], c["depth"], c["level"], ""])
		for r in c["rows"]:
			if bool(r["off"]):
				out.append(["off", c["pool"], c["chapter"], c["depth"], c["level"], r["item"]])
	return out
