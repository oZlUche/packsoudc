## MOD-345：同档对战样本配对与胜率分母（只读明细）。照 BalanceMatrix.cell 同一串随机数逐场回查：第几场、轮到第几份木桩、
## 这一场的随机种子、挑到的敌人与造出的内容（含难度盖章）、跳过原因（挑不到敌人 / 造不出敌人）、结果、时长、余血；
## 汇总有效场次、胜 / 平 / 负、每份木桩上了几场，胜率分母只算有效场次，没有有效场次或没有胜场时不报胜率 / 余血。
## pair 比两串场次第一处不一样的；spread 按原表口径列同段同档参与极差的流派（兵刃变体不算）。仅离线小样本，不调数值。
class_name Mod345Matched
extends RefCounted

const K := preload("res://core/run/mod_345/mod345_keys.gd")


static func trace(specs: Array[CombatantSpec], pool: EnemyPool, enemies: EnemyDatabase, items: ItemDatabase, node: MapNode,
		tier: int, fights: int, p_seed: int, time_limit: float = BattleSim.DEFAULT_TIME_LIMIT, overtime: OvertimeRules = null,
		stamp: Dictionary = {}, advanced := false, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	var rows: Array = []
	var per_spec := {}
	var s := {"built": 0, "skipped": 0, "wins": 0, "draws": 0, "losses": 0, "dur": 0.0, "hp": 0.0}
	for i in maxi(1, fights):
		var sd := hash("%d:%d:%d" % [p_seed, tier, i])
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var row := {"i": i, "seed": sd, "spec": -1, "enemy": "", "key": "", "skip": "", "outcome": "", "duration": null, "hp_left": null}
		var entry := AdvancedPool.pick(pool, enemies, node, tier, rng) if advanced else EnemyPlacer.pick(pool, enemies, node, tier, rng)
		if entry == null:
			row["skip"] = "no_entry"
			s["skipped"] += 1
			rows.append(row)
			continue
		row["enemy"] = String(entry.enemy)
		var content: Dictionary = EnemyPlacer.build_content(enemies.enemy(entry.enemy), pool, items, tier, rng).get("content", {})
		content.merge(stamp, true)
		row["key"] = JSON.stringify(content, "", true)
		var enemy := EnemyKit.spec_of(content, enemies, pool, items)
		if enemy == null:
			row["skip"] = "no_enemy"
			s["skipped"] += 1
			rows.append(row)
			continue
		var idx := i % specs.size()
		row["spec"] = idx
		per_spec[idx] = int(per_spec.get(idx, 0)) + 1
		var result := BattleSim.run(specs[idx], enemy, rng, time_limit, overtime)
		s["built"] += 1
		row["duration"] = result.duration_sec()
		s["dur"] += result.duration_sec()
		if result.winner == 0:
			row["outcome"] = "win"
			s["wins"] += 1
			var left: Variant = BattleMetrics.hp_ratio(result, 0)
			row["hp_left"] = float(left) if left != null else 0.0
			s["hp"] += float(row["hp_left"])
		elif result.is_draw():
			row["outcome"] = "draw"
			s["draws"] += 1
		else:
			row["outcome"] = "loss"
			s["losses"] += 1
		rows.append(row)
	var built := int(s["built"])
	var wins := int(s["wins"])
	var rate: Variant = null
	var dur: Variant = null
	var hp: Variant = null
	if built > 0:
		rate = float(wins) / float(built)
		dur = float(s["dur"]) / float(built)
	if wins > 0:
		hp = float(s["hp"]) / float(wins)
	return {"on": true, "why": "ok" if built > 0 else "no_fights", "rows": rows, "per_spec": per_spec, "built": built, "skipped": s["skipped"],
		"wins": wins, "draws": s["draws"], "losses": s["losses"],
		"rate": rate, "duration": dur, "hp_left": hp,
		# 原 cell 的同口径（没有分母时它给 0.0）
		"cell_view": {"fights": built, "wins": wins, "draws": s["draws"], "rate": float(wins) / built if built > 0 else 0.0,
			"duration": float(s["dur"]) / built if built > 0 else 0.0, "hp_left": float(s["hp"]) / wins if wins > 0 else 0.0}}


## 两串场次第一处不一样的：[param fields] 比哪几项（缺省敌人与内容）
static func pair(a: Dictionary, b: Dictionary, fields: Array = ["seed", "enemy", "key", "skip"]) -> Dictionary:
	var ra: Array = a.get("rows", [])
	var rb: Array = b.get("rows", [])
	for i in maxi(ra.size(), rb.size()):
		var x: Variant = ra[i] if i < ra.size() else null
		var y: Variant = rb[i] if i < rb.size() else null
		if x == null or y == null:
			return {"same": false, "i": i, "field": "count", "a": x, "b": y}
		for f in fields:
			if str(x[f]) != str(y[f]):
				return {"same": false, "i": i, "field": f, "a": x[f], "b": y[f]}
	return {"same": true}


## 原表口径的同段同档极差：{"段/档": {members, excluded, hi, lo, hi_a, lo_a, range}}
static func spread(result: Dictionary) -> Dictionary:
	var out := {}
	var groups: Dictionary = result.get("groups", {})
	for k in result["brackets"]:
		for tier in result["tiers"]:
			var members: Array = []
			var excluded: Array = []
			var hi := -1.0
			var lo := 2.0
			var hi_a := ""
			var lo_a := ""
			for a in result["archetypes"]:
				var row: Dictionary = (result["cells"] as Dictionary).get("%s/%d" % [a, k], {})
				if not row.has(tier):
					continue
				if groups.has(a):
					excluded.append(a)
					continue
				members.append(a)
				var r := float(row[tier]["rate"])
				if r > hi:
					hi = r
					hi_a = a
				if r < lo:
					lo = r
					lo_a = a
			var got := {"members": members, "excluded": excluded, "hi": null, "lo": null, "hi_a": hi_a, "lo_a": lo_a, "range": null}
			if hi >= 0.0:
				got["hi"] = hi
				got["lo"] = lo
				got["range"] = hi - lo
			out["%d/%d" % [k, tier]] = got
	return out
