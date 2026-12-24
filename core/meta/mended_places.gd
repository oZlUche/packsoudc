## TRACE-01 修好了就一直在（docs/plans/2026-12-24-mended-places.md）。
##
## 六张主图各有一样坏掉的东西。第一次从那张图成功撤离以后，每局都占一处普通事件点，直到修好；材料交一点是一点，交过的不退。
## 修好以后那张图从此带着一处变化（[method on] 问一局有没有），不再占事件点；六处都修好，陈列室多一块木牌（[method plaque]）。
##
## 局外的账在 [member MetaState.mended]：图 → `{"given": 以前几局交的, "run": 最近交过的那一局, "put": 那一局交的, "day": 修好的日子}`，数按 needs 的顺序。
## 局内的账跟着地图存（`layout_meta` 的 [constant LEDGER]）。两份档不是同一刻写的：读档回来以局内那份为准（[method reconcile]），
## 所以材料不会扣两次，也不会没扣就算交了
class_name MendedPlaces
extends RefCounted

## 事件里要的一项：`id` 或 `tags`（全带才算）、几件、没有道具名时用的文字键
const WOOD_TAGS: Array[StringName] = [&"material", &"wood"]
## 图 → 坏着的事件、修好的事件、要什么、文字键（`mend.<key>` 是修好以后的名字，`mend.<key>_tip` 是那处变化）
const PLACES := {
	&"free_mode": {"key": "bridge", "broken": &"event_mend_bridge", "fixed": &"event_mended_bridge", "needs": [{"tags": WOOD_TAGS, "n": 4}]},
	&"clockwork_hourglass": {"key": "clock", "broken": &"event_mend_clock", "fixed": &"event_mended_clock", "needs": [{"id": &"brass_gear", "n": 3}]},
	&"thunder_ridge": {"key": "ladder", "broken": &"event_mend_ladder", "fixed": &"event_mended_ladder", "needs": [{"id": &"rope_coil", "n": 4}]},
	&"sunken_mine": {"key": "vent", "broken": &"event_mend_vent", "fixed": &"event_mended_vent", "needs": [{"tags": WOOD_TAGS, "n": 2}, {"id": &"copper_ingot", "n": 2}]},
	&"frozen_ford": {"key": "light", "broken": &"event_mend_light", "fixed": &"event_mended_light", "needs": [{"id": &"slowburn_wood", "n": 3}]},
	&"tangled_wood": {"key": "sign", "broken": &"event_mend_sign", "fixed": &"event_mended_sign", "needs": [{"tags": WOOD_TAGS, "n": 3}, {"id": &"nail_keg", "n": 1}]},
}
const LEDGER := "mend"
const MENDED := "mended"
## 开局的输入：这张图修好了
const INPUT := &"mended"

const CLOCK_EXTRA := 2
const VENT_EXTRA := 1
const CALM_STEPS := 6
## 桥：两头隔着的弧最多占一圈的几分之一（再宽就画成绕圈了）
const BRIDGE_ARC := 5


#region 局外的账
static func place_of(chapter_id: StringName) -> Dictionary:
	return PLACES.get(chapter_id, {})


## 存档里的那一格；没交过返回空
static func _entry(meta: MetaState, chapter_id: StringName) -> Dictionary:
	return meta.mended.get(String(chapter_id), {}) if meta != null else {}


static func done(meta: MetaState, chapter_id: StringName) -> bool:
	return String(_entry(meta, chapter_id).get("day", "")) != ""


## 该不该露面：从这张图撤离过、还没修好
static func due(meta: MetaState, chapter_id: StringName) -> bool:
	return meta != null and PLACES.has(chapter_id) and not done(meta, chapter_id) and meta.chapter_extractions_of(chapter_id) > 0


## 每一项一共交了几件
static func given(meta: MetaState, chapter_id: StringName) -> Array[int]:
	var e := _entry(meta, chapter_id)
	return _sum(_counts(e.get("given"), chapter_id), _counts(e.get("put"), chapter_id))


## 每一项还差几件
static func left(meta: MetaState, chapter_id: StringName) -> Array[int]:
	var out: Array[int] = []
	var have := given(meta, chapter_id)
	var needs: Array = place_of(chapter_id).get("needs", [])
	for i in needs.size():
		out.append(maxi(0, int(needs[i]["n"]) - have[i]))
	return out


static func all_done(meta: MetaState) -> bool:
	return PLACES.keys().all(func(id: StringName) -> bool: return done(meta, id))


## 陈列室木牌上的行：`[[图, 修好的日子], …]`；没修齐是空
static func plaque(meta: MetaState) -> Array:
	if not all_done(meta):
		return []
	return PLACES.keys().map(func(id: StringName) -> Array: return [id, String(_entry(meta, id)["day"])])


## 存档里读回来的一份：不认识的图、坏的数不要
static func from_save(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for id: StringName in PLACES:
		var e: Variant = (raw as Dictionary).get(String(id), null)
		if e is Dictionary:
			var d := e as Dictionary
			out[String(id)] = {"given": _counts(d.get("given"), id), "run": String(d.get("run", "")), "put": _counts(d.get("put"), id), "day": String(d.get("day", ""))}
	return out


static func _counts(raw: Variant, chapter_id: StringName) -> Array[int]:
	var needs: Array = place_of(chapter_id).get("needs", [])
	var out: Array[int] = []
	for i in needs.size():
		var v: Variant = (raw as Array)[i] if raw is Array and i < (raw as Array).size() else 0
		out.append(clampi(int(v) if v is int or v is float else 0, 0, int(needs[i]["n"])))
	return out


static func _sum(a: Array[int], b: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for i in a.size():
		out.append(a[i] + b[i])
	return out


## 把这一局交的写成 [param put]（换了一局就先把上一局的并进以前的），顺带重新判断修好了没有
static func _write(meta: MetaState, chapter_id: StringName, run_id: String, put: Array[int]) -> void:
	var e := _entry(meta, chapter_id)
	var before := _counts(e.get("given"), chapter_id)
	if String(e.get("run", "")) != run_id:
		before = given(meta, chapter_id)
	meta.mended[String(chapter_id)] = {"given": before, "run": run_id, "put": put, "day": String(e.get("day", ""))}
	var full := left(meta, chapter_id).all(func(n: int) -> bool: return n == 0)
	if not full:
		meta.mended[String(chapter_id)]["day"] = ""
	elif not done(meta, chapter_id):
		meta.mended[String(chapter_id)]["day"] = Time.get_date_string_from_system()


## 读档回来：这一局交了多少以局内档为准（材料也在那份档里）。返回局外的账改没改
static func reconcile(meta: MetaState, run: RunState) -> bool:
	if meta == null or run == null or run.map == null or run.chapter == null or not PLACES.has(run.chapter.id):
		return false
	var chapter := run.chapter.id
	var ledger: Dictionary = run.map.layout_meta.get(LEDGER, {})
	if ledger.is_empty():
		return false     # 这一局没有要修的
	var put := _counts(ledger.get("put"), chapter)
	var e := _entry(meta, chapter)
	if String(e.get("run", "")) == run.run_id:
		if _counts(e.get("put"), chapter) == put:
			return false
	elif put.max() == 0 or done(meta, chapter):
		return false
	_write(meta, chapter, run.run_id, put)
	return true
#endregion


#region 坏着的时候
## 新开的一局：还没修好就占一处普通事件点（没有就占一处普通搜索点）。返回放在哪个点，没放返回 -1。写进节点内容，跟着地图存档
static func place(run: RunState, meta: MetaState) -> int:
	if run == null or run.map == null or run.chapter == null or run.node_rules == null or not due(meta, run.chapter.id):
		return -1
	var start: Array[int] = [run.travel.current_id] if run.travel != null and run.map.has_node(run.travel.current_id) else run.map.entry_ids
	var near := MapGenerator.reachable_from(run.map, start)
	var table: Dictionary = run.node_rules.events_by_type.get("event", {})
	var spots: Array[int] = []
	var spare: Array[int] = []
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not near.has(id) or start.has(id) or node.content.has("event_group"):
			continue
		if node.type == &"event" and table.has(String(node.content.get("event", ""))):
			spots.append(id)
		elif node.type == &"search" and not node.content.has("event") and not run.map.entry_ids.has(id):
			spare.append(id)
	if spots.is_empty():
		spots = spare
	if spots.is_empty():
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("mend:%s:%d" % [run.chapter.id, run.run_seed])
	var at := spots[rng.randi_range(0, spots.size() - 1)]
	run.map.get_node(at).type = &"event"
	run.map.get_node(at).content["event"] = String(place_of(run.chapter.id)["broken"])
	run.map.layout_meta[LEDGER] = {"run": run.run_id, "put": _counts(null, run.chapter.id)}
	return at


## 这件算不算要的那一项
static func _fits(need: Dictionary, inst: ItemInstance) -> bool:
	return inst.def.id == need["id"] if need.has("id") else EventContext.has_tags(inst.def, need["tags"])


## 现在会交出去的：每一项一串 `{"inst", "from"}`，便宜的先交，只拿还差的那几件
static func offer(ctx: EventContext) -> Array:
	var out: Array = []
	var needs: Array = place_of(ctx.chapter).get("needs", [])
	var short := left(ctx.meta, ctx.chapter)
	for i in needs.size():
		var rows: Array = []
		for c: ItemContainer in ctx.containers(LoseItem.Where.BOTH):
			for inst: ItemInstance in c.items():
				if EventContext.takeable(inst) and _fits(needs[i], inst):
					rows.append({"inst": inst, "from": c})
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _order(a["inst"]) < _order(b["inst"]))
		out.append(rows.slice(0, short[i]))
	return out


static func _order(inst: ItemInstance) -> Array:
	return [ItemValue.of(inst.def), inst.uid]


## 交上去。返回交完是不是修好了
static func hand_in(ctx: EventContext) -> bool:
	if ctx.meta == null or ctx.graph == null or not PLACES.has(ctx.chapter):
		return false
	var ledger: Dictionary = ctx.graph.layout_meta.get(LEDGER, {"run": "", "put": []})
	var put := _counts(ledger.get("put"), ctx.chapter)
	var rows := offer(ctx)
	for i in rows.size():
		for r: Dictionary in rows[i]:
			var inst := r["inst"] as ItemInstance
			if (r["from"] as ItemContainer).remove(inst.uid) != null:
				ctx.items_lost.append(Names.of(inst.def))
				put[i] += 1
	ctx.graph.layout_meta[LEDGER] = {"run": String(ledger["run"]), "put": put}
	_write(ctx.meta, ctx.chapter, String(ledger["run"]), put)
	if not done(ctx.meta, ctx.chapter):
		return false
	ctx.graph.layout_meta[MENDED] = {"at": ctx.node.id}     # 这一局就变好；头几步已经走过，灯塔从下一局算
	return true


## 选项上写的：现在交出什么、交完还差什么
static func deal_text(ctx: EventContext) -> String:
	var needs: Array = place_of(ctx.chapter).get("needs", [])
	var rows := offer(ctx)
	var short := left(ctx.meta, ctx.chapter)
	var give: Array[String] = []
	var rest: Array[String] = []
	for i in needs.size():
		var n := {}
		for r: Dictionary in rows[i]:
			var name_ := Names.of((r["inst"] as ItemInstance).def)
			n[name_] = int(n.get(name_, 0)) + 1
		if n.size() == 1:
			give.append("%s ×%d" % [n.keys()[0], n.values()[0]])
		elif n.size() > 1:     # 几种木料混着交：只写一共几件，选项一行放得下
			give.append("%s ×%d" % [need_name(needs[i], ctx.items), (rows[i] as Array).size()])
		var still := short[i] - (rows[i] as Array).size()
		if still > 0:
			rest.append("%s ×%d" % [need_name(needs[i], ctx.items), still])
	var sep := UiText.t("hud.buff_sep")
	if give.is_empty():
		return UiText.t("mend.need") % sep.join(rest)
	if rest.is_empty():
		return UiText.t("mend.last") % sep.join(give)
	return UiText.t("mend.give") % [sep.join(give), sep.join(rest)]


## 结果页上写的：还差什么
static func short_text(ctx: EventContext) -> String:
	var needs: Array = place_of(ctx.chapter).get("needs", [])
	var short := left(ctx.meta, ctx.chapter)
	var rest: Array[String] = []
	for i in needs.size():
		if short[i] > 0:
			rest.append("%s ×%d" % [need_name(needs[i], ctx.items), short[i]])
	return UiText.t("mend.short") % UiText.t("hud.buff_sep").join(rest)


static func need_name(need: Dictionary, items: ItemDatabase) -> String:
	if not need.has("id"):
		return UiText.t("mend.wood_need")
	var def := items.get_def(need["id"]) if items != null else null
	return Names.of(def) if def != null else String(need["id"])
#endregion


#region 修好以后
## 这一局在 [param chapter_id] 这张图上，而且那处修好了
static func on(run: RunState, chapter_id: StringName) -> bool:
	return run != null and run.map != null and run.chapter != null and run.chapter.id == chapter_id and run.map.layout_meta.has(MENDED)


## 开局：把「修好了」写进地图（跟着地图存档）。没修好的图一个字也不多
static func stamp(run: RunState, input: Variant) -> void:
	if input == true and run.chapter != null and PLACES.has(run.chapter.id):
		run.map.layout_meta[MENDED] = {"at": -1, "calm": CALM_STEPS} if run.chapter.id == &"frozen_ford" else {"at": -1}


## 站上出生点以后、或者刚修好：要动地图的两处（桥、路牌）。做过的不重做
static func settle(run: RunState) -> void:
	if on(run, &"free_mode"):
		add_bridge(run.map, run.map.entry_ids[0])
	elif on(run, &"tangled_wood") and run.events != null:
		for id in run.map.node_ids():
			run.events.peek(run.map.get_node(id))


## 路牌：还没走到的「？」点写着是哪一类，事件点写着叫什么。`{点号: 一句}`
static func signs(run: RunState) -> Dictionary:
	var out := {}
	if not on(run, &"tangled_wood") or run.events == null:
		return out
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if node.is_visited():
			continue
		if node.type == &"random" and node.content.has(NodeEvents.PEEKED):
			out[id] = NodeText.label_of(StringName(String(node.content[NodeEvents.PEEKED])))
		elif node.type == &"event":
			var def := run.events.def_by_id(StringName(String(node.content.get("event", ""))))
			if def != null:
				out[id] = def.title_for()
	return out


## 沙漏：行动钟多几点
static func clock_extra(run: RunState) -> int:
	return CLOCK_EXTRA if on(run, &"clockwork_hourglass") else 0


## 矿井：[param node] 这个休息点多回几点体力
static func rest_extra(run: RunState, node: MapNode) -> int:
	return VENT_EXTRA if node != null and on(run, &"sunken_mine") and _depth(node) == deepest_rest(run.map) else 0


static func _depth(node: MapNode) -> int:
	return int(node.layout.get("row", -1))


## 有休息点的最深一层
static func deepest_rest(graph: MapGraph) -> int:
	var best := -1
	for id in graph.node_ids():
		if graph.get_node(id).type == &"rest":
			best = maxi(best, _depth(graph.get_node(id)))
	return best


## 渡口：开头还有几步寒意不涨
static func calm_left(run: RunState) -> int:
	return int(run.map.layout_meta[MENDED].get("calm", 0)) if on(run, &"frozen_ford") else 0


## 走掉 [param n] 步，返回灯塔没管到的那几步
static func use_calm(run: RunState, n: int) -> int:
	var here := mini(n, calm_left(run))
	if here > 0:
		run.map.layout_meta[MENDED]["calm"] = calm_left(run) - here
	return n - here


## 山径：现在能不能放绳梯 —— 这一局还没用过，脚下有从下一层上来的单向路
static func can_drop_ladder(run: RunState) -> bool:
	return on(run, &"thunder_ridge") and run.travel != null and not run.travel.is_holding() and not run.map.layout_meta[MENDED].has("used") \
		and not _climbs(run.map, run.travel.current_id).is_empty()


static func _climbs(graph: MapGraph, at: int) -> Array[MapEdge]:
	var out: Array[MapEdge] = []
	for e in graph.edges_of(at):
		if e.directed and e.to_id == at:
			out.append(e)
	return out


## 放下绳梯：通到脚下的那几条单向路，从此两头都走得通
static func drop_ladder(run: RunState) -> bool:
	if not can_drop_ladder(run):
		return false
	var at := run.travel.current_id
	for e in _climbs(run.map, at):
		e.directed = false
	run.map.version += 1
	run.map.layout_meta[MENDED]["used"] = at
	return true


## 废墟：在 [param entry] 附近、同一环上挨着却不通的两个点之间架桥。架过了照旧。返回 `[a, b]`，架不了是空
static func add_bridge(graph: MapGraph, entry: int) -> Array:
	var state: Dictionary = graph.layout_meta.get(MENDED, {})
	if state.has("edge"):
		return state["edge"]
	var pair := bridge_spot(graph, entry)
	if pair.is_empty() or graph.connect_nodes(int(pair[0]), int(pair[1]), &"tangential") == null:
		return []
	state["edge"] = pair
	graph.layout_meta[MENDED] = state
	return pair


## 桥架在哪：离出生点最近的那一处；一样近取原来绕得最远的，再一样取编号小的
static func bridge_spot(graph: MapGraph, entry: int) -> Array:
	if graph == null or not graph.has_node(entry):
		return []
	var zoned := {}
	for z in graph.zones:
		for id in (graph.zones[z] as Dictionary).get("node_ids", []):
			zoned[int(id)] = true
	var rings := {}
	for id in graph.node_ids():
		var n := graph.get_node(id)
		if n.layout.has("ring") and n.layout.has("order") and int(n.layout["ring"]) > 0:
			rings.get_or_add(int(n.layout["ring"]), []).append(id)
	var from := MapNavigator.distance_map(graph, entry)
	var best := []
	var best_key := []
	for r: int in rings:
		var ids: Array = rings[r]
		ids.sort_custom(func(a: int, b: int) -> bool: return int(graph.get_node(a).layout["order"]) < int(graph.get_node(b).layout["order"]))
		var round_ := RingSpec.slots_of(graph, r, ids.size())
		for i in ids.size():
			var a: int = ids[i]
			var b: int = ids[(i + 1) % ids.size()]
			if a == b or zoned.has(a) or zoned.has(b) or not from.has(a) or not from.has(b) or graph.neighbors(a).has(b):
				continue
			var gap := posmod(int(graph.get_node(b).layout["order"]) - int(graph.get_node(a).layout["order"]), maxi(1, round_))
			if gap * BRIDGE_ARC > round_:
				continue
			var key := [mini(int(from[a]), int(from[b])), -int(MapNavigator.distance_map(graph, a).get(b, 0)), mini(a, b)]
			if best.is_empty() or key < best_key:
				best = [a, b]
				best_key = key
	return best


## 地图上画在哪：`{"key", "nodes": 画在哪几个点旁边, "edge": 桥的两头}`；没修好是空
static func look(run: RunState) -> Dictionary:
	if run == null or run.chapter == null or not on(run, run.chapter.id):
		return {}
	var state: Dictionary = run.map.layout_meta[MENDED]
	var nodes: Array[int] = []
	if run.chapter.id == &"sunken_mine":
		for id in run.map.node_ids():
			if rest_extra(run, run.map.get_node(id)) > 0 and run.map.get_node(id).type == &"rest":
				nodes.append(id)
	elif run.chapter.id == &"thunder_ridge" and state.has("used"):
		nodes.append(int(state["used"]))
	elif not state.has("edge"):
		if int(state["at"]) >= 0:
			nodes.append(int(state["at"]))
		elif run.phase != RunState.Phase.PICK_SPAWN and not run.map.entry_ids.is_empty():
			nodes.append(run.map.entry_ids[0])
	return {"key": String(place_of(run.chapter.id)["key"]), "nodes": nodes, "edge": state.get("edge", [])}
#endregion
