## DISPUTE-01 两边都有道理（docs/plans/2026-12-24-two-sides.md）：四张图各一则，两方争一件事，选一边，那张图从此多一处小变化。
##
## - 一辈子只遇到一次：事件一摆到面前就记进 [member MetaState.sides]（值是空串），选了一边再写上帮的是哪一方；走开、战败都算遇到过。
## - 开局把那份记录抄进 [member RunState.sides]，整局不变、跟着存档走：遇到过的不进池，选过的照 [constant ABOUT] 改那张图。
##   这一局里才选的，下一局起作用。
class_name Sides
extends RefCounted

## 开局的输入（[member RunState.module_inputs]）；没遇到过任何一则就没有
const INPUT := &"sides"
const MEDICINE := &"event_side_medicine"
const PUMP := &"event_side_pump"
const GROVE := &"event_side_grove"
const STONE := &"event_side_stone"
## 事件 → 在哪张图、争的是哪两方
const ABOUT := {
	MEDICINE: {"chapter": &"free_mode", "sides": [&"legion", &"greylamp"]},
	PUMP: {"chapter": &"sunken_mine", "sides": [&"legion", &"society"]},
	GROVE: {"chapter": &"tangled_wood", "sides": [&"growers", &"hunters"]},
	STONE: {"chapter": &"frozen_ford", "sides": [&"cartographers", &"envoy"]},
}

const EVEN := 2

## 废墟：药品卖几折；休息点多给的
const REMEDY := &"remedy"
const REMEDY_PRICE := 0.8
const REST_GIFT := &"bandage"
## 林海：药圃多给的草药；野兽多掉一份兽材，每局头几场
const HERB := &"dried_herbs"
const HERB_BIAS := "herb"
const BEAST_FIGHTS := 2
const BEAST_TALLY := "side_beast"
## 渡口：开局看清对岸几个点；商店多摆几件
const FAR_SEEN := 2
const FORD_STOCK := 1
## 节点内容里的记号：这个休息点、这处药圃已经多给过了
const GIVEN := "side_given"
## 矿井：能改成资源点的，先挑前面的
const TURNS: Array[StringName] = [&"random", &"event", &"battle", &"search"]


#region 局外的记录
## 遇到了：不管后来选没选，以后都不再出。返回这一次是不是新记的
static func meet(meta: MetaState, event: StringName) -> bool:
	if meta == null or not ABOUT.has(event) or meta.sides.has(String(event)):
		return false
	meta.sides[String(event)] = ""
	return true


## 争的是这两方的是哪一则（没有 = 空）
static func event_of(a: StringName, b: StringName) -> StringName:
	for event: StringName in ABOUT:
		var both: Array = ABOUT[event]["sides"]
		if a != b and both.has(a) and both.has(b):
			return event
	return &""


## 帮 [param side]，另一方是 [param other]。选过一次就不能再选。返回两方声望真的动了多少 {阵营 id: 加减}
static func take(meta: MetaState, side: StringName, other: StringName, gain: int, lose: int, items: ItemDatabase) -> Dictionary:
	var out := {}
	var event := event_of(side, other)
	if meta == null or event == &"" or String(meta.sides.get(String(event), "")) != "":
		return out
	meta.sides[String(event)] = String(side)
	for move: Array in [[side, gain], [other, -lose]]:
		var got := Commissions.move_rep(meta, move[0], move[1], items)
		if got != 0:
			out[String(move[0])] = got
	return out


## 争 [param side] 和 [param other] 的那一则，记下的是不是帮了 [param side]
static func picked(meta: MetaState, side: StringName, other: StringName) -> bool:
	return meta != null and side != &"" and String(meta.sides.get(String(event_of(side, other)), "")) == String(side)


## ACH-02「两头不得罪」：遇到过几则。都遇到过、但是没帮哪一方的不到 [constant EVEN] 则，就停在差一则
static func even(meta: MetaState) -> int:
	var away := meta.sides.values().count("") if meta != null else 0
	return 0 if meta == null else mini(meta.sides.size(), ABOUT.size() if away >= EVEN else ABOUT.size() - 1)


## 存档里的记录：认识的事件、认识的一方才收
static func read(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for event: StringName in ABOUT:
			if (raw as Dictionary).has(String(event)):
				var side := String(raw[String(event)])
				out[String(event)] = side if (ABOUT[event]["sides"] as Array).has(StringName(side)) else ""
	return out


## 图鉴里的那几句：选过的一则一句
static func lines(meta: MetaState) -> Array[String]:
	var out: Array[String] = []
	for event: StringName in ABOUT if meta != null else {}:
		var side := String(meta.sides.get(String(event), ""))
		if side != "":
			out.append(UiText.t("side.%s.%s" % [event, side]))
	return out
#endregion


#region 局内
## 这一局的图上，以前帮的是不是 [param side]。隐藏区不算
static func helped(run: RunState, event: StringName, side: StringName) -> bool:
	return run != null and run.chapter != null and run.chapter.id == ABOUT[event]["chapter"] \
			and String(run.sides.get(String(event), "")) == String(side) and not run.in_hideout()


static func modify(run: RunState, ctx: RunContext) -> void:
	if run.sides.is_empty():
		return
	ctx.shop_remedy = helped(run, MEDICINE, &"legion")
	ctx.beast_spoils = helped(run, GROVE, &"hunters") and int(run.tally.get(BEAST_TALLY, 0)) < BEAST_FIGHTS
	if helped(run, STONE, &"envoy"):
		ctx.fair_stock += FORD_STOCK


## 休息完：废墟的休息点头一次多给一份纱布
static func rested(run: RunState, node: MapNode) -> void:
	if not helped(run, MEDICINE, &"greylamp") or node == null or bool(node.content.get(GIVEN, false)):
		return
	node.content[GIVEN] = true
	NatureGifts.give(run, run.items.get_def(REST_GIFT))


## 开了一次搜索：药圃的点多一件草药，最深一层的点稀有度高一档
static func search(run: RunState, session: SearchSession) -> void:
	if run == null or run.sides.is_empty() or session == null or session.node == null or not run.map.has_node(session.node.id):
		return
	var node := session.node
	if NodeEvents.effective_type(node) != &"search" or ChestPlacer.is_elite(node):
		return
	if helped(run, GROVE, &"growers") and not node.content.has(GIVEN) and in_garden(run.map, node):
		session.gift = HERB
	session.raise_tier = helped(run, PUMP, &"society") and _row(node) == deepest(run.map)


## 这个点在不在药圃里
static func in_garden(graph: MapGraph, node: MapNode) -> bool:
	var glades: Array = graph.layout_meta.get("glades", [])
	var row := _row(node)
	return row >= 0 and row < glades.size() and String((glades[row] as Dictionary).get("bias", "")) == HERB_BIAS


## 矿井最深的一层：首领守着的那一层不算
static func deepest(graph: MapGraph) -> int:
	var out := -1
	for id in graph.node_ids():
		var node := graph.get_node(id)
		if TURNS.has(node.type):
			out = maxi(out, _row(node))
	return out


## 矿井开局：最深一层多一处或者少一处资源点。在配事件之前，改过的点照新类型来
static func shape_map(run: RunState) -> void:
	var more := helped(run, PUMP, &"legion")
	if not more and not helped(run, PUMP, &"society"):
		return
	var row := deepest(run.map)
	var here: Array[MapNode] = []
	var kinds: Array = []
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if ResourceNodes.is_resource(node) and kinds.is_empty():
			kinds = ResourceNodes.kinds_of(node)
		if _row(node) == row and ResourceNodes.is_resource(node) != more and TURNS.has(node.type) and not run.map.entry_ids.has(id):
			here.append(node)
	if here.is_empty():
		return
	if not more:
		for key in ["search_kind", ResourceNodes.KEY, ResourceNodes.EXCLUDE]:
			here[0].content.erase(key)
		return
	here.sort_custom(func(a: MapNode, b: MapNode) -> bool:
		var ta := TURNS.find(a.type)
		var tb := TURNS.find(b.type)
		return ta < tb or (ta == tb and a.id < b.id))
	var spot := here[0]
	spot.type = &"search"
	for key in EnemyPlacer.CONTENT_KEYS:
		spot.content.erase(key)
	if kinds.is_empty():
		kinds = ["mine"]
	spot.content["search_kind"] = String(kinds[0])
	spot.content[ResourceNodes.KEY] = kinds.duplicate()


## 站上出生点以后：渡口看清对岸的两个点。先挑随机点（揭开是什么），不够再挑别的看不清的点。返回看清了哪几个
static func look_across(run: RunState) -> Array[int]:
	var out: Array[int] = []
	if not helped(run, STONE, &"cartographers"):
		return out
	var walls: Array = run.map.layout_meta.get("walls", [])
	if walls.is_empty():
		return out
	var river := int(walls[0])
	var here := int(run.map.get_node(run.travel.current_id).layout.get("col", river))
	var unread: Array[int] = []
	var dim: Array[int] = []
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if signi(int(node.layout.get("col", river)) - river) != -signi(here - river) or here == river:
			continue
		if NodeEvents.is_unread(node):
			unread.append(id)
		elif Weather.hidden(run, id) or NodeTooltip.hides_enemy(run, node):
			dim.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:far_bank" % run.run_seed)
	for pool: Array[int] in [unread, dim]:
		while out.size() < FAR_SEEN and not pool.is_empty():
			var id: int = pool.pop_at(rng.randi_range(0, pool.size() - 1))
			if NodeEvents.is_unread(run.map.get_node(id)):
				run.events.reveal(run.map.get_node(id))
			if run.weather == Weather.FOG:
				run.fog_seen[id] = true
			run.intel_seen[id] = true
			out.append(id)
	return out


static func _row(node: MapNode) -> int:
	return int(node.layout.get("row", -1))
#endregion
