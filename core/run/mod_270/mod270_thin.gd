## MOD-270：难度规则下休息点和撤离点的留取（只读，新图副本）。
##
## 原版两步（[DifficultyMap]）：[method DifficultyMap.trim_rests] 休息点留 keep_percent%（向下取整，至少 1 个；只有 0 / 1 个不动），
## 按种子派生的随机洗牌决定留哪些，其余变路口（边不动、内容清空）；[method DifficultyMap.keep_one_extract] 只留一个撤离点：
## 先找带 closes_at（定时关闭）的、再找免费里 id 最小的、都收费就留 id 最小的并免掉费用，其余变路口。
## 这里在副本上照同样的次序走，逐点写结果与原因、费用差异，并核边与未选节点内容不动。原图不动，读回的旧图不再删点。
class_name Mod270Thin
extends RefCounted

const K := preload("res://core/run/mod_270/mod270_keys.gd")


## 休息点：[param fresh] = false（读回的旧图）只报现状，不再删
static func rests(graph: MapGraph, keep_percent: int, p_seed: int, fresh: bool = true, raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw, K.RESTS)
	var out := {"on": key["on"], "why": key["why"]}
	if not key["on"]:
		return out
	var ids: Array[int] = []
	for id in graph.node_ids():
		if graph.get_node(id).type == &"rest":
			ids.append(id)
	ids.sort()
	out["mode"] = "fresh" if fresh else "settled"
	out["rests"] = ids.size()
	if not fresh:
		out["kept"] = ids
		out["rows"] = []
		return out
	var rows: Array = []
	var kept: Array = []
	if keep_percent >= 100 or ids.size() <= 1:
		for id in ids:
			rows.append({"id": id, "fate": "kept", "why": "untouched"})
			kept.append(id)
		out["keep"] = ids.size()
		out["rows"] = rows
		out["kept"] = kept
		return out
	var keep := maxi(1, floori(float(ids.size() * maxi(0, keep_percent)) / 100.0))
	var order: Array[int] = ids.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([p_seed, "rest_trim"])
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	for k in order.size():
		var id: int = order[k]
		if k < keep:
			rows.append({"id": id, "fate": "kept", "why": "drawn"})
			kept.append(id)
		else:
			rows.append({"id": id, "fate": "junction", "why": "over_keep", "lost": graph.get_node(id).content.keys()})
	kept.sort()
	out["keep"] = keep
	out["rows"] = rows
	out["kept"] = kept
	return out


## 撤离点：留哪一个、为什么、费用差异
static func extract(graph: MapGraph, fresh: bool = true, raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw, K.EXTRACT)
	var out := {"on": key["on"], "why": key["why"]}
	if not key["on"]:
		return out
	var ids: Array[int] = []
	for id in graph.node_ids():
		if graph.get_node(id).type == &"extract":
			ids.append(id)
	ids.sort()
	out["mode"] = "fresh" if fresh else "settled"
	out["extracts"] = ids.size()
	if ids.is_empty():
		out["keep"] = -1
		out["reason"] = "none"
		out["rows"] = []
		return out
	if not fresh:
		out["keep"] = ids[0] if ids.size() == 1 else -1
		out["reason"] = "settled"
		out["rows"] = []
		return out
	var keep := -1
	var reason := ""
	for id in ids:
		if graph.get_node(id).content.has("closes_at"):
			keep = id
			reason = "closing"
			break
	if keep < 0:
		for id in ids:
			if PaidExtracts.fee_of(graph.get_node(id)) == 0:
				keep = id
				reason = "free_lowest"
				break
	if keep < 0:
		keep = ids[0]
		reason = "all_paid_lowest"
	var rows: Array = []
	for id in ids:
		var fee := PaidExtracts.fee_of(graph.get_node(id))
		if id == keep:
			rows.append({"id": id, "fate": "kept", "fee_before": fee, "fee_after": 0})
		else:
			rows.append({"id": id, "fate": "junction", "fee_before": fee, "fee_after": 0, "lost": graph.get_node(id).content.keys()})
	out["keep"] = keep
	out["reason"] = reason
	out["rows"] = rows
	return out


## 边的签名（排序后的端点对）：变路口不动边
static func edges_of(graph: MapGraph) -> Array:
	var out: Array = []
	for id in graph.node_ids():
		for e in graph.edges_of(id):
			var a := mini((e as MapEdge).from_id, (e as MapEdge).to_id)
			var b := maxi((e as MapEdge).from_id, (e as MapEdge).to_id)
			if not out.has([a, b]):
				out.append([a, b])
	out.sort()
	return out
