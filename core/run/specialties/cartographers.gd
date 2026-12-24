## 地图协会 · 勘探员：出发时挑休息点、资源点、商店里的一种，开局就知道最近一个在哪边。
## 代价：本局第一个普通搜索点少一次基础搜索，最少留 1 次。没有目标、没有可扣的次数就不能选
extends SpecialtyEffect

const FEWER := 1
const PICKS: Array[StringName] = [&"rest", &"resource", &"shop"]


func text_values() -> Dictionary:
	return {"fewer": FEWER}


func picks() -> Array[StringName]:
	return PICKS


func pick_label(p: StringName) -> String:
	return UiText.t("spec.kind_%s" % p)


## 普通搜索点：不是资源点、没写死次数
static func is_plain_search(node: MapNode) -> bool:
	return node != null and NodeEvents.effective_type(node) == &"search" and not ResourceNodes.is_resource(node) and not node.content.has("search_max") and not PuzzleSpot.on(node)


static func deductible(graph: MapGraph, rules: NodeRules) -> bool:
	if rules != null and (rules.search == null or rules.search.max_searches < 2):
		return false
	return graph == null or graph.node_ids().any(func(id: int) -> bool:
		var n := graph.get_node(id)
		return is_plain_search(n) and not n.is_visited())


func why(ctx: Dictionary, p: StringName) -> String:
	if not deductible(ctx.get("graph"), ctx.get("rules")):
		return UiText.t("spec.no_search")
	if p != &"" and not SpecialtyRoute.may_have(ctx.get("graph"), p):
		return UiText.t("spec.no_target") % pick_label(p)
	return ""


func start(m: SpecialtyModule) -> String:
	var run := m.run()
	if not PICKS.has(m.pick) or not deductible(run.map, run.events.rules if run.events != null else null):
		return UiText.t("spec.no_search")
	var hint := SpecialtyRoute.find(run, m.pick)
	if hint.is_empty():
		return UiText.t("spec.no_target") % pick_label(m.pick)
	SpecialtyRoute.point(m, hint)
	return ""


## 第一个普通搜索点记下来：再进同一个点还是少这一次，别的点照旧
func on_search(m: SpecialtyModule, node: MapNode, session: SearchSession) -> void:
	if not is_plain_search(node):
		return
	if not m.data.has("paid"):
		m.data["paid"] = node.id
	if int(m.data["paid"]) == node.id:
		session.fewer_searches += FEWER
