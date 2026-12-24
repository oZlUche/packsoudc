## FACTION-04 沿途补绘（地图协会 75 声望，[AtlasPerks]）：一局里头一回走过两种不同的普通地点后，可以问一次路：
## 去最近还开着的撤离点，路上有未知点就揭开最近的一个是什么；没有就报步数。只看类别，不揭敌人和战利品。进度跟存档走（`modules.road_sketch`）
class_name RoadSketchModule
extends RunModule

const ID := &"road_sketch"
const NEED := 2
## 算「普通地点」的几类
const PLAIN: Array[StringName] = [&"battle", &"search", &"event", &"rest", &"shop", &"chest"]

## 走过几种了、问过了
signal updated()

var kinds: Array[String] = []
var asked := false


static func of(run: RunState) -> RoadSketchModule:
	return run.module(ID) as RoadSketchModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if run.travel != null and not run.travel.moved.is_connected(_on_moved):
		run.travel.moved.connect(_on_moved)


func _on_moved(intent: MoveIntent, first: bool) -> void:
	if first and not paused and _run.map != null and _run.map.has_node(intent.to_id):
		note(_run.map.get_node(intent.to_id))


## 走到了 [param node]：新的一种就记下
func note(node: MapNode) -> void:
	var kind := &"resource" if ResourceNodes.is_resource(node) else NodeEvents.effective_type(node)
	if kinds.size() >= NEED or not (kind == &"resource" or PLAIN.has(kind)) or kinds.has(String(kind)):
		return
	kinds.append(String(kind))
	updated.emit()


## 现在问不了的原因（空 = 能问）
func why_not() -> String:
	if kinds.size() < NEED:
		return UiText.t("sketch.locked")
	return UiText.t("sketch.no_exit") if _exit().is_empty() else ""


## 问一次。返回说给玩家的一句；问不了返回空串
func ask() -> String:
	if paused or asked or why_not() != "":
		return ""
	var goal := _exit()
	asked = true
	var hidden := unknown_between(_run, _run.travel.current_id, int(goal["id"]))
	var said := UiText.t("sketch.steps") % int(goal["steps"])
	if hidden != null:
		_run.events.reveal(hidden)
		said = UiText.t("sketch.found") % NodeText.label_of(NodeEvents.effective_type(hidden))
	updated.emit()
	return said


func _exit() -> Dictionary:
	return nearest_exit(_run, _run.travel.current_id) if _run != null and _run.travel != null else {}


## 从 [param from] 走，最近还开着的撤离点 {"id", "steps"}；没有 = 空
static func nearest_exit(run: RunState, from: int) -> Dictionary:
	if run == null or run.map == null:
		return {}
	var dist := MapNavigator.distance_map(run.map, from)
	var best := {}
	for id_ in run.map.node_ids():
		var node := run.map.get_node(id_)
		if not dist.has(id_) or id_ == from or NodeEvents.effective_type(node) != &"extract" or run.hooks.extract_closed(node):
			continue
		if best.is_empty() or int(dist[id_]) < int(best["steps"]):
			best = {"id": id_, "steps": int(dist[id_])}
	return best


## 在 [param from] 去 [param goal] 的最短路上、还没揭开的随机点里离 [param from] 最近的
static func unknown_between(run: RunState, from: int, goal: int) -> MapNode:
	var here := MapNavigator.distance_map(run.map, from)
	var there := MapNavigator.distance_map(run.map, goal)
	var best: MapNode = null
	for id_ in run.map.node_ids():
		var node := run.map.get_node(id_)
		if not JointServices.is_unknown(node) or node.is_visited():
			continue
		if not here.has(id_) or not there.has(id_) or int(here[id_]) + int(there[id_]) != int(here[goal]):
			continue
		if best == null or int(here[id_]) < int(here[best.id]):
			best = node
	return best


func to_dict() -> Dictionary:
	return {"kinds": kinds.duplicate(), "asked": asked}


func restore(d: Dictionary) -> void:
	kinds.assign((d.get("kinds", []) as Array).map(func(k: Variant) -> String: return String(k)))
	asked = bool(d.get("asked", false))


func dispose() -> void:
	if _run != null and _run.travel != null and _run.travel.moved.is_connected(_on_moved):
		_run.travel.moved.disconnect(_on_moved)
	super()
