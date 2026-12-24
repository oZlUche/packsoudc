## CHAIN-01 连环事件：前一段选完，后一段标在地图上（docs/plans/2026-12-24-letters-and-donkey.md 第二节）。
##
## 哪一段接哪一段写在事件数据里（后果 [MarkNextEvent]），这里只管标在哪、什么时候撤。一局同时只标一段，记在 [member RunState.event_chain]：
## {"node": 点号, "event": 事件 id, "label": 地图上写的字, "labels": 别的语言, "need": 身上得带着其中一件（空 = 不限，CHAIN-02）}。
## 标记不动那个点原来的内容，走上去那一刻才换成后一段事件；走不到了、被侵蚀盖住了、那个点已经用掉了，就悄悄撤掉。
class_name EventChain
extends RefCounted

## 开局掷一次，掷中就顶掉一则普通事件，放上头一段
const STARTS: Array[StringName] = [&"event_donkey_rope"]
const CHANCE := 0.2
const CHAPTERS: Array[StringName] = [&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine", &"frozen_ford", &"tangled_wood"]
const WITHIN := 3
## 后一段能占哪些点，前面的优先
const SPOTS: Array[StringName] = [&"event", &"random", &"search"]


## 新开的一局：掷中就放头一段。返回放在哪个点，没放返回 -1。写进节点内容，跟着地图存档，读档不重抽
static func place(run: RunState) -> int:
	if run == null or run.map == null or run.chapter == null or run.node_rules == null or not CHAPTERS.has(run.chapter.id):
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("event_chain:%s:%d" % [run.chapter.id, run.run_seed])
	if rng.randf() >= CHANCE or not run.event_chain.is_empty():     # 跨趟的那段已经订了标记（CHAIN-02），这一局不再起头
		return -1
	return put(run, &"", rng)


## 把头一段放进一则普通事件的点（离它 [constant WITHIN] 步内还得有地方接后一段）；[param event] 空 = 从 [constant STARTS] 里抽。没地方放返回 -1
static func put(run: RunState, event: StringName, rng: RandomNumberGenerator) -> int:
	if run == null or run.map == null or run.node_rules == null:
		return -1
	var spots: Array[int] = []
	for id in run.map.node_ids():
		if _plain_event(run, run.map.get_node(id)) and not _open_from(run, id, WITHIN).is_empty():
			spots.append(id)
	if spots.is_empty():
		return -1
	var at := spots[rng.randi_range(0, spots.size() - 1)]
	run.map.get_node(at).content["event"] = String(event if event != &"" else STARTS[rng.randi_range(0, STARTS.size() - 1)])
	return at


## 还是一则普通事件（不是成组的、不是别处特地放的）
static func _plain_event(run: RunState, node: MapNode) -> bool:
	var table: Dictionary = run.node_rules.events_by_type.get("event", {})
	return node.type == &"event" and not node.is_visited() and not node.content.has("event_group") and table.has(String(node.content.get("event", "")))


## 能不能在这个点上再加一段：没走过、没被别的特殊点占着
static func free_spot(run: RunState, node: MapNode) -> bool:
	if node.is_visited() or not SPOTS.has(node.type) or run.map.entry_ids.has(node.id) or run.map.goal_ids.has(node.id) or _eroded(run, node):
		return false
	var comm := CommissionModule.of(run)
	if comm != null and not comm.tracks.at(node.id).is_empty():
		return false     # 委托标着的点让给委托
	if String(node.content.get("resolved_type", "")) != "" or node.content.has("caravan_until"):
		return false
	return node.type != &"event" or _plain_event(run, node)


static func _eroded(run: RunState, node: MapNode) -> bool:
	return run.travel != null and run.travel.erosion != null and run.travel.erosion.is_eroded(node)


## 从 [param from] 走 [param steps] 步之内到得了的点（id → 步数）；不从首领和撤离点里穿过去
static func _reach(run: RunState, from: int, steps: int = 1 << 30) -> Dictionary:
	var inside := {}
	for id in run.map.node_ids():
		if id == from or not run.map.get_node(id).type in [&"core", &"extract"]:
			inside[id] = true
	return run.map.spread({from: 0}, [from] as Array[int], inside, steps)


static func _open_from(run: RunState, from: int, within: int) -> Array[int]:
	var out: Array[int] = []
	var near := _reach(run, from, within)
	for id: int in near:
		if id != from and free_spot(run, run.map.get_node(id)):
			out.append(id)
	out.sort()
	return out


## 后一段标在哪：同一类里随机，类别按 [constant SPOTS] 的先后；能再往下接的点优先。没有合适的返回 -1
static func spot(run: RunState, event: StringName, within: int) -> int:
	if run == null or run.map == null or run.travel == null or not run.map.has_node(run.travel.current_id):
		return -1
	var from := run.travel.current_id
	var open := _open_from(run, from, within)
	var onward := open.filter(func(id: int) -> bool: return _open_from(run, id, within).any(func(n: int) -> bool: return n != from))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("event_chain:%d:%d:%s" % [run.run_seed, from, event])
	for pool: Array in [onward, open]:
		for type in SPOTS:
			var same := pool.filter(func(id: int) -> bool: return run.map.get_node(id).type == type)
			if not same.is_empty():
				return same[rng.randi_range(0, same.size() - 1)]
	return -1


static func can_mark(run: RunState, event: StringName, within: int) -> bool:
	return spot(run, event, within) >= 0


static func mark(run: RunState, event: StringName, within: int, label: String, labels: Dictionary) -> bool:
	var at := spot(run, event, within)
	if at < 0 or event == &"":
		return false
	run.event_chain = {"node": at, "event": String(event), "label": label, "labels": labels.duplicate()}
	return true


## 出生点还没挑：先订下，挑好了由 [method settle] 标上（CHAIN-02）
static func reserve(run: RunState, event: StringName, within: int, label: String, labels: Dictionary, need: Array) -> void:
	run.event_chain = {"node": -1, "event": String(event), "within": within, "label": label, "labels": labels.duplicate(), "need": need.map(func(id: StringName) -> String: return String(id))}


## 站上出生点了：订下的那段标到地图上；没有合适的点就算了
static func settle(run: RunState) -> void:
	if not run.event_chain.has("within"):
		return
	run.event_chain["node"] = spot(run, StringName(String(run.event_chain["event"])), int(run.event_chain["within"]))
	run.event_chain.erase("within")
	sync(run)


## 背包里带着其中一件
static func carries(run: RunState, ids: Array) -> bool:
	return run.board != null and run.board.items().any(func(i: ItemInstance) -> bool: return ids.any(func(id: Variant) -> bool: return i.def.id == StringName(String(id))))


static func _has_needed(run: RunState) -> bool:
	var need: Array = run.event_chain.get("need", [])
	return need.is_empty() or carries(run, need)


## 标着的那段还去得成吗
static func live(run: RunState) -> bool:
	if run == null or run.event_chain.is_empty() or run.map == null or run.travel == null:
		return false
	var at := int(run.event_chain.get("node", -1))
	if not run.map.has_node(at) or not run.map.has_node(run.travel.current_id):
		return false
	var node := run.map.get_node(at)
	return _has_needed(run) and not node.is_visited() and not _eroded(run, node) and _reach(run, run.travel.current_id).has(at)


## 去不成了就撤掉（动身之前、走完一步各看一次）
static func sync(run: RunState) -> void:
	if not run.event_chain.is_empty() and not live(run):
		run.event_chain = {}


## 头一回走上标着的点：这个点从此是后一段事件（在这个点自己的事开始之前）
static func on_arrived(run: RunState, id: int, first: bool) -> void:
	if not first or int(run.event_chain.get("node", -1)) != id:
		return
	if not _has_needed(run):
		run.event_chain = {}
		return
	var node := run.map.get_node(id)
	node.content["event"] = String(BorrowedUmbrella.version(run, StringName(String(run.event_chain["event"]))))     # CHAIN-03：看手里有什么
	if node.type != &"event":
		node.content.erase(NodeEvents.PEEKED)
		node.content["resolved_type"] = "event"
	run.event_chain = {}


## 地图上写的字：{点号: 字}
static func marks(run: RunState) -> Dictionary:
	return {int(run.event_chain["node"]): Names.pick(run.event_chain.get("labels", {}), String(run.event_chain.get("label", "")))} if live(run) else {}


static func from_save(raw: Variant) -> Dictionary:
	if not raw is Dictionary or String((raw as Dictionary).get("event", "")) == "":
		return {}
	var d := raw as Dictionary
	var out := {"node": int(d.get("node", -1)), "event": String(d["event"]), "label": String(d.get("label", "")),
		"labels": (d.get("labels", {}) as Dictionary).duplicate() if d.get("labels", {}) is Dictionary else {}}
	if d.get("need", null) is Array:
		out["need"] = (d["need"] as Array).duplicate()
	if d.has("within"):
		out["within"] = int(d["within"])
	return out
