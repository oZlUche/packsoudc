## MOD-305：多猎手出生点和领地重叠，只读明细。
##
## [method plan_spawn]：还没出现时，沿原 HunterSystem.spawn 的次序逐只算：已占位置（玩家 + 前序家点）、每个候选点到已占的最小距离与到玩家的距离、
## 满足「离玩家至少 spawn_min_distance」的最远点，没有就放宽成不看玩家距离的最远点、领地（原 _territory_around，半径非正 = 整张图）；
## 只调原系统的只读函数，不取随机数、不发编号（战败档 loss_id 要取随机数，这里不算）。
## [method view]：已出现后按 uid 列家点、位置、存活、领地、与别的活猎手领地相交的点，以及每个相邻点能不能走、为什么不能
## （照原 allowed_moves 的判法：出了自己领地 / 别的活猎手站着 / 在别的活猎手领地里），并核和原 allowed_moves 一致。死了的不再占点、不再挡领地。
## 都不重生、不提前选路、不重算 MOD-287 的感知。
class_name Mod305Homes
extends RefCounted

const K := preload("res://core/run/mod_305/mod305_keys.gd")


## 类型数组转成普通数组（比较、输出都用普通的）
static func _plain(a: Array) -> Array:
	var out: Array = []
	out.assign(a)
	return out


static func plan_spawn(sys: HunterSystem, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	if sys == null or sys.run == null:
		return {"on": true, "why": "no_system"}
	if sys.has_spawned:
		return {"on": true, "why": "spawned"}
	var c := sys.config
	if c == null or c.hunter_ids.is_empty() or sys.defs.is_empty():
		return {"on": true, "why": "no_hunters", "rows": []}
	var count := c.count_for(sys.run.scale_id())
	var player := sys.player_node()
	var taken: Array[int] = [player]
	var rows: Array = []
	for i in count:
		var def: HunterDef = sys.defs.get(c.hunter_ids[i % c.hunter_ids.size()], null)
		var row := {"index": i, "def": String(c.hunter_ids[i % c.hunter_ids.size()]), "taken": _plain(taken)}
		if def == null:
			row["why"] = "no_def"
			rows.append(row)
			continue
		var best := -1
		var best_d := -1.0
		var relaxed := -1
		var relaxed_d := -1.0
		var ties: Array = []
		for id in sys.run.map.node_ids():
			if taken.has(id):
				continue
			var d := INF
			for t in taken:
				d = minf(d, sys.metric.distance(id, t))
			if d > relaxed_d:
				relaxed = id
				relaxed_d = d
			if sys.metric.distance(id, player) >= c.spawn_min_distance:
				if d > best_d:
					best = id
					best_d = d
					ties = [id]
				elif d == best_d:
					ties.append(id)
		var home := best if best >= 0 else relaxed
		var real := sys._farthest_node(taken, c.spawn_min_distance)
		if home < 0:
			row.merge({"why": "no_node", "real": real})
			rows.append(row)
			break
		row.merge({"why": "ok" if best >= 0 else "relaxed", "home": home, "real": real, "same": real == home,
			"to_taken": best_d if best >= 0 else relaxed_d, "to_player": sys.metric.distance(home, player), "ties": ties,
			"radius": def.territory_radius, "territory": _plain(sys._territory_around(home, def.territory_radius)),
			"whole_map": def.territory_radius <= 0.0})
		rows.append(row)
		taken.append(home)
	return {"on": true, "why": "ok", "count": count, "min_distance": c.spawn_min_distance, "rows": rows}


## 一只猎手的相邻点：[{id, ok, why, by}]，按原 allowed_moves 的先后判
static func moves_of(sys: HunterSystem, h: Hunter) -> Array:
	var out: Array = []
	for id in sys.run.map.neighbors(h.node_id):
		var row := {"id": id, "ok": true, "why": "ok"}
		if not h.territory.is_empty() and not h.territory.has(id):
			row.merge({"ok": false, "why": "outside_own"}, true)
		else:
			for other in sys.alive():
				if other == h:
					continue
				if other.node_id == id:
					row.merge({"ok": false, "why": "occupied", "by": other.uid}, true)
					break
				if not other.territory.is_empty() and other.territory.has(id):
					row.merge({"ok": false, "why": "other_territory", "by": other.uid}, true)
					break
		out.append(row)
	return out


static func view(sys: HunterSystem, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	if sys == null or sys.run == null:
		return {"on": true, "why": "no_system"}
	if not sys.has_spawned:
		return {"on": true, "why": "not_spawned"}
	var rows: Array = []
	var all_same := true
	for h in sys.hunters:
		var row := {"uid": h.uid, "def": String(h.def_id), "home": h.home_id, "node": h.node_id, "alive": h.alive,
			"territory": _plain(h.territory), "whole_map": h.territory.is_empty(), "overlaps": []}
		if h.alive:
			for other in sys.alive():
				if other == h:
					continue
				var shared: Array = []
				if h.territory.is_empty():
					shared = _plain(other.territory)
				elif other.territory.is_empty():
					shared = _plain(h.territory)
				else:
					for id in h.territory:
						if other.territory.has(id):
							shared.append(id)
				if not shared.is_empty():
					(row["overlaps"] as Array).append({"uid": other.uid, "shared": shared})
			var moves := moves_of(sys, h)
			var ok: Array = []
			for m in moves:
				if bool(m["ok"]):
					ok.append(m["id"])
			var real := _plain(sys.allowed_moves(h))
			row.merge({"moves": moves, "allowed": ok, "same": ok == real})
			all_same = all_same and ok == real
		rows.append(row)
	return {"on": true, "why": "ok", "rows": rows, "same": all_same}
