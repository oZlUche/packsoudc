## MOD-123：普通与精英宝箱的开箱交接（候选，不改宿主）。
##
## 预查只读（[method ChestPlacer.waiting] 等，不掷随机数、不写点）；开箱走原 [method NodeEvents.open_chest] 一次；
## 普通箱归 MOD-06 的 map.chest、精英遗留箱归 map.elite_chest，互不牵连，也不看 map.search（关普通搜索不误禁独立箱）。
## 宝箱表（[ChestRules]）缺了明确拒绝，不落回默认表；开箱时若规则副本上没有表（MOD-06 关普通箱会把表拿掉），
## 用宿主给的本章原表垫一次，开完换回。已开的箱把第一次生成的收获快照下来，读档按快照接回原会话，不重开、不补抽。
## 战斗奖励、搜寻池一概不动。
class_name Mod123Chest
extends RefCounted

const VER := 1
const NORMAL := "normal"
const ELITE := "elite"

const WHY_OFF_NORMAL := "off:chest"
const WHY_OFF_ELITE := "off:elite_chest"
const WHY_INVALID := "off:invalid"
const WHY_NODE := "no_node"
const WHY_NOT_CHEST := "not_chest"
const WHY_OPENED := "opened"
const WHY_NOT_WAITING := "not_waiting"
const WHY_BUSY := "busy"
const WHY_NO_SEARCH := "no_search_rules"
const WHY_NO_TABLE := "no_table"
const WHY_NO_PRIZE := "no_prize"
const WHY_OVER := "over"
const WHY_STALE := "stale"
const WHY_REFUSED := "refused"
const WHY_CHECK := "check"
const WHY_NONE := "none"
const WHY_BAD := "bad_snapshot"
const WHY_DUP := "dup"


## 这个点上是哪种箱：精英遗留箱 / 普通箱 / 不是箱
static func kind_of(node: MapNode) -> String:
	if node == null:
		return ""
	if ChestPlacer.is_elite(node):
		return ELITE
	if NodeEvents.effective_type(node) == &"chest" or not ChestPlacer.chest_of(node).is_empty():
		return NORMAL
	return ""


## 开关：普通箱看 map.chest，精英箱看 map.elite_chest；非布尔只停本项
static func gate(cfg: Mod06Config, kind: String) -> Dictionary:
	if cfg == null:
		return {"on": true, "why": ""}
	var key := Mod06Keys.ELITE_CHEST if kind == ELITE else Mod06Keys.CHEST
	if bool(cfg.query(key).get("invalid", false)):
		return {"on": false, "why": WHY_INVALID}
	if not cfg.on(key):
		return {"on": false, "why": WHY_OFF_ELITE if kind == ELITE else WHY_OFF_NORMAL}
	return {"on": true, "why": ""}


## 用哪张宝箱表：规则副本上的优先，没有用宿主给的本章原表；都没有 = null（拒绝）
static func table_of(events: NodeEvents, table: ChestRules) -> ChestRules:
	if events != null and events.rules != null and events.rules.chest != null:
		return events.rules.chest
	return table


## 预查（只读）：箱的种类、档（没定的普通箱按原 roll_one 同一颗种子另起一份算，不写点）、件数范围、下限、必出件、
## 开锁时长、能不能开（why）；ticket 交给 [method open]
static func look(events: NodeEvents, node: MapNode, cfg: Mod06Config, table: ChestRules, items: ItemDatabase) -> Dictionary:
	var out := {"kind": kind_of(node), "why": "", "rarity": -1, "rarity_fixed": false, "range": [], "floor": 0,
		"prize": "", "bonus": "", "hold": 0.0, "opened": ChestPlacer.is_opened(node), "waiting": ChestPlacer.waiting(node)}
	out["why"] = _why(events, node, cfg, table, items, String(out["kind"]))
	var t := table_of(events, table)
	if node != null and String(out["kind"]) != "":
		var c := ChestPlacer.chest_of(node)
		if c.has("rarity"):
			out["rarity"] = ChestPlacer.rarity_of(node)
			out["rarity_fixed"] = true
		elif t != null:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("%d:chest" % node.content_seed)     # 同原 ChestPlacer.roll_one；另起一份，不写点
			out["rarity"] = t.roll_rarity(node.tier, node.danger, rng)
		if t != null and int(out["rarity"]) >= 0:
			var elite := String(out["kind"]) == ELITE
			var span := t.elite_random_items if elite else t.item_range(int(out["rarity"]))
			out["range"] = [span.x, maxi(span.x, span.y)]
			out["floor"] = 0 if elite else t.floor_of(int(out["rarity"]))
			out["hold"] = t.hold_time(int(out["rarity"]))
		out["prize"] = String(ChestPlacer.prize_of(node))
		out["bonus"] = String(ChestPlacer.bonus_of(node))
	out["ticket"] = {"node": node.id if node != null else -1, "kind": out["kind"], "rarity": out["rarity"],
		"prize": out["prize"], "bonus": out["bonus"], "opened": out["opened"]}
	return out


static func _why(events: NodeEvents, node: MapNode, cfg: Mod06Config, table: ChestRules, items: ItemDatabase, kind: String) -> String:
	if events == null or node == null:
		return WHY_NODE
	if kind == "":
		return WHY_NOT_CHEST
	var g := gate(cfg, kind)
	if not bool(g["on"]):
		return String(g["why"])
	if events.over:
		return WHY_OVER
	if ChestPlacer.is_opened(node):
		return WHY_OPENED
	if not ChestPlacer.waiting(node):
		return WHY_NOT_WAITING
	if events.current_search != null:
		return WHY_BUSY
	if events.rules == null or events.rules.search == null or items == null:
		return WHY_NO_SEARCH
	if table_of(events, table) == null:
		return WHY_NO_TABLE
	if kind == ELITE and items.get_def(ChestPlacer.prize_of(node)) == null and ChestPlacer.prize_of(node) != &"":
		return WHY_NO_PRIZE
	return ""


## 开箱：查过、凭据对上后调原 [method NodeEvents.open_chest] 一次，事后核箱标记、会话种类、件数、必出件。
## 返回 {ok, why, kind, rarity, n, uids, found, fixed}
static func open(events: NodeEvents, node: MapNode, ticket: Dictionary, cfg: Mod06Config, table: ChestRules, items: ItemDatabase) -> Dictionary:
	var lk := look(events, node, cfg, table, items)
	if String(lk["why"]) != "":
		return {"ok": false, "why": String(lk["why"])}
	if _key(ticket) != _key(lk["ticket"]):
		return {"ok": false, "why": WHY_STALE, "now": lk["ticket"]}
	var t := table_of(events, table)
	var swapped := false
	var keep := events.rules
	if events.rules.chest == null:
		var copy := events.rules.duplicate(false) as NodeRules
		copy.chest = t
		events.rules = copy
		swapped = true
	var ok := events.open_chest(node)
	if swapped:
		events.rules = keep
	if not ok:
		return {"ok": false, "why": WHY_REFUSED}
	var s := events.current_search
	var kind := String(lk["kind"])
	var fixed: Array = []
	if kind == ELITE:
		for id in [ChestPlacer.prize_of(node), ChestPlacer.bonus_of(node)]:
			if items.get_def(id) != null:
				fixed.append(String(id))
	var found: Array = []
	if s != null:
		for id in s.found:
			found.append(String(id))
	var out := {"ok": true, "why": "", "kind": kind, "rarity": ChestPlacer.rarity_of(node),
		"n": found.size(), "uids": uids_of(s.haul() if s != null else null), "found": found, "fixed": fixed}
	var bad := s == null or s.node != node or s.kind != SearchSession.KIND_CHEST or not ChestPlacer.is_opened(node)
	for id in fixed:
		bad = bad or not found.has(id)
	if not bad and kind == NORMAL:
		var r: Array = lk["range"]
		var extra := found.size()
		bad = r.size() == 2 and (extra < int(r[0]) or extra > int(r[1]))
	if bad:
		out["ok"] = false
		out["why"] = WHY_CHECK
	return out


static func uids_of(box: GridInventory) -> Array:
	var out: Array = []
	if box == null:
		return out
	for inst in box.items():
		out.append((inst as ItemInstance).uid)
	out.sort()
	return out


static func _key(t: Variant) -> String:
	return JSON.stringify(_norm(t), "", true)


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


## 开着的宝箱会话的快照（第一次生成的收获，原样）；不是宝箱会话返回空
static func capture(events: NodeEvents) -> Dictionary:
	var s: SearchSession = events.current_search if events != null else null
	if s == null or s.node == null or s.kind != SearchSession.KIND_CHEST:
		return {}
	var found: Array = []
	for id in s.found:
		found.append(String(id))
	var snap := {"ver": VER, "node": s.node.id, "kind": kind_of(s.node), "rarity": ChestPlacer.rarity_of(s.node),
		"searches": s.searches_done, "found": found, "uids": uids_of(s.haul()), "haul": s.haul().to_dict(),
		"active": s.active, "rng": str(s.rng.state), "closed": events.searches_closed,
		"board": [s.rules.haul_board.x, s.rules.haul_board.y] if s.rules != null else [6, 4]}
	snap["stamp"] = stamp(snap)
	return snap


static func stamp(snap: Dictionary) -> String:
	var copy := {}
	for k in snap.keys():
		if String(k) != "stamp":
			copy[String(k)] = _norm(snap[k])
	return str(hash(JSON.stringify(copy, "", true)))


static func _valid(snap: Dictionary) -> bool:
	for k in ["ver", "node", "kind", "searches", "found", "uids", "haul", "active", "rng", "closed", "board", "stamp"]:
		if not snap.has(k):
			return false
	if int(snap["ver"]) != VER or not (snap["haul"] is Dictionary) or not String(snap["rng"]).is_valid_int():
		return false
	return String(snap["stamp"]) == stamp(snap)


## 读档后把开过的宝箱会话接回去：点上箱已开、同种、总账没动过（会话存档时还开着）才接；
## 会话照原 open_chest 的样子（只搜一次、不遇敌）重建，收获箱用快照、不再搜。返回 {ok, why, session}
static func restore(events: NodeEvents, snap: Dictionary, items: ItemDatabase, rehome: Callable = Callable()) -> Dictionary:
	if snap.is_empty():
		return {"ok": false, "why": WHY_NONE}
	if events == null or items == null or not _valid(snap):
		return {"ok": false, "why": WHY_BAD}
	var node: MapNode = events.graph.get_node(int(snap["node"])) if events.graph != null else null
	if node == null:
		return {"ok": false, "why": WHY_NODE}
	var cur := events.current_search
	if cur != null:
		if cur.node == node and cur.kind == SearchSession.KIND_CHEST and uids_of(cur.haul()) == _ints(snap["uids"]):
			return {"ok": true, "why": WHY_DUP, "session": cur}
		return {"ok": false, "why": WHY_BUSY}
	if not ChestPlacer.is_opened(node) or kind_of(node) != String(snap["kind"]) or ChestPlacer.rarity_of(node) != int(snap["rarity"]):
		return {"ok": false, "why": WHY_STALE}
	if events.searches_closed != int(snap["closed"]) or events.rules == null or events.rules.search == null:
		return {"ok": false, "why": WHY_STALE}
	if String(snap["kind"]) == NORMAL and node.is_visited():
		return {"ok": false, "why": WHY_STALE}
	var sr := events.rules.search.duplicate() as SearchRules
	sr.max_searches = 1
	sr.encounter_curve = [0.0] as Array[float]
	sr.haul_board = Vector2i(int(snap["board"][0]), int(snap["board"][1]))
	var rng := RandomNumberGenerator.new()
	rng.state = String(snap["rng"]).to_int()
	var s := SearchSession.new(node, sr, items, rng, 0.0)
	s.kind = SearchSession.KIND_CHEST
	var lost: Array = []
	var box := GridInventory.from_dict(snap["haul"], items, Vector2i.ZERO, lost)
	for inst in lost:
		if rehome.is_valid():
			rehome.call(inst, box, "search_haul")
	s.haul_box = box
	s.searches_done = int(snap["searches"])
	var found: Array[StringName] = []
	for id in snap["found"]:
		found.append(StringName(String(id)))
	s.found = found
	s.active = bool(snap["active"])
	var wr: WeakRef = weakref(s)
	var ev: NodeEvents = events
	s.ended.connect(func(reason: StringName): ev._close_search(node, wr.get_ref() as SearchSession, reason))     # 同原 open_chest
	events.current_search = s
	if uids_of(s.haul()) != _ints(snap["uids"]) or s.can_search():
		return {"ok": false, "why": WHY_CHECK, "session": s}
	return {"ok": true, "why": "", "session": s}


static func _ints(a: Variant) -> Array:
	var out: Array = []
	if a is Array:
		for x in a:
			out.append(int(x))
	out.sort()
	return out
