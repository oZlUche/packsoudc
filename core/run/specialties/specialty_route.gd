## FACTION-01：「最近的某类点在哪边」—— 勘探员、随行救护、巡礼共用。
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


## 指过的路里还没走到的，步数和起点改成从脚下算。去过的、踩着的、走不到的去掉
static func still_ahead(run: RunState, hints: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if run == null or run.map == null or run.travel == null:
		return out
	var from := run.travel.current_id
	var dist := MapNavigator.distance_map(run.map, from)
	for h in hints:
		var to := int(h["to"])
		if to != from and dist.has(to) and not run.map.get_node(to).is_visited():
			out.append(h.merged({"from": from, "steps": int(dist[to])}, true))
	return out


## 这条路指的是什么：「休息点」「石甲蟹的踪迹」
static func name_of(hint: Dictionary) -> String:
	var kind := UiText.t("spec.kind_%s" % hint["kind"])
	var def := ContentPaths.load_asset("enemies", String(hint["enemy"])) as EnemyDef if hint.has("enemy") else null
	return kind % Names.of(def) if def != null else kind


## 追迹者标在地图上的点：点 id → 一句（去过的不标）
static func marks(m: SpecialtyModule) -> Dictionary:
	var out := {}
	if m == null or m.paused or m.run() == null or m.run().map == null:
		return out
	for h in m.hints:
		var id := int(h.get("to", -1))
		if h.has("enemy") and m.run().map.has_node(id) and not m.run().map.get_node(id).is_visited():
			out[id] = name_of(h)
	return out
