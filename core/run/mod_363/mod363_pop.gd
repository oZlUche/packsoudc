## MOD-363：扫表敌人清单与地图实遇频次。覆盖清单逐条列池里每一项收不收（零权重、无定义、重复、空项）；
## 频率样本逐图还原（每张图的种子、开没开成、战斗点、带敌人的点、没带敌人的战斗点），按地图种子和点号定位，
## 与原 real_nodes 逐点对照；四栏（敌人、强度、类别、危险）各自独立计数，合计与漏点单列，与原 population_summary 对照；
## 去重后的敌人种类与重复遇敌次数分开；最后把「池中未遇」与「图上新增」各自解释。只读原实现，不重算胜率。
class_name Mod363Pop
extends RefCounted

const K := preload("res://core/run/mod_363/mod363_keys.gd")
const X := preload("res://core/run/calibration/balance_experiment.gd")
const COLS: Array[String] = ["enemy", "strength", "kind", "danger"]


## 池里每一项：{k, enemy, weight, defined, why}；why = ok / null_entry / zero_weight / undefined / duplicate
static func targets_view(pool: EnemyPool, enemies: EnemyDatabase) -> Dictionary:
	var rows: Array = []
	var seen := {}
	var kept: Array = []
	for k in pool.entries.size():
		var e: EnemyPoolEntry = pool.entries[k]
		if e == null:
			rows.append({"k": k, "enemy": "", "weight": null, "defined": false, "why": "null_entry"})
			continue
		var defined := enemies.enemy(e.enemy) != null
		var why := "ok"
		if e.weight <= 0.0:
			why = "zero_weight"
		elif not defined:
			why = "undefined"
		elif seen.has(e.enemy):
			why = "duplicate"
		if why == "ok":
			seen[e.enemy] = true
			kept.append(String(e.enemy))
		rows.append({"k": k, "enemy": String(e.enemy), "weight": e.weight, "defined": defined, "why": why})
	kept.sort()
	var orig: Array = X.coverage_targets(pool, enemies).map(func(x: StringName) -> String: return String(x))
	var counts := {}
	for r in rows:
		counts[r["why"]] = int(counts.get(r["why"], 0)) + 1
	return {"rows": rows, "targets": kept, "orig": orig, "same": kept == orig, "counts": counts}


## 逐图还原：每张图 {map_seed, started, nodes, combat, with_enemy, combat_no_enemy: [node_id]}，带敌人的点同原字段
static func maps_view(ctx: Dictionary) -> Dictionary:
	var maps_out: Array = []
	var points: Array = []
	var chapter: ChapterDef = ctx.get("chapter", null)
	if chapter == null:
		return {"maps": maps_out, "points": points, "why": "no_chapter"}
	var n := maxi(1, int(ctx.get("maps", 20)))
	var base := int(ctx.get("seed", 1))
	var combat_types: Array = ["battle", "elite", "core", "boss", "hunter"]
	for k in n:
		var seed_v := base * 1000 + k
		var s := RunState.start(chapter, seed_v, ctx["items"], ctx["enemies"], ctx.get("sets", null), [] as Array[StringName], {},
			[] as Array[StringName], null, [], ctx.get("difficulty", null))
		var m := {"map_seed": seed_v, "started": s != null and s.map != null, "nodes": 0, "combat": 0, "with_enemy": 0, "combat_no_enemy": []}
		if m["started"]:
			var ids: Array = s.map.node_ids()
			m["nodes"] = ids.size()
			for id in ids:
				var node := s.map.get_node(id)
				var has := EnemyKit.has_enemy(node.content)
				if combat_types.has(String(node.type)):
					m["combat"] = int(m["combat"]) + 1
					if not has:
						(m["combat_no_enemy"] as Array).append(id)
				if has:
					m["with_enemy"] = int(m["with_enemy"]) + 1
					points.append({"map_seed": seed_v, "node_id": id, "type": String(node.type), "kind": String(node.layout.get("kind", "")),
						"danger": node.danger, "map_tier": node.tier, "strength": int(node.content.get("strength", 0)), "enemy": String(node.content.get("enemy", ""))})
		maps_out.append(m)
	return {"maps": maps_out, "points": points, "why": "ok"}


static func _key(p: Dictionary) -> String:
	return "%d#%s" % [int(p.get("map_seed", 0)), str(p.get("node_id", ""))]


## 逐点对照：按「地图种子#点号」定位，比四栏与类型；返回首个不同与只在一边的点
static func diff_points(mine: Array, orig: Array) -> Dictionary:
	var a := {}
	for p in mine:
		a[_key(p)] = p
	var b := {}
	for p in orig:
		b[_key(p)] = p
	var only_mine: Array = []
	var only_orig: Array = []
	var first: Variant = null
	for k in a:
		if not b.has(k):
			only_mine.append(k)
			continue
		if first == null:
			for c in COLS + ["type"]:
				if str(a[k].get(c, "")) != str(b[k].get(c, "")):
					first = {"at": k, "field": c, "mine": a[k].get(c), "orig": b[k].get(c)}
					break
	for k in b:
		if not a.has(k):
			only_orig.append(k)
	return {"only_mine": only_mine, "only_orig": only_orig, "first": first, "same": only_mine.is_empty() and only_orig.is_empty() and first == null}


## 四栏独立计数：每栏 {buckets, total, missing: [定位]}；missing = 没有这一栏或是空串；另给敌人种类数与重复遇敌次数
static func tally(points: Array) -> Dictionary:
	var out := {}
	for c in COLS:
		var buckets := {}
		var missing: Array = []
		for p in points:
			var d := p as Dictionary
			if not d.has(c) or str(d[c]) == "":
				missing.append(_key(d))
			var v := str(d.get(c, ""))
			buckets[v] = int(buckets.get(v, 0)) + 1
		var total := 0
		for v in buckets:
			total += int(buckets[v])
		out[c] = {"buckets": buckets, "total": total, "missing": missing}
	var enemies: Dictionary = out["enemy"]["buckets"]
	var kinds := 0
	var repeat := 0
	for e in enemies:
		if String(e) == "":
			continue
		kinds += 1
		repeat += int(enemies[e]) - 1
	out["nodes"] = points.size()
	out["enemy_kinds"] = kinds
	out["repeat_encounters"] = repeat
	return out


## 与原 population_summary 逐栏对照
static func same_summary(t: Dictionary, orig: Dictionary) -> Dictionary:
	var out := {"nodes": int(t["nodes"]) == int(orig.get("nodes", -1))}
	for c in COLS:
		out[c] = t[c]["buckets"] == orig.get(c, {})
	return out


## 池中未遇（在覆盖清单里、图上没出现）与图上新增（图上出现、不在清单里，说明原因：池里零权重 / 无定义 / 池里没有）
static func contrast(targets: Dictionary, points: Array) -> Dictionary:
	var on_map := {}
	for p in points:
		var e := String(p.get("enemy", ""))
		if e != "":
			on_map[e] = int(on_map.get(e, 0)) + 1
	var unseen: Array = []
	for e in targets["targets"]:
		if not on_map.has(e):
			unseen.append(e)
	var in_pool := {}
	for r in targets["rows"]:
		if String(r["enemy"]) != "" and not in_pool.has(r["enemy"]):
			in_pool[r["enemy"]] = r["why"]
		elif String(r["enemy"]) != "" and r["why"] == "ok":
			in_pool[r["enemy"]] = "ok"
	var added: Array = []
	for e in on_map:
		if (targets["targets"] as Array).has(e):
			continue
		added.append({"enemy": e, "count": on_map[e], "why": "pool_" + String(in_pool[e]) if in_pool.has(e) else "not_in_pool"})
	unseen.sort()
	added.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["enemy"]) < String(b["enemy"]))
	return {"pool_unseen": unseen, "map_added": added}


## 总入口：清单 + 逐图 + 逐点对照 + 四栏 + 对照解释
static func read(ctx: Dictionary, raw: Variant = null) -> Dictionary:
	var key := K.resolve(raw)
	if not key["on"]:
		return key
	var tv := targets_view(ctx["pool"], ctx["enemies"])
	var mv := maps_view(ctx)
	var orig_points: Array = X.real_nodes(ctx)
	var dp := diff_points(mv["points"], orig_points)
	var tl := tally(mv["points"])
	var orig_sum := X.population_summary(orig_points)
	return {
		"on": true, "targets": tv, "maps": mv["maps"], "points": mv["points"], "points_diff": dp, "tally": tl,
		"orig_summary": orig_sum, "summary_same": same_summary(tl, orig_sum), "contrast": contrast(tv, mv["points"]),
	}
