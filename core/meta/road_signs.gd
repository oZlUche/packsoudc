## SIGN-01 立一块牌子（docs/plans/2026-12-24-road-signs.md）：一趟一次，在主图上清掉的普通点立一块 1×5 的牌子，拿木片拼一句；
## 下回再来同一张图（谁来都行），牌子站在差不多深的一个普通点旁边。
##
## - 局外的账在 [member MetaState.signs]：图 → 最多 [constant KEEP] 块 `{"tiles": [[木片, 从第几格起]…], "depth", "char", "day", "used": [褪色的木片], "reply"}`。
## - 这一局的在 `map.layout_meta` 的 [constant KEY]，跟着图存：`"up"` = 站着的那几块（`node` 哪个点、`read` 看过没有），
##   `"put"` = 这一局立的，`"free"` / `"shop"` = 「往前走」「别信他」正等着兑现。没立过牌子的图什么也不写、随机数也不动。
## - 褪色、新立的都等一局结束和结算一起记（[method after_run]），胜败都算：半路读档、丢了这一局的档，局外不会多也不会少
class_name RoadSigns
extends RefCounted

const KEY := "road_signs"
## 这一趟立过了（接着走下一张图也带着）
const SPENT := "road_sign_spent"
## 牌子那一行里：正走着「往前走」免的那一步（猎手拦在半路时跟着存档）
const GOING := "going"
const WIDTH := 5
const KEEP := 2
const CARE := "care"
const ONWARD := "onward"
const FOOD := "food"
const DOUBT := "doubt"
const REST := "rest"
const ME := "me"
const THANKS := "thanks"
## 木片 → 占几格
const TILES := {CARE: 1, ONWARD: 2, FOOD: 2, DOUBT: 2, REST: 3, ME: 1, THANKS: 1}
## 没有用处的，不褪色
const PLAIN: Array[String] = [ME, THANKS]
const FOOD_VITALITY := 1
const REASON := &"road_sign"

const WHY_DONE := "done"
const WHY_SPOT := "spot"
const WHY_WOOD := "wood"
const WHY_EMPTY := "empty"


#region 局外的账
static func of(meta: MetaState, chapter_id: StringName) -> Array:
	return meta.signs.get(String(chapter_id), []) if meta != null else []


## 摆得成一句：都认得、不重样、不出格、不叠
static func fits(tiles: Array) -> bool:
	var taken := {}
	var seen := {}
	for t: Variant in tiles:
		if not (t is Array and t.size() == 2 and TILES.has(String(t[0]))) or seen.has(String(t[0])):
			return false
		seen[String(t[0])] = true
		for i in int(TILES[String(t[0])]):
			var cell := int(t[1]) + i
			if cell < 0 or cell >= WIDTH or taken.has(cell):
				return false
			taken[cell] = true
	return true


## 照从左到右念的次序
static func in_order(tiles: Array) -> Array:
	var out := tiles.map(func(t: Array) -> Array: return [String(t[0]), int(t[1])])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return out


static func from_save(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for map_id in raw:
		var list: Array = []
		for r: Variant in raw[map_id] if raw[map_id] is Array else []:
			if list.size() < KEEP and r is Dictionary and r.get("tiles") is Array and not (r["tiles"] as Array).is_empty() and fits(r["tiles"]):
				list.append({"tiles": in_order(r["tiles"]), "depth": clampi(int(r.get("depth", 50)), 0, 100), "char": String(r.get("char", "")), "day": String(r.get("day", "")),
					"used": (r["used"] as Array).map(func(x: Variant) -> String: return String(x)) if r.get("used") is Array else [], "reply": String(r.get("reply", ""))})
		if not list.is_empty():
			out[String(map_id)] = list
	return out


## 一局结束，和结算同一次落盘：用过的褪色，新立的记上
static func after_run(meta: MetaState, run: RunState) -> void:
	if run != null and run.chapter != null:
		commit(meta, run.chapter.id, _book(run), String(run.character_id))


## 换图时第一张图的账要自己带着（LINK-01）
static func ledger(run: RunState) -> Dictionary:
	return _book(run).duplicate(true)


static func commit(meta: MetaState, chapter_id: StringName, book: Dictionary, who: String) -> void:
	if meta == null or book.is_empty():
		return
	var list: Array = of(meta, chapter_id).duplicate(true)
	for u: Dictionary in book.get("up", []):
		if int(u["i"]) < list.size():
			list[int(u["i"])]["used"] = (u["used"] as Array).duplicate()
			list[int(u["i"])]["reply"] = String(u["reply"])
	if book.has("put"):
		var row: Dictionary = (book["put"] as Dictionary).duplicate(true)
		var swap := int(row["swap"])
		row.erase("swap")
		row.erase("node")
		if list.size() < KEEP:
			list.append(row)
		else:
			list[clampi(swap, 0, KEEP - 1)] = row
	if not list.is_empty():
		meta.signs.merge(from_save({String(chapter_id): list}), true)     # 读回来的一局里整数是浮点，这里换回来
	for u: Dictionary in book.get("up", []):
		if u.get("met", false):
			var pair := pair_of(String(u["char"]), who)
			if not meta.sign_talks.has(pair):
				meta.sign_talks[pair] = false


## 两个角色的键，谁先谁后都一样
static func pair_of(a: String, b: String) -> String:
	return "%s+%s" % ([a, b] if a < b else [b, a])


## 营地里还没说的那一对；没有返回空串
static func talk_waiting(meta: MetaState) -> String:
	for pair: String in meta.sign_talks:
		if not meta.sign_talks[pair]:
			return pair
	return ""


static func talks_from_save(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for pair in raw:
			if String(pair).split("+").size() == 2:
				out[String(pair)] = raw[pair] == true
	return out
#endregion


#region 这一局
static func _book(run: RunState) -> Dictionary:
	return run.map.layout_meta.get(KEY, {}) if run != null and run.map != null else {}


## 只有主图；教学、演练、固定的图、小型区域不算
static func _counts(run: RunState) -> bool:
	return LinkedTrip.formal_map(run) and not SideAreas.is_side(run.chapter)


## 新开的一局：以前立的各挑一个差不多深的普通点站着
static func place(run: RunState, meta: MetaState) -> void:
	if run == null or run.map == null or run.travel == null or run.events == null or not _counts(run):
		return
	var list := of(meta, run.chapter.id)
	if list.is_empty():
		return
	var depths := EnemyPlacer.depths_of(run.map)
	var from: Array[int] = run.map.entry_ids.duplicate()
	if run.map.has_node(run.travel.current_id):
		from.assign([run.travel.current_id])
	var reach := MapGenerator.reachable_from(run.map, from)
	var up: Array = []
	for i in list.size():
		var want := float(list[i]["depth"]) / 100.0
		var best := INF
		var near: Array[int] = []
		for id in run.map.node_ids():
			var node := run.map.get_node(id)
			if not reach.has(id) or id == run.travel.current_id or not _plain(run, node) or up.any(func(u: Dictionary) -> bool: return u["node"] == id):
				continue
			var gap := absf(float(depths[id]) - want)
			if gap < best - 0.0001:
				best = gap
				near.clear()
			if gap < best + 0.0001:
				near.append(id)
		if near.is_empty():
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("sign:%s:%d:%d" % [run.chapter.id, run.run_seed, i])
		var row: Dictionary = (list[i] as Dictionary).duplicate(true)
		row["i"] = i
		row["node"] = near[rng.randi_range(0, near.size() - 1)]
		row["read"] = false
		up.append(row)
		if _live(row, CARE):
			row["shows"] = _around(run, row["node"])
			for id: int in row["shows"]:
				run.events.peek(run.map.get_node(id))
			(row["used"] as Array).append(CARE)
	if not up.is_empty():
		run.map.layout_meta[KEY] = {"up": up}
		run.wire_free_steps()


## 牌子立在旁边、不占这个点：除了出生点、终点、首领、撤离点和已经塌了的，都行
static func _plain(run: RunState, node: MapNode) -> bool:
	return not node.is_visited() and not node.type in [&"core", &"extract"] and not run.map.entry_ids.has(node.id) and not run.map.goal_ids.has(node.id) \
		and not node.content.has("caravan_until") and not (run.travel.erosion != null and run.travel.erosion.is_eroded(node))


static func _around(run: RunState, node_id: int) -> Array:
	return ([node_id] as Array) + run.map.neighbors(node_id)


## 牌子上有这一片，还没褪色
static func _live(row: Dictionary, tile: String) -> bool:
	return not (row["used"] as Array).has(tile) and (row["tiles"] as Array).any(func(t: Array) -> bool: return t[0] == tile)


## 站在 [param at] 旁边的那块；没有返回空
static func at(run: RunState, node_id: int) -> Dictionary:
	for u: Dictionary in _book(run).get("up", []):
		if int(u["node"]) == node_id:
			return u
	return {}


static func standing(run: RunState) -> Array:
	return _book(run).get("up", [])


## 地图上画着牌子的点：以前立的，和这一局自己立的
static func spots(run: RunState) -> Array[int]:
	var out: Array[int] = []
	for u: Dictionary in standing(run):
		out.append(int(u["node"]))
	if mine(run) >= 0:
		out.append(mine(run))
	return out


## 「小心」照见的点：{点号: 那是什么}
static func labels(run: RunState) -> Dictionary:
	var out := {}
	for u: Dictionary in standing(run):
		for id: Variant in u.get("shows", []):
			var node := run.map.get_node(int(id)) if run.map.has_node(int(id)) else null
			if node != null and not node.is_visited() and node.type == &"random" and node.content.has(NodeEvents.PEEKED):
				out[node.id] = NodeText.label_of(StringName(String(node.content[NodeEvents.PEEKED])))
	return out


## 走到了。头一回到牌子跟前记在 `"say"`，等界面念出来（[method take_say]）
static func arrive(run: RunState, node_id: int) -> void:
	var row := at(run, node_id)
	if row.is_empty():
		return
	var now: Array = [CARE] if row.has("shows") and not row["read"] else []
	if _live(row, FOOD) and run.vitality.current < run.vitality.maximum:
		run.vitality.restore(FOOD_VITALITY, REASON)
		(row["used"] as Array).append(FOOD)
		now.append(FOOD)
	if row["read"]:
		return
	row["read"] = true
	row["now"] = now
	_book(run)["say"] = int(row["i"])
	if _live(row, DOUBT):
		_book(run)["shop"] = int(row["i"])
	if row["reply"] == "" and (row["tiles"] as Array).any(func(t: Array) -> bool: return t[0] == THANKS):
		row["reply"] = String(run.character_id)
	if String(row["char"]) != String(run.character_id) and (row["tiles"] as Array).any(func(t: Array) -> bool: return t[0] == ME):
		row["met"] = true


## 刚走到的那一块，念一次；没有返回空
static func take_say(run: RunState) -> Dictionary:
	var book := _book(run)
	if not book.has("say"):
		return {}
	var i := int(book["say"])
	book.erase("say")
	for u: Dictionary in book["up"]:
		if int(u["i"]) == i:
			return u
	return {}


## 「往前走」：从牌子这里出发的头一步不花钟
static func free_step(run: RunState, intent: MoveIntent) -> bool:
	var row := at(run, intent.from_id)
	return intent.kind == MoveIntent.STEP and not row.is_empty() and _live(row, ONWARD)


## 这一步真靠它免了（天候、数星星先免的不算，见 [method MapTravel.quote]）：先记在路上，走到了才褪色，被赶回去不褪
static func set_out(run: RunState, intent: MoveIntent) -> void:
	at(run, intent.from_id)[GOING] = true


static func moved(run: RunState, intent: MoveIntent) -> void:
	var row := at(run, intent.from_id)
	if row.erase(GOING):
		(row["used"] as Array).append(ONWARD)


static func turned_back(run: RunState, intent: MoveIntent) -> void:
	at(run, intent.from_id).erase(GOING)


## 「别信他」：看过牌子以后头一家店，写着每样东西的收购价。同一家店重进还写着
static func shop_open(run: RunState, node_id: int) -> bool:
	var book := _book(run)
	if not book.has("shop"):
		return false
	if not book.has("shop_node"):
		book["shop_node"] = node_id
		for u: Dictionary in book["up"]:
			if int(u["i"]) == int(book["shop"]):
				(u["used"] as Array).append(DOUBT)
	return int(book["shop_node"]) == node_id


## 「歇一会儿」：这一局留在别处地上的，都搬到脚下，一次
static func can_gather(run: RunState) -> bool:
	var row := at(run, run.travel.current_id) if run != null and run.travel != null else {}
	return not row.is_empty() and row["read"] and _live(row, REST) and not run.travel.is_holding() and not _left_behind(run).is_empty()


static func _stores(run: RunState) -> Array[NodeStorageModule]:
	var out: Array[NodeStorageModule] = []
	for s: NodeStorageModule in [NodeStorageModule.of(run), run.ground_kept]:
		if s != null and not out.has(s):
			out.append(s)
	return out


static func _left_behind(run: RunState) -> Array:
	var out: Array = []
	for s in _stores(run):
		for id: int in s.nodes:
			if id != run.travel.current_id:
				for inst: ItemInstance in s.nodes[id]:
					out.append([s, id, inst])
	return out


static func left_count(run: RunState) -> int:
	return _left_behind(run).size()


## 返回搬来几件
static func gather(run: RunState) -> int:
	if not can_gather(run):
		return 0
	var rows := _left_behind(run)
	for r: Array in rows:
		for book: Dictionary in [(r[0] as NodeStorageModule).nodes, (r[0] as NodeStorageModule).spots, (r[0] as NodeStorageModule).tilts]:
			book.erase(r[1])
	run.storage.begin_batch()
	for r: Array in rows:
		run.storage.admit(r[2])
	run.storage.end_batch()
	(at(run, run.travel.current_id)["used"] as Array).append(REST)
	return rows.size()
#endregion


#region 立
## 现在为什么不能立；空串 = 能
static func why_put(run: RunState) -> String:
	if run == null or run.map == null or run.travel == null or run.travel.is_holding() or run.is_over() or not _counts(run):
		return WHY_SPOT
	if run.map.layout_meta.has(SPENT):
		return WHY_DONE
	var node := run.map.get_node(run.travel.current_id) if run.map.has_node(run.travel.current_id) else null
	if node == null or not node.is_visited() or run.map.entry_ids.has(node.id) or run.map.goal_ids.has(node.id) or node.type in [&"core", &"extract"] or not at(run, node.id).is_empty() \
			or run.events.current_search != null or run.events.current_shop != null or not run.events.pending.is_empty() or not run.events.pending_battle.is_empty():
		return WHY_SPOT
	return "" if wood(run) != null else WHY_WOOD


## 会用掉的那一份木料：最便宜的
static func wood(run: RunState) -> ItemInstance:
	var best: ItemInstance = null
	for c: ItemContainer in [run.board, run.storage]:
		for inst: ItemInstance in c.items() if c != null else []:
			if EventContext.takeable(inst) and inst.def.has_tag(&"material") and inst.def.has_tag(&"wood") and (best == null or [ItemValue.of(inst.def), inst.uid] < [ItemValue.of(best.def), best.uid]):
				best = inst
	return best


## 立起来。[param swap] = 这张图已经有两块时换掉第几块
static func put(run: RunState, tiles: Array, day: String, swap: int = 0) -> String:
	var why := why_put(run)
	if why != "":
		return why
	if tiles.is_empty() or not fits(tiles):
		return WHY_EMPTY
	var it := wood(run)
	var from: ItemContainer = run.storage
	if run.board.has_item(it.uid):
		from = run.board
	if it.def.stackable and it.stack_count() > 1:
		it.set_stack(it.stack_count() - 1)
		from.changed.emit()
	else:
		preload("res://core/run/scavenger_bundle.gd").take_one(from, it.uid)     # CHK-1225-151：捆里记的编号一起减
	var book := _book(run)
	book["put"] = {"tiles": in_order(tiles), "depth": roundi(float(EnemyPlacer.depths_of(run.map)[run.travel.current_id]) * 100.0), "char": String(run.character_id), "day": day,
		"used": [], "reply": "", "swap": swap, "node": run.travel.current_id}
	run.map.layout_meta[KEY] = book
	run.map.layout_meta[SPENT] = true
	return ""


## 这一局自己立的站在哪；没有 = -1
static func mine(run: RunState) -> int:
	return int((_book(run)["put"] as Dictionary)["node"]) if _book(run).has("put") else -1
#endregion
