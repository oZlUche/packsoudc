## FACTION-04（docs/plans/2026-12-15-faction-rewards.md 第一节）：地图协会 50、75、100 声望的三项。
##
## - 地貌图例（50，`terrain_legend`）：挑出生点时多写一行旁边各是什么点；随机点仍写未知，不碰战利品、敌人和猎手。
## - 沿途补绘（75，`road_sketch`）：局内的那一半在 [RoadSketchModule]。
## - 第二份底图（100，`second_map`）：同一次出征前固定两份地图二选一，回来一次才换新的一对；预设图没有。
class_name AtlasPerks
extends RefCounted

const FACTION := &"cartographers"
const LEGEND := &"terrain_legend"
const SKETCH := &"road_sketch"
const SECOND := &"second_map"
## 生成地图用的种子（[member RunState.module_inputs]）：选了第二份底图才有，别的随机仍按这一局的种子
const MAP_SEED := &"map_seed"

const PAIR := "atlas"


static func has(meta: MetaState, effect: StringName) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), effect)


## 出生点 [param id] 旁边各类点有几个：{类型: 数}。路口不算点，穿过去接着数
static func near(graph: MapGraph, id: int) -> Dictionary:
	var out := {}
	if graph == null or not graph.has_node(id):
		return out
	var seen := {id: true}
	var queue: Array[int] = graph.neighbors(id)
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if seen.has(at):
			continue
		seen[at] = true
		var node := graph.get_node(at)
		if node.type == &"junction":
			queue.append_array(graph.neighbors(at))
			continue
		var kind := &"resource" if ResourceNodes.is_resource(node) else node.type
		out[kind] = int(out.get(kind, 0)) + 1
	return out


## 能不能二选一：声望到了、这张图是生成的
static func can_choose(meta: MetaState, chapter: ChapterDef) -> bool:
	return has(meta, SECOND) and chapter != null and chapter.map_source != null and chapter.map_source.mode == MapSource.Mode.RANDOM


## 第二份底图的种子；[param second] = false 就是原来那份
static func seed_of(run_seed: int, second: bool) -> int:
	return absi(hash("%d:second_map" % run_seed)) % 1000000 if second else run_seed


## 这一次出征前固定的种子：没出去过就一直是它，取消、重进都不变。第一次问的时候定下来（要存档，返回 true 的那次才写过）
static func pin_seed(meta: MetaState, fresh: int) -> bool:
	var now := int(meta.commissions.perks.get(LogisticsDeals.RETURNS, 0))
	var pair: Dictionary = meta.commissions.perks.get(PAIR, {})
	if int(pair.get("at", -1)) == now:
		return false
	meta.commissions.perks[PAIR] = {"at": now, "seed": fresh}
	return true


static func pinned_seed(meta: MetaState) -> int:
	return int((meta.commissions.perks.get(PAIR, {}) as Dictionary).get("seed", 0))


## 两份底图的首领是同一个：第二份 [param run] 的核心照第一份 [param first] 的配置来（地方不同，人和配装一样）
static func same_boss(run: RunState, first: RunState) -> void:
	var here := _cores(run)
	var there := _cores(first)
	for i in mini(here.size(), there.size()):
		here[i].content = there[i].content.duplicate(true)
		if not first.core_reward.is_empty() and int(first.core_reward["node"]) == there[i].id:
			run.core_reward = CoreRewards.selected(run, here[i])
		if first.sign_node == there[i].id:
			run.sign_node = here[i].id
			run.sign_enemy = first.sign_enemy


static func _cores(run: RunState) -> Array[MapNode]:
	var out: Array[MapNode] = []
	for id in run.map.node_ids() if run != null and run.map != null else []:
		if run.map.get_node(id).type == &"core":
			out.append(run.map.get_node(id))
	return out
