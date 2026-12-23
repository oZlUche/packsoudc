## FACTION-01：「最近的某类点在哪边」—— 勘探员和随行救护共用。
##
## 地图上本来就看得见各点是什么，看不透的只有随机点。所以先找藏在随机点里的（指过的那个随机点当场揭开），没有藏着的才指看得见的最近那个。
## 这里只给点号和步数；方位由界面按图上的位置写（数据层不知道点画在哪儿，见 [MapNode]）
class_name SpecialtyRoute
extends RefCounted

const RESOURCE := &"resource"


## 这个点（随机点按揭过的算）是不是 [param kind]
static func is_kind(node: MapNode, kind: StringName) -> bool:
	if kind == RESOURCE:
		return ResourceNodes.is_resource(node)
	return node != null and NodeEvents.effective_type(node) == kind


## 出征前：这张图上有没有得找（看得见的，或者有随机点）。没有预览 = 不拦，开局时再看
static func may_have(graph: MapGraph, kind: StringName) -> bool:
	return graph == null or graph.node_ids().any(func(id: int) -> bool: return is_kind(graph.get_node(id), kind))


## 从脚下找最近的一个（只看不揭）。返回 `{"kind", "from", "to", "steps", "hidden"}`；没有 = 空。[param skip] = 不算的点
static func find(run: RunState, kind: StringName, skip: Array = []) -> Dictionary:
	if run == null or run.map == null or run.travel == null:
		return {}
	var from := run.travel.current_id
	var dist := MapNavigator.distance_map(run.map, from)
	var best := {}
	var ids: Array = dist.keys()
	ids.sort()
	for id: int in ids:
		if id == from or skip.has(id):
			continue
		var node := run.map.get_node(id)
		if node.is_visited():
			continue
		var hidden := node.type == &"random" and String(node.content.get("resolved_type", "")) == ""
		var hit := run.events != null and run.events.peek_random(node) == kind if hidden else is_kind(node, kind)
		if not hit:
			continue
		var steps := int(dist[id])
		if best.is_empty() or (hidden and not best["hidden"]) or (hidden == best["hidden"] and steps < int(best["steps"])):
			best = {"kind": String(kind), "from": from, "to": id, "steps": steps, "hidden": hidden}
	return best


## 真的指出来：藏在随机点里的当场揭开，记进 [member SpecialtyModule.hints]
static func point(m: SpecialtyModule, hint: Dictionary) -> void:
	if hint.is_empty():
		return
	if bool(hint.get("hidden", false)):
		m.run().events.reveal(m.run().map.get_node(int(hint["to"])))
	hint.erase("hidden")
	m.add_hint(hint)
