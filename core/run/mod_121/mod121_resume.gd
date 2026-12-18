## MOD-121：搜索遇敌中断与收获续接（候选，不改宿主）。
##
## 原流程：会话（[SearchSession]）不进存档 —— 读档时收获进待拾取（审查 B1）、遭遇记在待处理事件里，
## 读回来再选「再搜」就从 0 开一个新会话，打赢遇敌那一场也接不回原会话。
## 这里把开着的会话记成一份快照（已搜次数、已揭收获和 UID、待处理遭遇、两条随机数的位置），
## 读档后按原待处理事件把会话接回去：走原 [method NodeEvents._open_search]（不搜）建会话，
## 再把状态写回去。不重搜、不追抽；遇敌那一场照旧等玩家在原事件里选「迎战」，这里不替玩家开打。
## 宝箱会话（kind = chest，MOD-123）与发掘（detached）不归本卡，快照为空，走原流程。
class_name Mod121Resume
extends RefCounted

const VER := 1

const WHY_OFF := "off:search"
const WHY_INVALID := "off:invalid"
const WHY_NONE := "none"
const WHY_BAD := "bad_snapshot"
const WHY_BUSY := "busy"
const WHY_NODE := "no_node"
const WHY_CLOSED := "closed"
const WHY_STALE := "stale"
const WHY_DUP := "dup"
const WHY_OPEN := "open_failed"
const WHY_CHECK := "check"


## 开关：只看 MOD-06 的 map.search；非布尔只停本项（关掉续接，走原流程）。没给开关表 = 宿主默认开
static func gate(cfg: Mod06Config) -> Dictionary:
	if cfg == null:
		return {"on": true, "why": ""}
	var q := cfg.query(Mod06Keys.SEARCH)
	if bool(q.get("invalid", false)):
		return {"on": false, "why": WHY_INVALID}
	if not cfg.on(Mod06Keys.SEARCH):
		return {"on": false, "why": WHY_OFF}
	return {"on": true, "why": ""}


## 开着的会话的快照；没有会话 / 宝箱会话返回空字典
static func capture(events: NodeEvents) -> Dictionary:
	var s: SearchSession = events.current_search if events != null else null
	if s == null or s.node == null or s.detached or s.kind != SearchSession.KIND_SEARCH:
		return {}     # 宝箱（MOD-123）、发掘不归本卡
	var found: Array = []
	for id in s.found:
		found.append(String(id))
	var snap := {
		"ver": VER,
		"node": s.node.id,
		"kind": String(s.kind),
		"searches": s.searches_done,
		"max": s.max_total(),
		"found": found,
		"uids": uids_of(s.haul()),
		"haul": s.haul().to_dict() if s.haul() != null else {},
		"encounter": s.encounter.duplicate(true),
		"active": s.active,
		"rng": str(s.rng.state),
		"bless": String(s.node.content.get(NodeEvents.BLESS_RNG_KEY, "")) if s.keep_rng else "",
		"pending": pending_shape(events),
	}
	snap["stamp"] = stamp(snap)
	return snap


## 快照的指纹：除 stamp 自己以外全部字段（JSON 往返后整数变浮点，先归一）
static func stamp(snap: Dictionary) -> String:
	var copy := {}
	for k in snap.keys():
		if String(k) != "stamp":
			copy[String(k)] = _norm(snap[k])
	return str(hash(JSON.stringify(copy, "", true)))


static func _norm(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)) and absf(v) < 1e15:
		return int(v)
	if v is Dictionary:
		var d := {}
		for k in (v as Dictionary).keys():
			d[String(k)] = _norm(v[k])
		return d
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_norm(x))
		return a
	return v


## 收获箱里的 UID（升序）
static func uids_of(box: GridInventory) -> Array:
	var out: Array = []
	if box == null:
		return out
	for inst in box.items():
		out.append((inst as ItemInstance).uid)
	out.sort()
	return out


## 原待处理的样子：哪个事件、是不是「再搜 / 走」或「遇敌」那一屏、有没有等着开打的搜索遭遇
static func pending_shape(events: NodeEvents) -> Dictionary:
	if events == null:
		return {}
	return {
		"event": String(events.pending.get("event", "")),
		"node": int(events.pending.get("node", -1)),
		"stage": bool(events.pending.get("search_stage", false)),
		"met": bool(events.pending.get("search_encounter", false)),
		"battle": String(events.pending_battle.get("kind", "")) if not events.pending_battle.is_empty() else "",
		"battle_node": int(events.pending_battle.get("node", -1)) if not events.pending_battle.is_empty() else -1,
	}


static func _valid(snap: Dictionary) -> bool:
	for k in ["ver", "node", "searches", "found", "uids", "haul", "encounter", "active", "rng", "pending", "stamp"]:
		if not snap.has(k):
			return false
	if int(snap["ver"]) != VER or not String(snap["rng"]).is_valid_int():
		return false
	if not (snap["haul"] is Dictionary) or not (snap["encounter"] is Dictionary) or not (snap["pending"] is Dictionary):
		return false
	return String(snap["stamp"]) == stamp(snap)


## 读档后把会话接回去。[param rehome] 同 [method RunState.rehome]（收获箱里认不出的物件放回原处用）。
## 返回 {ok, why, session}；why 为 dup 表示已经接回过（同一回调两次），什么都不动
static func restore(events: NodeEvents, snap: Dictionary, cfg: Mod06Config, items: ItemDatabase, rehome: Callable = Callable()) -> Dictionary:
	var g := gate(cfg)
	if not bool(g["on"]):
		return {"ok": false, "why": String(g["why"])}
	if snap.is_empty():
		return {"ok": false, "why": WHY_NONE}
	if events == null or items == null or not _valid(snap):
		return {"ok": false, "why": WHY_BAD}
	var node: MapNode = events.graph.get_node(int(snap["node"])) if events.graph != null else null
	if node == null:
		return {"ok": false, "why": WHY_NODE}
	var cur := events.current_search
	if cur != null:
		if cur.node == node and cur.searches_done == int(snap["searches"]) and str(cur.rng.state) == String(snap["rng"]) \
				and uids_of(cur.haul()) == _ints(snap["uids"]):
			return {"ok": true, "why": WHY_DUP, "session": cur}
		return {"ok": false, "why": WHY_BUSY}
	if node.is_visited():
		return {"ok": false, "why": WHY_CLOSED}
	if int(node.content.get("searches", 0)) != int(snap["searches"]):
		return {"ok": false, "why": WHY_STALE}
	if _norm(pending_shape(events)) != _norm(snap["pending"]):
		return {"ok": false, "why": WHY_STALE}
	# 随机位置：原 P04-5 A3 的接续路（节点内容里记状态、开会话时接上），两条流都接
	node.content[SearchSession.RNG_KEY] = String(snap["rng"])
	if String(snap.get("bless", "")) != "":
		node.content[NodeEvents.BLESS_RNG_KEY] = String(snap["bless"])
	var keep := events.resume_search_rng
	events.resume_search_rng = true
	events._open_search(node, false)
	events.resume_search_rng = keep
	var s := events.current_search
	if s == null or s.node != node:
		return {"ok": false, "why": WHY_OPEN}
	var lost: Array = []
	var box := GridInventory.from_dict(snap["haul"], items, Vector2i.ZERO, lost)
	for inst in lost:
		if rehome.is_valid():
			rehome.call(inst, box, "search_haul")
	s.haul_box = box
	s.haul_changed.emit(box)
	s.searches_done = int(snap["searches"])
	var found: Array[StringName] = []
	for id in snap["found"]:
		found.append(StringName(String(id)))
	s.found = found
	s.encounter = (snap["encounter"] as Dictionary).duplicate(true)
	s.active = bool(snap["active"])
	if str(s.rng.state) != String(snap["rng"]) or uids_of(s.haul()) != _ints(snap["uids"]) or s.searches_done != int(snap["searches"]):
		return {"ok": false, "why": WHY_CHECK, "session": s}
	return {"ok": true, "why": "", "session": s}


static func _ints(a: Variant) -> Array:
	var out: Array = []
	if a is Array:
		for x in a:
			out.append(int(x))
	out.sort()
	return out
