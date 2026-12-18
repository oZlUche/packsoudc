## MOD-322：材料点分环落位与名额外溢（只读明细）。trace 在类型分配之前那张图的副本上，用同一主随机流位置照原样再分配一次，
## 记下每一环材料点的需求（本环配额 + 内环溢出）、路线外 / 只在搜索路线 / 不能动 / 已钉死的点、实际落位（原类型、组别）、
## 外溢到下一环的种类，最外环还放不下的就是没落的；主随机流前后不动、派生流种子。read 列最终图每个材料点的环、种类与产物表。
## 止于生成阶段，不重做 MOD-268 的难度留点，不补造节点。
class_name Mod322Materials
extends RefCounted

const K := preload("res://core/run/mod_322/mod322_keys.gd")
const T := preload("res://core/run/mod_322/mod322_typer.gd")


static func trace(pre: Dictionary, rng_state: int, cfg: RingMapConfig, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	if cfg == null:
		return {"on": true, "why": "no_config"}
	var g := MapGraph.from_dict(pre)
	var rng := RandomNumberGenerator.new()
	rng.state = rng_state
	var typer := T.new()
	var ok := typer.assign(g, cfg, rng)
	var rings: Array = typer.book
	var dropped: Array = (rings[rings.size() - 1]["left"] as Array).duplicate() if not rings.is_empty() else []
	var asked := 0
	for r in rings:
		asked += int((r["wanted"] as Array).size()) - _carried_in(rings, int(r["ring"]))
	var placed := 0
	for r in rings:
		placed += int(r["placed"])
	return {"on": true, "why": "ok" if ok else "assign_failed", "ok": ok, "rings": rings, "dropped": dropped, "asked": asked, "placed": placed,
		"main_before": typer.main_before, "main_after": typer.main_after, "main_kept": typer.main_before == typer.main_after,
		"derived_seed": typer.derived_seed, "graph": g, "rng_after": rng.state}


## 第 r 环的需求里有几个是内环溢出来的（上一次调用的 left）
static func _carried_in(rings: Array, r: int) -> int:
	var prev: Dictionary = {}
	for x in rings:
		if int(x["ring"]) == r:
			return (prev.get("left", []) as Array).size() if not prev.is_empty() else 0
		prev = x
	return 0


## 最终图上的材料点：{rows: [{id, ring, kind, type, produce, ring_produce, produce_ok}], by_ring: {ring: {kind: n}}, produce_all_ok}
static func read(g: MapGraph, cfg: RingMapConfig) -> Dictionary:
	var rows: Array = []
	var by_ring := {}
	var all_ok := true
	for id in g.node_ids():
		var n := g.get_node(id)
		var r := int(n.layout.get("ring", 0))
		var spec := cfg.spec_for_ring(r) if cfg != null else null
		var expect := {}
		if spec != null:
			for t in spec.produce:
				expect[String(t)] = float(spec.produce[t])
		var have := {}
		for t in n.produce:
			have[String(t)] = float(n.produce[t])
		var ok := have == expect if spec != null and not spec.produce.is_empty() else true
		all_ok = all_ok and ok
		var kind := String(n.content.get("search_kind", ""))
		if kind == "":
			continue
		var per: Dictionary = by_ring.get_or_add(r, {})
		per[kind] = int(per.get(kind, 0)) + 1
		rows.append({"id": id, "ring": r, "kind": kind, "type": String(n.type), "produce": have, "ring_produce": expect, "produce_ok": ok})
	return {"rows": rows, "by_ring": by_ring, "produce_all_ok": all_ok, "count": rows.size()}
