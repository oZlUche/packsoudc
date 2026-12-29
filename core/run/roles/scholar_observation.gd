## 学者首段的双地点回退。调用方先校验记录板、正式出征与地图适用范围。
class_name ScholarObservation
extends RefCounted

const KEY := "scholar_observation_nodes"
const REQUIRED := 2
const REWARD_XP := 10


## 只记录完成的普通搜索。用本图既有的局内状态存节点，返回本次应结算的基础经验。
static func record(map: MapGraph, session: SearchSession, result: Dictionary) -> int:
	if map == null or session == null or session.node == null:
		return 0
	var node := session.node
	if session.kind != SearchSession.KIND_SEARCH or session.detached or not session.only_tags.is_empty():
		return 0
	if map.get_node(node.id) != node or NodeEvents.effective_type(node) != &"search":
		return 0
	if session.searches_done < 1 or not result.has("encounter") or not result["encounter"].is_empty():
		return 0
	var observed: Array = map.layout_meta.get(KEY, [])
	if observed.size() >= REQUIRED or node.id in observed:
		return 0
	observed.append(node.id)
	map.layout_meta[KEY] = observed
	return REWARD_XP if observed.size() == REQUIRED else 0
