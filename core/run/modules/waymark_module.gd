## TECH-LAB-01【路标拓印】：站在岔路上，给一条走过的路留标记；再走回这个岔路口，写出离开以后那条路上哪些点变了。
## Ⅱ级同时留两处，Ⅲ级一局一次，用掉两处标记，比较从脚下沿哪条路回到标记的岔口更省。
##
## 只看玩家在地图上看得见的样子（[method look]），看不清的一律「不清楚」；不掷随机、不改地图。进度跟存档走（`modules.waymark`）
class_name WaymarkModule
extends RunModule

const ID := &"waymark"
const TECH := &"waymark"
## 几个方向起算岔路
const FORK := 3

## 标了、抹了、比过了
signal updated()
## 回到标记的岔口：哪一处、变了的点（[method changes]）
signal returned(mark: Dictionary, rows: Array[Dictionary])

var level := 1
## 先标的在前：{"fork": 岔口, "to": 路上第一个点, "route": [路上的点], "seen": {点号: [method look]}}
var marks: Array[Dictionary] = []
var compared := false


static func of(run: RunState) -> WaymarkModule:
	return run.module(ID) as WaymarkModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if not run.modules_saved.has(String(ID)):
		level = clampi(int(run.module_input(ID).get("level", 1)), 1, 3)
	if run.travel != null and not run.travel.moved.is_connected(_on_moved):
		run.travel.moved.connect(_on_moved)


func _on_moved(_intent: MoveIntent, _first: bool) -> void:
	if paused:
		return
	for m in marks:
		if int(m["fork"]) == _run.travel.current_id:
			var rows := changes(m)
			m["seen"] = _look_all(m["route"])     # 下次离开从现在算起
			returned.emit(m, rows)
	updated.emit()


func room() -> int:
	return 1 if level < 2 else 2


## 站在岔路上时能标的几条路（路上第一个点）：走过的才算
func choices() -> Array[int]:
	var out: Array[int] = []
	if paused or _run == null or _run.travel == null or _run.travel.is_holding():
		return out
	var here := _run.travel.current_id
	var next := MapNavigator.available_moves(_run.map, here)
	if next.size() < FORK:
		return out
	for to in next:
		if _run.travel.arrivals.has(to):
			out.append(to)
	return out


## 从岔口 [param fork] 往 [param to]，沿走过的点一直到下一个岔口、尽头或者没走过的地方
func route_of(fork: int, to: int) -> Array[int]:
	var out: Array[int] = [to]
	var prev := fork
	var at := to
	while true:
		var next := MapNavigator.available_moves(_run.map, at)
		next.erase(prev)
		if next.size() != 1 or not _run.travel.arrivals.has(next[0]) or next[0] == fork or out.has(next[0]):
			return out
		prev = at
		at = next[0]
		out.append(at)
	return out


func has_mark(fork: int, to: int) -> bool:
	return marks.any(func(m: Dictionary) -> bool: return int(m["fork"]) == fork and int(m["to"]) == to)


## 标上 / 抹掉脚下岔口的这一条；标满了换掉最早的那处
func toggle(to: int) -> bool:
	if not choices().has(to):
		return false
	var here := _run.travel.current_id
	if has_mark(here, to):
		marks = marks.filter(func(m: Dictionary) -> bool: return int(m["fork"]) != here or int(m["to"]) != to)
	else:
		while marks.size() >= room():
			marks.pop_front()
		var route := route_of(here, to)
		marks.append({"fork": here, "to": to, "route": route, "seen": _look_all(route)})
	updated.emit()
	return true


func _look_all(route: Array) -> Dictionary:
	var out := {}
	for id_: int in route:
		out[str(id_)] = look(_run, id_)
	return out


## 地图上看得见的样子。看不清是什么、不知道里面是谁 = 空
static func look(run: RunState, id_: int) -> Dictionary:
	var node := run.map.get_node(id_)
	if node == null or not NodeText.LABELS.has(NodeEvents.shown_type(node)) or NodeEvents.shown_type(node) == &"random" or NodeTooltip.hides_enemy(run, node):
		return {}
	var field := run.travel.erosion if run.travel != null else null
	return {"type": String(NodeEvents.shown_type(node)), "used": node.is_visited(), "eroded": field != null and field.is_eroded(node),
		"closed": NodeEvents.effective_type(node) == &"extract" and run.hooks.extract_closed(node)}


## 留标记以后变了的点：[{"node", "what"（type / used / eroded / closed / unknown）, "type"（现在是什么）}]，按路上的先后
func changes(mark: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in mark["route"]:
		var id_ := int(raw)
		var was: Dictionary = (mark["seen"] as Dictionary).get(str(id_), {})
		var now := look(_run, id_)
		if was.is_empty() or now.is_empty():
			out.append({"node": id_, "what": "unknown", "type": String(now.get("type", was.get("type", "")))})
			continue
		for what in ["type", "eroded", "closed", "used"]:
			if was[what] != now[what]:
				out.append({"node": id_, "what": what, "type": now["type"]})
	return out


## 写给玩家的几行；没变 = 「没有变化」
static func text_of(rows: Array[Dictionary]) -> String:
	if rows.is_empty():
		return UiText.t("waymark.same")
	var parts: Array[String] = []
	for r in rows:
		var name_ := NodeText.label_of(StringName(String(r["type"])))
		parts.append(UiText.t("waymark.is_" + String(r["what"])) % name_)
	return UiText.t("tip.list_sep").join(parts)


## 从脚下只走到过的点、经过标记那条路回到它的岔口；走不通 = 空
func way_back(mark: Dictionary) -> Array[int]:
	var here := _run.travel.current_id
	var fork := int(mark["fork"])
	var to := int(mark["to"])
	var none: Array[int] = []
	if here == fork or MapNavigator.resolve_step(_run.map, to, fork) == null:
		return none
	var prev := {here: here}
	var queue: Array[int] = [here]
	while not queue.is_empty() and not prev.has(to):
		var near: int = queue.pop_front()
		for nb in MapNavigator.available_moves(_run.map, near):
			if nb != fork and not prev.has(nb) and _run.travel.arrivals.has(nb):
				prev[nb] = near
				queue.append(nb)
	if not prev.has(to):
		return none
	var out: Array[int] = [fork]
	var at := to
	while at != here:
		out.push_front(at)
		at = int(prev[at])
	return out


## 两条回程各要付什么：[{"mark", "steps", "actions", "vitality", "money", "sure"（没有说不准的代价）}]；走不通的那条是空字典
func ways() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in marks:
		var p := ActionPreview.of(_run, way_back(m))
		out.append({} if p.is_empty() else {"mark": m, "steps": int(p[ActionPreview.STEPS]), "countdown": int(p[ActionPreview.COUNTDOWN]),
			"actions": int(p[ActionPreview.ACTIONS]), "vitality": int(p[ActionPreview.VITALITY]), "money": int(p[ActionPreview.MONEY]),
			"sure": int(p[ActionPreview.VITALITY_MAYBE]) == 0 and int(p[ActionPreview.MONEY_MAYBE]) == 0
				and int(p[ActionPreview.ITEM_LAYER]) != 1 and int(p[ActionPreview.ITEM_LOSS]) != 1})
	return out


## 现在比不了的原因（空 = 能比）
func why_not_compare() -> String:
	if level < 3 or compared or paused:
		return UiText.t("waymark.used")
	if marks.size() < 2:
		return UiText.t("waymark.need_two")
	if ways().any(func(w: Dictionary) -> bool: return w.is_empty()):
		return UiText.t("waymark.no_way")
	return ""


## 比一次，用掉两处标记。返回 {"ways", "better"（0 / 1；-1 = 一样，-2 = 各有贵的、说不准）}；比不了 = 空
func compare() -> Dictionary:
	if why_not_compare() != "":
		return {}
	var two := ways()
	compared = true
	marks.clear()
	updated.emit()
	return {"ways": two, "better": cheaper(two[0], two[1])}


## 行动点、体力、钱样样不多、至少一样更少才算更省
static func cheaper(a: Dictionary, b: Dictionary) -> int:
	var less := false
	var more := false
	for key in ["actions", "vitality", "money"]:
		less = less or int(a[key]) < int(b[key])
		more = more or int(a[key]) > int(b[key])
	if not bool(a["sure"]) or not bool(b["sure"]) or less and more:
		return -2
	return 0 if less else 1 if more else -1


## 地图上标记的岔口下面写的字
func tags() -> Dictionary:
	var out := {}
	if not paused:
		for m in marks:
			out[int(m["fork"])] = UiText.t("waymark.tag")
	return out


func to_dict() -> Dictionary:
	return {"level": level, "marks": marks.duplicate(true), "compared": compared}


func restore(d: Dictionary) -> void:
	level = clampi(int(d.get("level", 1)), 1, 3)
	compared = bool(d.get("compared", false))
	marks.clear()
	for m in d.get("marks", []):
		var route: Array[int] = []
		route.assign((m["route"] as Array).map(func(v: Variant) -> int: return int(v)))
		marks.append({"fork": int(m["fork"]), "to": int(m["to"]), "route": route, "seen": (m["seen"] as Dictionary).duplicate(true)})


func dispose() -> void:
	if _run != null and _run.travel != null and _run.travel.moved.is_connected(_on_moved):
		_run.travel.moved.disconnect(_on_moved)
	super()
