## 灰灯互助会 · 随行救护：每个休息点都能帮那里的伤员一次。问出下一处休息点或者撤离点在哪边，再得 1 份口粮
## （掉在地上，和别的事件给东西一样，由 [RescueGive] 发）
extends SpecialtyEffect

const REST := &"rest"
## 帮过的休息点（点号）
const HELPED := "helped"


func text_values() -> Dictionary:
	return {"count": 1}


func wire(m: SpecialtyModule) -> void:
	var run := m.run()
	run.hooks.register(&"rescue_ready", func(node: MapNode, kind: StringName) -> bool:
		return can_help(run, node) and not SpecialtyRoute.find(run, kind, [node.id]).is_empty())
	run.hooks.register(&"rescue_give", func(node: MapNode, kind: StringName) -> bool: return not help(run, node, kind).is_empty())


static func can_help(run: RunState, node: MapNode) -> bool:
	var m := SpecialtyModule.of(run)
	return m != null and not m.paused and m.faction == &"greylamp" and node != null and NodeEvents.effective_type(node) == REST \
		and not (m.data.get(HELPED, []) as Array).any(func(id: Variant) -> bool: return int(id) == node.id)


## 帮伤员，问 [param kind]（rest / extract）在哪边。没有那种点返回空
static func help(run: RunState, node: MapNode, kind: StringName) -> Dictionary:
	if not can_help(run, node):
		return {}
	var hint := SpecialtyRoute.find(run, kind, [node.id])
	if hint.is_empty():
		return {}
	var m := SpecialtyModule.of(run)
	(m.data.get_or_add(HELPED, []) as Array).append(node.id)
	m.hints = m.hints.filter(func(h: Dictionary) -> bool: return h["kind"] != hint["kind"])     # 同一种只留最新问来的
	SpecialtyRoute.point(m, hint)
	if CommissionModule.of(run) != null:
		CommissionModule.of(run).on_meal_given()     # NOTE-02：救护也算「留给晚到的人」
	return hint
