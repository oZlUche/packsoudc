## MOD-284：地图岔路口合并与原边保留，只读拓扑。
##
## [method plan] 给绘制层：四岔、三岔（原 MapJunctions.find 的结果与次序：先四后三、同档 tier 和高的先、并列按 id 字典序），
## 被路口占用的边，和每条原边该怎么画（并进哪个路口，或单独一条线）。merge = 假 时没有路口，所有原边都单独画。
## 不建节点、不改边、不缩短路线；合法移动仍只看原图。
class_name Mod284Draw
extends RefCounted

const K := preload("res://core/run/mod_284/mod284_keys.gd")


## {on, why, quads, tris, edge_keys, rows, lines, version}；rows 按 graph.edges 原顺序，一条原边一行：
## {from, to, key, portal, as: "quad" | "tri" | "line", group}（group = 在 quads / tris 里的下标，line 为 -1）
static func plan(graph: MapGraph, merge: bool = true, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var j := MapJunctions.find(graph) if merge else {"quads": [], "tris": [], "edge_keys": {}}
	var owner := {}     # 边 key → [种类, 下标]
	for kind in ["quads", "tris"]:
		var list: Array = j[kind]
		for i in list.size():
			for key in MapJunctions._edge_keys(list[i]):
				owner[key] = ["quad" if kind == "quads" else "tri", i]
	var rows: Array = []
	var lines: Array = []
	if graph != null:
		for e in graph.edges:
			var key := MapJunctions.edge_key(e.from_id, e.to_id)
			var row := {"from": e.from_id, "to": e.to_id, "key": key, "portal": e.is_portal(), "as": "line", "group": -1}
			if (j["edge_keys"] as Dictionary).has(key):
				row["as"] = String(owner[key][0])
				row["group"] = int(owner[key][1])
			else:
				lines.append(key)
			rows.append(row)
	return {"on": true, "why": k["why"], "quads": j["quads"], "tris": j["tris"], "edge_keys": j["edge_keys"], "rows": rows, "lines": lines, "merge": merge, "version": graph.version if graph != null else -1}


## 每条原边画几次：单独一条线算一次；并进路口的，同一对点在路口里只画一条腿，记一次。
## 返回 {key: 次数}；同一对点有两条原边（比如一条普通路一条传送）时，并进路口的那对只画一次
static func draw_counts(p: Dictionary) -> Dictionary:
	var out := {}
	for key in p.get("lines", []):
		out[key] = int(out.get(key, 0)) + 1
	for kind in ["quads", "tris"]:
		for clique in p.get(kind, []):
			for key in MapJunctions._edge_keys(clique):
				out[key] = int(out.get(key, 0)) + 1
	return out


## 路口里有没有哪一对点其实不相连（不该发生；拓扑只认两两相连）
static func phantom_legs(graph: MapGraph, p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for kind in ["quads", "tris"]:
		for clique in p.get(kind, []):
			for key in MapJunctions._edge_keys(clique):
				var ab := key.split(":")
				var e := graph.edge_between(int(ab[0]), int(ab[1]))
				if e == null or e.is_portal():
					out.append(key)
	return out


## 判旧用：图改过（version 变）就要重算
static func still_valid(graph: MapGraph, p: Dictionary) -> bool:
	return bool(p.get("on", false)) and graph != null and int(p.get("version", -2)) == graph.version
