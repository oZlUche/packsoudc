## MOD-279 搜索保底的逐件解释：在随机数副本上照原 [method SearchSession.draw_items] 一步一步重走，
## 每一件记下它是保底位还是自由位、要的下限、被上限压到多少、放宽到哪一档、从哪个池（材料类 / 全池）、合格候选多少、
## 各档权重（按档）与抽中那件在档内的份额（档内权重），最后照原样混洗；再用另一份副本调原 draw_items 比对结果与抽完后的下一随机值。
## 两份都是副本：真实会话的随机数一步不动。保底件数 = 下限表长度，原抽数不够时补足 —— 这几件是保底不是额外赠送；
## 「额外物」只指放行的 p_extra（P04 包）。不管资源点选项、遇敌或发物。
class_name Mod279Draw
extends RefCounted


static func _clone(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	if rng != null:
		r.seed = rng.seed
		r.state = rng.state
	return r


## 各档的权重合计 {稀有度: 合计}
static func tiers(ids: Array[StringName], weights: Array[float], p_items: ItemDatabase) -> Dictionary:
	var out := {}
	for j in ids.size():
		var r := p_items.get_def(ids[j]).rarity
		out[r] = float(out.get(r, 0.0)) + weights[j]
	return out


## {ok, why, out, pre_shuffle, rows, n_roll, n, floors, free, extra_ids, same, next, next_orig, cands, kind}
static func explain(
	p_rules: SearchRules, p_items: ItemDatabase, p_depth: float, danger: int, p_rng: RandomNumberGenerator,
	rarity_cap: int = -1, p_floor: Array[int] = [], p_produce: Dictionary = {},
	p_only: Array = [], p_other_share: float = 0.0, p_extra: Array[StringName] = [], cfg: Mod279Config = null
) -> Dictionary:
	var orig_rng := _clone(p_rng)
	var orig := SearchSession.draw_items(p_rules, p_items, p_depth, danger, orig_rng, rarity_cap, p_floor, p_produce, p_only, p_other_share, p_extra)
	var res := {"ok": true, "why": "", "out": Array(orig), "pre_shuffle": [], "rows": [], "n_roll": -1, "n": orig.size(), "floors": p_floor.size(),
		"free": 0, "extra_ids": [], "same": true, "next": -1, "next_orig": orig_rng.randi(), "cands": 0, "kind": 0}
	if cfg != null and cfg.why() != "":
		res["why"] = "plain:" + cfg.why()
		return res
	var rng := _clone(p_rng)
	var out: Array[StringName] = []
	if p_rules == null or p_items == null:
		res["why"] = "no_rules"
		res["next"] = rng.randi()
		res["same"] = orig.is_empty() and int(res["next"]) == int(res["next_orig"])
		res["ok"] = bool(res["same"])
		return res
	var cands := SearchSession.candidates(p_rules, p_items, rarity_cap, p_extra)
	res["cands"] = cands.size()
	for id in p_extra:
		if cands.has(id):
			(res["extra_ids"] as Array).append(String(id))
	if cands.is_empty():
		res["why"] = "empty_pool"
		res["next"] = rng.randi()
		res["same"] = orig.is_empty() and int(res["next"]) == int(res["next_orig"])
		res["ok"] = bool(res["same"])
		return res
	var weights := SearchSession.item_weights(cands, p_rules, p_items, p_depth, danger, p_produce, p_extra)
	var kind_c: Array[StringName] = []
	if not p_only.is_empty():
		for j in cands.size():
			if SearchSession.in_kind(p_items.get_def(cands[j]), p_only):
				kind_c.append(cands[j])
	var kind_w := SearchSession.item_weights(kind_c, p_rules, p_items, p_depth, danger, p_produce)
	res["kind"] = kind_c.size()
	var n := rng.randi_range(p_rules.items_per_search.x, p_rules.items_per_search.y)
	res["n_roll"] = n
	var rows: Array = []
	if not p_floor.is_empty():
		n = maxi(n, p_floor.size())
		for i in p_floor.size():
			var f: int = p_floor[i]
			var at := f if rarity_cap < 0 else mini(f, rarity_cap)
			var from_kind := SearchSession._from_kind(kind_c, p_other_share, rng)
			var pool: Array[StringName] = kind_c if from_kind else cands
			var pool_w: Array[float] = kind_w if from_kind else weights
			var row := {"slot": i, "kind": "floor", "want": f, "at": at, "capped": at != f, "pool": "kind" if from_kind else "all", "pool_size": pool.size(),
				"relaxed_to": -1, "eligible": 0, "tiers": {}, "pick": "", "rarity": -1, "share": 0.0, "fallback": false}
			var got: StringName = &""
			for floor_r in range(maxi(0, at), -1, -1):
				var above: Array[StringName] = []
				var above_w: Array[float] = []
				for j in pool.size():
					if p_items.get_def(pool[j]).rarity >= floor_r:
						above.append(pool[j])
						above_w.append(pool_w[j])
				if not above.is_empty():
					row["relaxed_to"] = floor_r
					row["eligible"] = above.size()
					row["tiers"] = tiers(above, above_w, p_items)
					got = _pick_traced(above, above_w, rng, row)
					break
			if got == &"":
				got = pool[rng.randi_range(0, pool.size() - 1)]
				row["fallback"] = true
			_finish_row(row, got, p_items)
			out.append(got)
			rows.append(row)
		n -= p_floor.size()
	res["free"] = maxi(0, n)
	for i in maxi(0, n):
		var from_kind := SearchSession._from_kind(kind_c, p_other_share, rng)
		var pool: Array[StringName] = kind_c if from_kind else cands
		var pool_w: Array[float] = kind_w if from_kind else weights
		var row := {"slot": p_floor.size() + i, "kind": "free", "want": -1, "at": -1, "capped": false, "pool": "kind" if from_kind else "all", "pool_size": pool.size(),
			"relaxed_to": -1, "eligible": pool.size(), "tiers": tiers(pool, pool_w, p_items), "pick": "", "rarity": -1, "share": 0.0, "fallback": false}
		var got := _pick_traced(pool, pool_w, rng, row)
		_finish_row(row, got, p_items)
		out.append(got)
		rows.append(row)
	res["pre_shuffle"] = Array(out).duplicate()
	if not p_floor.is_empty():
		out.assign(MapRng.shuffled(out, rng))
	res["rows"] = rows
	res["next"] = rng.randi()
	var mine := Array(out)
	res["same"] = mine == Array(orig) and int(res["next"]) == int(res["next_orig"])
	res["ok"] = bool(res["same"])
	if not bool(res["ok"]):
		res["why"] = "diverged"
	return res


## 原 _pick 同一步（权重全 0 时等概率），顺便记抽中那件在它那一档里的份额
static func _pick_traced(pool: Array[StringName], w: Array[float], rng: RandomNumberGenerator, row: Dictionary) -> StringName:
	var k := MapRng.pick_index(w, rng)
	if k < 0:
		row["fallback"] = true
		return pool[rng.randi_range(0, pool.size() - 1)]
	row["_w"] = w[k]
	return pool[k]


static func _finish_row(row: Dictionary, got: StringName, p_items: ItemDatabase) -> void:
	row["pick"] = String(got)
	var r := p_items.get_def(got).rarity
	row["rarity"] = r
	var tier_sum := float((row["tiers"] as Dictionary).get(r, 0.0))
	row["share"] = float(row.get("_w", 0.0)) / tier_sum if tier_sum > 0.0 else 0.0
	row.erase("_w")


## 对账：保底位抽中的件稀有度 ≥ 放宽后的下限；放宽只在那一档以上没有合格件时；件数 = max(原抽数, 保底数)；与原入口一致
static func check(res: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not bool(res.get("same", false)):
		out.append("diverged")
	for row in res.get("rows", []):
		if String(row["kind"]) == "floor" and not bool(row["fallback"]) and int(row["rarity"]) < int(row["relaxed_to"]):
			out.append("%d:below_floor" % int(row["slot"]))
		if String(row["kind"]) == "floor" and int(row["relaxed_to"]) > int(row["at"]):
			out.append("%d:relaxed_up" % int(row["slot"]))
	if int(res.get("n_roll", -1)) >= 0 and (res.get("out", []) as Array).size() != maxi(int(res["n_roll"]), int(res["floors"])):
		out.append("count")
	return out


## 给玩家看的：揭示前什么都不给；揭示后只给件数与保底说明（不给哪一件是保底、不给混洗前的顺序）
static func for_player(res: Dictionary, revealed: bool, p_floor: Array[int]) -> Dictionary:
	if not revealed:
		return {}
	return {"count": (res.get("out", []) as Array).size(), "floor": SearchSession.floor_text(p_floor)}
