## EVENT-MORE-03 老图上的六件新事（docs/plans/2026-12-24-more-map-events-2.md）：六张主图各一则，都和这张图自己的规矩有关。
##
## - 开局 [method place] 按章节上的份额（[member ChapterDef.old_event_share]）掷一次，掷中就顶掉一则普通事件；用自己的随机数，没掷中的局一概不动。
## - 事件里现成的后果（传送、给东西、耗时）写在事件数据里；只有这几张图才有的（多一座冰桥、下一层、下一块空地……）走 [method turn]。
## - 写给以后的变化是地图 buff，状态栏里看得见：对他点头、装回去的螺丝、借来的袜子、划掉的名字、修好的门。用掉的那一刻就去掉。
## - 这一局选了什么记在 `map.layout_meta` 的 [constant KEY]，跟着图存；跨局的两件（添过柴、写过字）是局外旗标
class_name OldMapEvents
extends RefCounted

const KEY := "old_event"
const BY_MAP := {
	&"free_mode": &"event_ruins_mirror_hall", &"clockwork_hourglass": &"event_hourglass_spare_part", &"thunder_ridge": &"event_ridge_last_hut",
	&"sunken_mine": &"event_mine_wrong_floor", &"frozen_ford": &"event_ford_other_side", &"tangled_wood": &"event_wood_borrowed_path",
}
const HUT := &"event_ridge_last_hut"
const PICK := &"event_hourglass_spare_pick"

## 地图 buff
const NOD := &"mirror_nod"
const SCREW := &"loose_screw"
const SOCKS := &"borrowed_socks"
const NAME := &"crossed_name"
const GATE := &"mended_gate"
## 带这个标签的地图 buff 只有往上走一步才少一步
const UPHILL := &"uphill"

## 局外旗标：添过柴（下次一定还在）、写过字还没看到回话、一共写过几回
const FIRE := &"ridge_hut_fire"
const NOTE := &"ridge_hut_note"
const LINES := &"ridge_hut_lines"
const REPLIES := 3

const CLOCK := 3
const FAST := 5
const FAST_SPECIES := &"construct"
const ROOTS := 2
const HERB := &"dried_herbs"


#region 投放
## 新开的一局。返回放在哪个点，没放返回 -1。写进节点内容，跟着地图存档，读档不重抽
static func place(run: RunState, meta: MetaState) -> int:
	if run == null or run.map == null or run.travel == null or run.chapter == null or run.node_rules == null or PuzzleSpot._fixed_map(run.chapter) or not BY_MAP.has(run.chapter.id):
		return -1
	var event: StringName = BY_MAP[run.chapter.id]
	var sure := event == HUT and meta != null and meta.flag(FIRE) > 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("old_event:%s:%d" % [run.chapter.id, run.run_seed])
	if not sure and rng.randf() >= run.chapter.old_event_share:
		return -1
	var spots: Array[int] = []
	var spare: Array[int] = []
	var near := MapGenerator.reachable_from(run.map, [run.travel.current_id] as Array[int])
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if id == run.travel.current_id or not near.has(id) or not _useful(run, id):
			continue
		if EventChain._plain_event(run, node):
			spots.append(id)
		elif sure and (node.type == &"search" or node.type == &"random") and not node.content.has("event") and not run.map.entry_ids.has(id) and not PuzzleSpot.waiting(node):
			spare.append(id)
	if spots.is_empty():
		spots = spare
	if spots.is_empty():
		return -1
	var at := spots[rng.randi_range(0, spots.size() - 1)]
	run.map.get_node(at).type = &"event"
	run.map.get_node(at).content["event"] = String(event)
	run.map.layout_meta[KEY] = {"node": at}
	if sure:
		meta.set_flag(FIRE, 0)
	if event == HUT and meta != null and meta.flag(NOTE) > 0:
		run.map.layout_meta[KEY]["reply"] = posmod(meta.flag(LINES) - 1, REPLIES)
	return at


## 放在这个点上，要往前走的那一项还走得动
static func _useful(run: RunState, id: int) -> bool:
	match run.chapter.id:
		&"thunder_ridge":
			return row_of(run.map, id) < _last_row(run.map) - 1
		&"sunken_mine":
			return down_from(run.map, id) >= 0
		&"tangled_wood":
			return glade_after(run.map, id) >= 0
	return true
#endregion


#region 地图上的几件事
static func row_of(graph: MapGraph, id: int) -> int:
	return int(graph.get_node(id).layout.get("row", -1)) if graph.has_node(id) else -1


static func _last_row(graph: MapGraph) -> int:
	return graph.node_ids().map(func(id: int) -> int: return row_of(graph, id)).max()


## 从 [param at] 起，[param row] 这一层里能落脚的点：走得到、不是首领、站上去以后还走得到撤离点。先挑没去过的，再挑近的。没有返回 -1
static func _landing(graph: MapGraph, at: int, row: int) -> int:
	var dist := MapNavigator.distance_map(graph, at)
	var best := -1
	var best_key := []
	for id in graph.node_ids():
		if id == at or row_of(graph, id) != row or not dist.has(id) or NodeEvents.effective_type(graph.get_node(id)) == &"core" or not has_way_out(graph, id):
			continue
		var key := [int(graph.get_node(id).is_visited()), int(dist[id]), id]
		if best < 0 or key < best_key:
			best = id
			best_key = key
	return best


static func has_way_out(graph: MapGraph, from: int) -> bool:
	return MapGenerator.reachable_from(graph, [from] as Array[int]).keys().any(func(id: int) -> bool: return NodeEvents.effective_type(graph.get_node(id)) == &"extract")


## 矿井：下一层的落脚点
static func down_from(graph: MapGraph, at: int) -> int:
	return _landing(graph, at, row_of(graph, at) + 1)


## 林海：同一边路上的下一块空地；走到头了是首领那一块；从入口出发两边都近，取近的那边
static func glade_after(graph: MapGraph, at: int) -> int:
	var glades: Array = graph.layout_meta.get("glades", [])
	var here := row_of(graph, at)
	if here < 0 or here >= glades.size() - 1:
		return -1
	var best := -1
	var dist := MapNavigator.distance_map(graph, at)
	for r in range(1, glades.size()):
		var g: Dictionary = glades[r]
		var next := (int(g["arm"]) == int(glades[here]["arm"]) and int(g["step"]) == int(glades[here]["step"]) + 1) if here > 0 else int(g["arm"]) >= 0 and int(g["step"]) == 0
		if next:
			var to := _landing(graph, at, r)
			if to >= 0 and (best < 0 or int(dist[to]) < int(dist[best])):
				best = to
	return best if best >= 0 else _landing(graph, at, glades.size() - 1)


## 矿井：还有「？」点的最深一层；没有返回 -1
static func deepest_unknown(graph: MapGraph) -> int:
	var best := -1
	for id in graph.node_ids():
		if NodeEvents.shown_type(graph.get_node(id)) == &"random" and not graph.get_node(id).is_visited():
			best = maxi(best, row_of(graph, id))
	return best


## 渡口：离 [param at] 最近、两岸对着却没有桥的那一层，`[左岸, 右岸]`；没有返回空
static func bridge_gap(graph: MapGraph, at: int) -> Array:
	var core := graph.node_ids().filter(func(id: int) -> bool: return graph.get_node(id).type == &"core")
	if core.is_empty():
		return []
	var river := int(graph.get_node(core[0]).layout.get("col", -1))
	var rows := {}
	for id in graph.node_ids():
		rows.get_or_add(row_of(graph, id), []).append(id)
	var best := []
	var best_key := []
	for r: int in rows:
		var left := -1
		var right := -1
		var open := true
		for id: int in rows[r]:
			var c := int(graph.get_node(id).layout.get("col", -1))
			if c == river:
				open = false
			elif c < river and (left < 0 or c > int(graph.get_node(left).layout["col"])):
				left = id
			elif c > river and (right < 0 or c < int(graph.get_node(right).layout["col"])):
				right = id
		if not open or left < 0 or right < 0 or graph.neighbors(left).has(right):
			continue
		var key := [absi(r - row_of(graph, at)), r]
		if best.is_empty() or key < best_key:
			best = [left, right]
			best_key = key
	return best


## 往上走了一步没有（看上一个站着的点）
static func went_up(run: RunState) -> bool:
	if run == null or run.map == null or run.travel == null:     # 单独跑模块时没有地图
		return false
	var path := run.travel.history
	return path.size() >= 2 and row_of(run.map, path[-1]) > row_of(run.map, path[-2])
#endregion


#region 选了以后
## [param what] 现在做不做得成：空串 = 行，否则是写给玩家的原因
static func refusal(run: RunState, what: StringName) -> String:
	var at := run.travel.current_id
	match what:
		&"down":
			return "" if down_from(run.map, at) >= 0 else UiText.t("cond.no_landing")
		&"glade":
			return "" if glade_after(run.map, at) >= 0 else UiText.t("cond.no_landing")
		&"show_deepest":
			return "" if deepest_unknown(run.map) >= 0 else UiText.t("old_event.all_known")
		&"bridge":
			return "" if not bridge_gap(run.map, at).is_empty() else UiText.t("old_event.no_gap")
		&"chill":
			var cold := ChillModule.of(run)
			return UiText.t("old_event.too_cold") if cold != null and int(cold.climb_forecast(1)["vitality"]) >= run.vitality.current else ""
	return ""


static func turn(run: RunState, what: StringName, ctx: EventContext) -> void:
	var graph := run.map
	var at := run.travel.current_id
	match what:
		&"clock":
			_book(run)["clock"] = CLOCK
		&"show_deepest":
			var row := deepest_unknown(graph)
			for id in graph.node_ids():
				if row_of(graph, id) == row:
					run.events.peek(graph.get_node(id))
			_book(run)["shown"] = row
		&"down":
			ctx.teleport_to = down_from(graph, at)
			ctx.teleport_cost = 0
		&"glade":
			ctx.teleport_to = glade_after(graph, at)
			ctx.teleport_cost = 0
		&"bridge":
			var gap := bridge_gap(graph, at)
			if not gap.is_empty():
				graph.connect_nodes(gap[0], gap[1], &"tangential")
				graph.version += 1
		&"chill":
			var cold := ChillModule.of(run)
			if cold != null:
				cold.climb()
		&"trim":
			var roots := RootModule.of(run)
			if roots == null or roots.trim(ROOTS) == 0:
				for i in ROOTS:
					ctx.items_given.append(HERB)
		&"sprout":
			var roots := RootModule.of(run)
			if roots != null:
				roots.sprout(ROOTS)
		&"warm":
			ctx.meta.set_flag(FIRE, 1)
		&"write":
			ctx.meta.set_flag(NOTE, 1)
			ctx.meta.set_flag(LINES, ctx.meta.flag(LINES) + 1)
		&"read":
			if _book(run).has("reply"):
				ctx.meta.set_flag(NOTE, 0)


static func _book(run: RunState) -> Dictionary:
	return run.map.layout_meta.get_or_add(KEY, {}) if run != null and run.map != null else {}


## 行动钟多几点
static func clock_extra(run: RunState) -> int:
	return int((run.map.layout_meta.get(KEY, {}) as Dictionary).get("clock", 0)) if run.map != null else 0


## 矿井：指过的那一层，「？」点写着是哪一类。`{点号: 一句}`
static func signs(run: RunState) -> Dictionary:
	var out := {}
	var row := int((run.map.layout_meta.get(KEY, {}) as Dictionary).get("shown", -1))
	if row < 0:
		return out
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if row_of(run.map, id) == row and not node.is_visited() and node.type == &"random" and node.content.has(NodeEvents.PEEKED):
			out[id] = NodeText.label_of(StringName(String(node.content[NodeEvents.PEEKED])))
	return out
#endregion


#region 写给以后的
static func _has(run: RunState, buff: StringName) -> bool:
	var m := BuffModule.of(run)
	return m != null and m.has(buff)


## 借来的袜子还管几步
static func sock_steps(run: RunState) -> int:
	for entry in BuffModule.entries_of(run):
		if String(entry["id"]) == String(SOCKS):
			return int(entry["left"])
	return 0


## 这一步是穿着袜子往上走的：雷云不管用
static func shrugs_cloud(run: RunState, entered: bool) -> bool:
	return entered and sock_steps(run) > 0 and went_up(run)


## 真开打那一刻：螺丝装回去了，机关敌人快一点
static func before_battle(run: RunState, foe: CombatantSpec, enemy: StringName) -> void:
	var def := run.enemies.enemy(enemy) if run.enemies != null and _has(run, SCREW) else null
	if def != null and def.species == FAST_SPECIES:
		foe.axes[&"attack_speed"] = int(foe.axes.get(&"attack_speed", 0)) + FAST


## 打完一场：点过头的那一下用掉了（生命低过两成），或者输了，就没有了
static func after_battle(run: RunState, r: BattleResult, won: bool) -> void:
	if not _has(run, NOD) or r == null:
		return
	var low := r.log.any(func(e: BattleEvent) -> bool:
		return e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and e.get_name(&"key") == &"hp" and e.get_int(&"current") * 100 <= e.get_int(&"max") * _nod_percent(run))
	if low or not won:
		BuffModule.of(run).remove(NOD)


static func _nod_rule(run: RunState) -> AbilityRule:
	var def: RunBuffDef = run.buff_defs.get(NOD, null)
	return def.rules[0] if def != null and not def.rules.is_empty() else null


static func _nod_percent(run: RunState) -> int:
	var rule := _nod_rule(run)
	return (rule.trigger as OnResourceBelow).percent if rule != null else 0


## 打输了要扣的体力：名字划掉了，这一次少扣一点，用掉就没有了
static func spare_loss(run: RunState, cost: int) -> int:
	if cost <= 0 or not _has(run, NAME):
		return cost
	BuffModule.of(run).remove(NAME)
	return cost - 1


## 门修好了：根须该长的时候，隔一次长一次。[param turns] = 该长几次了
static func root_waits(run: RunState, turns: int) -> bool:
	return turns % 2 == 1 and _has(run, GATE)
#endregion


## 事件里的占位符
static func words(run: RunState) -> Dictionary:
	var book: Dictionary = run.map.layout_meta.get(KEY, {}) if run.map != null else {}
	var rule := _nod_rule(run)
	return {
		"old_clock": CLOCK, "old_fast": FAST, "old_roots": ROOTS,
		"old_socks": (run.buff_defs[SOCKS] as RunBuffDef).duration_steps if run.buff_defs.has(SOCKS) else 0,
		"old_low": _nod_percent(run), "old_heal": int((rule.effects[0] as ChangeResource).amount) if rule != null else 0,
		"old_reply": UiText.t("old_event.reply_%d" % (int(book["reply"]) + 1)) if book.has("reply") else "",
	}
