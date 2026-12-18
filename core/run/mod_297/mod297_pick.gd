## MOD-297 遭遇强度与实际候选敌人：沿原 [method StrengthRule.wanted] → [method EnemyPlacer.wanted_strength] → [method EnemyPlacer.candidates] → [method EnemyPlacer.pick]，
## 给出每一项加了几档（深度、危险、类型、难度、规模、步数、搜索次数，封没封顶）、原始档位、夹进池内的档位、每一行能不能入选与为什么、
## 容差内有没有人（没有就取最近一档、同距离两档都留）、实抽是哪一行，再与原 pick（随机数另一副本）对账并比下一随机值。
## 生成时固定的敌人（exploration 为空、随机数 = content_seed）与探索途中才造的敌人（随机点揭成战斗、搜索遭遇：按 as_type 视图 + 当前探索度）分开。
## 只读：节点、池、调用方随机数都不动。不碰 MOD-171 的属性倍率、MOD-172 的危险替换。
class_name Mod297Pick
extends RefCounted


static func _clone(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var c := RandomNumberGenerator.new()
	c.seed = rng.seed
	c.state = rng.state
	return c


## 档位拆解：每一项加几档，与原 wanted / wanted_strength 对账
static func strength(pool: EnemyPool, node: MapNode, depth: float, difficulty: int, scale_id: StringName, exploration: Dictionary = {}) -> Dictionary:
	var r := pool.strength_rule
	var out := {"rule": r != null}
	if r == null:
		out.merge({"raw": 0, "orig_raw": 0, "wanted": pool.clamp_strength(0), "orig": EnemyPlacer.wanted_strength(pool, node, depth, difficulty, scale_id, exploration)})
		out["match"] = int(out["wanted"]) == int(out["orig"])
		return out
	var d := clampf(depth, 0.0, 1.0)
	var steps := int(exploration.get("steps", 0))
	var searches := int(exploration.get("searches", 0))
	@warning_ignore("integer_division")
	var st_raw := steps / r.steps_per_tier if r.steps_per_tier > 0 else 0
	@warning_ignore("integer_division")
	var se_raw := searches / r.searches_per_tier if r.searches_per_tier > 0 else 0
	var parts := {
		"depth": roundi(lerpf(float(r.by_depth.x), float(r.by_depth.y), d)),
		"danger": node.danger * r.danger_bonus,
		"type": int(r.type_bonus.get(String(node.type), 0)),
		"difficulty": maxi(0, difficulty) * r.difficulty_bonus,
		"scale": int(r.by_scale.get(String(scale_id), 0)),
		"steps": mini(r.steps_max_bonus, st_raw) if r.steps_per_tier > 0 else 0,
		"searches": mini(r.searches_max_bonus, se_raw) if r.searches_per_tier > 0 else 0,
	}
	var sum := 0
	for k in parts:
		sum += int(parts[k])
	var raw := maxi(0, sum)
	var levels := pool.strengths()
	out.merge({"parts": parts, "steps_capped": r.steps_per_tier > 0 and st_raw > r.steps_max_bonus,
		"searches_capped": r.searches_per_tier > 0 and se_raw > r.searches_max_bonus,
		"raw": raw, "orig_raw": r.wanted(node, depth, difficulty, scale_id, exploration),
		"wanted": pool.clamp_strength(raw), "orig": EnemyPlacer.wanted_strength(pool, node, depth, difficulty, scale_id, exploration),
		"levels": levels, "clamped": not levels.is_empty() and (raw < levels[0] or raw > levels[-1])})
	out["match"] = int(out["raw"]) == int(out["orig_raw"]) and int(out["wanted"]) == int(out["orig"])
	return out


## 候选：每一行能不能入选（zero_weight / not_fit / no_def / far），容差、最近距离、实际上限，与原 candidates 逐行对账
static func candidates(pool: EnemyPool, enemies: EnemyDatabase, node: MapNode, wanted: int) -> Dictionary:
	var rows: Array = []
	var fitting: Array = []
	for i in pool.entries.size():
		var e: EnemyPoolEntry = pool.entries[i]
		var row := {"i": i, "enemy": String(e.enemy) if e != null else "", "weight": e.weight if e != null else 0.0, "strength": -1, "dist": -1}
		if e == null or e.weight <= 0.0:
			row["why"] = "zero_weight"
		elif not e.fits(node):
			row["why"] = "not_fit"
		elif enemies.enemy(e.enemy) == null:
			row["why"] = "no_def"
		else:
			row["strength"] = enemies.enemy(e.enemy).strength
			row["dist"] = absi(int(row["strength"]) - wanted)
			row["why"] = ""
			fitting.append(i)
		rows.append(row)
	var tol := pool.strength_rule.tolerance if pool.strength_rule != null else 0
	var best := 1 << 30
	for i in fitting:
		best = mini(best, int(rows[i]["dist"]))
	var limit := maxi(tol, best) if not fitting.is_empty() else -1
	var picked: Array = []
	for i in fitting:
		if int(rows[i]["dist"]) <= limit:
			picked.append(i)
			rows[i]["in"] = true
		else:
			rows[i]["why"] = "far"
	var orig := EnemyPlacer.candidates(pool, enemies, node, wanted)
	var orig_i: Array = []
	for e in orig:
		orig_i.append(pool.entries.find(e))
	var dists := {}
	for i in picked:
		dists[int(rows[i]["strength"])] = true
	return {"rows": rows, "tol": tol, "best": best if not fitting.is_empty() else -1, "limit": limit, "nearest": not fitting.is_empty() and best > tol,
		"picked": picked, "orig": orig_i, "match": picked == orig_i, "strengths_in": dists.keys(), "empty": picked.is_empty()}


## 全套：档位 → 候选 → 实抽（随机数副本复演 + 原 pick 另一副本对账 + 下一随机值）。[param rng] 不动
static func explain(pool: EnemyPool, enemies: EnemyDatabase, node: MapNode, depth: float, difficulty: int, scale_id: StringName,
		rng: RandomNumberGenerator, exploration: Dictionary = {}, cfg: Mod297Config = null) -> Dictionary:
	if pool == null or enemies == null or node == null:
		return {"ok": false, "why": "no_pool" if pool == null else ("no_enemies" if enemies == null else "no_node")}
	var before := JSON.stringify(node.to_dict())
	var cw := cfg.why() if cfg != null else ""
	var wanted := EnemyPlacer.wanted_strength(pool, node, depth, difficulty, scale_id, exploration)
	var ref := _clone(rng) if rng != null else null
	if cw != "":
		var e0 := EnemyPlacer.pick(pool, enemies, node, wanted, ref) if ref != null else null
		return {"ok": true, "why": "plain:" + cw, "wanted": wanted, "orig_pick": String(e0.enemy) if e0 != null else ""}
	var st := strength(pool, node, depth, difficulty, scale_id, exploration)
	var cs := candidates(pool, enemies, node, wanted)
	var diff: Array = []
	if not bool(st["match"]):
		diff.append({"what": "strength", "mine": [st["raw"], st["wanted"]], "orig": [st["orig_raw"], st["orig"]]})
	if not bool(cs["match"]):
		diff.append({"what": "candidates", "mine": cs["picked"], "orig": cs["orig"]})
	var out := {"why": "", "mode": "explore" if not exploration.is_empty() else "fixed", "strength": st, "candidates": cs, "wanted": wanted}
	if rng == null:
		out["why"] = "no_rng"
	elif cs["picked"].is_empty():
		out["why"] = "empty"
		var e1 := EnemyPlacer.pick(pool, enemies, node, wanted, ref)
		if e1 != null:
			diff.append({"what": "pick", "mine": "", "orig": String(e1.enemy)})
		var mine_rng := _clone(rng)
		out["next_same"] = mine_rng.randi() == ref.randi()
		if not bool(out["next_same"]):
			diff.append({"what": "next"})
	else:
		var mine_rng := _clone(rng)
		var weights: Array[float] = []
		var total := 0.0
		for i in cs["picked"]:
			weights.append(float(cs["rows"][i]["weight"]))
			total += float(cs["rows"][i]["weight"])
		var roll := mine_rng.randf()
		var left := roll * total
		var at := weights.size() - 1
		for j in weights.size():
			left -= weights[j]
			if left <= 0.0:
				at = j
				break
		var row_i: int = cs["picked"][at]
		var e2 := EnemyPlacer.pick(pool, enemies, node, wanted, ref)
		var orig_i := pool.entries.find(e2) if e2 != null else -1
		out["roll"] = roll
		out["pick_row"] = row_i
		out["pick"] = String(pool.entries[row_i].enemy)
		out["orig_pick"] = String(e2.enemy) if e2 != null else ""
		if orig_i != row_i:
			diff.append({"what": "pick", "mine": row_i, "orig": orig_i})
		var p := {}
		for j in weights.size():
			p[cs["picked"][j]] = weights[j] / total
		out["p"] = p
		var nm := mine_rng.randi()
		var no := ref.randi()
		out["next_same"] = nm == no
		if nm != no:
			diff.append({"what": "next"})
	if JSON.stringify(node.to_dict()) != before:
		diff.append({"what": "touched_node"})
	out["ok"] = diff.is_empty()
	out["diff"] = diff
	return out


## 一局里某个点：生成时固定的（节点内容里已有的敌人 vs 按生成口径复演）与探索途中会造的（按 [param as_type] 视图、当前探索度、原 _rng_for 的那条随机数）
static func node_view(events: NodeEvents, node_id: int, as_type: StringName = &"battle", tag: String = "enemy") -> Dictionary:
	if events == null or events.graph == null or not events.graph.has_node(node_id):
		return {"ok": false, "why": "no_node"}
	var node := events.graph.get_node(node_id)
	var before := JSON.stringify(node.to_dict())
	var depth := events._depth_of(node)
	var out := {"node": node_id, "type": String(node.type), "has_enemy": EnemyKit.has_enemy(node.content)}
	if bool(out["has_enemy"]):
		var fixed_rng := RandomNumberGenerator.new()
		fixed_rng.seed = node.content_seed
		var fx := explain(events.pool, events.enemies, node, depth, events.difficulty, events.scale_id, fixed_rng, {})
		out["fixed"] = fx
		out["preset"] = {"enemy": String(node.content.get("enemy", "")), "strength": int(node.content.get("strength", -1))}
		out["preset_same"] = String(fx.get("pick", "")) == String(out["preset"]["enemy"]) and int(fx.get("wanted", -2)) == int(out["preset"]["strength"])
	var view := MapNode.from_dict(node.to_dict())
	view.type = as_type
	out["live"] = explain(events.pool, events.enemies, view, depth, events.difficulty, events.scale_id, events._rng_for(node, tag), events.exploration())
	out["ok"] = JSON.stringify(node.to_dict()) == before
	return out
