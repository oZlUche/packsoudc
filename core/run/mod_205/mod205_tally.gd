## MOD-205：搜索节点计数（按局按点一次）与实际搜取次数分开。全只读，不动随机流、收获、地图。
## 计分用的是「翻开过几个点」（tally.searches，与 searched_nodes 同步，开会话那一刻记，不看掉没掉东西、搜了几下）；
## 实际搜了几下记在点上（node.content.searches），只给明细看。独立发掘（detached）不算翻开这个点。
## 旧档没有 searched_nodes：单列 missing_set，原样报 tally，不从物品数或点上的次数反推。
class_name Mod205Tally
extends RefCounted


## 这一次打开算不算新翻开一个点（同原版 RunState 里 search_opened 的那段判断）
static func would_count(run: RunState, node: MapNode, session: SearchSession) -> Dictionary:
	if node == null:
		return {"count": false, "why": "no_node"}
	if session != null and session.detached:
		return {"count": false, "why": "detached"}
	if run.searched_nodes.has(node.id):
		return {"count": false, "why": "already"}
	return {"count": true, "why": "new"}


static func _kind(node: MapNode) -> String:
	if ResourceNodes.is_resource(node):
		return "resource"
	return String(node.type)


## 本局的计数事实
static func facts(run: RunState, cfg: Variant = {}) -> Dictionary:
	var key := Mod205Keys.resolve(cfg)
	var ids: Array = run.searched_nodes.keys().map(func(k) -> int: return int(k))
	ids.sort()
	var searches := int(run.tally.get("searches", 0))
	var out := {"nodes": ids, "searches": searches, "score_input": searches, "status": "ok" if ids.size() == searches else "mismatch",
		"rows": [], "assist": bool(key["on"]), "assist_why": String(key["why"])}
	if bool(key["on"]) and run.map != null:
		for id in ids:
			var n := run.map.get_node(int(id))
			if n != null:
				out["rows"].append({"id": int(id), "kind": _kind(n), "pulls": int(n.content.get("searches", 0))})
	return out


## 读一份局档字典（不建局）：有没有集合、集合里几个、tally 记几个
static func read_save(d: Dictionary) -> Dictionary:
	var has_set := d.has("searched_nodes")
	var ids: Array = []
	for id in d.get("searched_nodes", []):
		if not ids.has(int(id)):
			ids.append(int(id))
	ids.sort()
	var searches := int((d.get("tally", {}) as Dictionary).get("searches", 0))
	var status := "ok"
	if not has_set:
		status = "missing_set" if searches > 0 else "ok"
	elif ids.size() != searches:
		status = "mismatch"
	return {"has_set": has_set, "nodes": ids, "searches": searches, "status": status}
