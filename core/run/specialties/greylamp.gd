## 灰灯互助会 · 随行救护：从自己带的口粮里封存 1 份，仍占原格。本局第一次走到休息点时可以交给那里的伤员，
## 换一句路：下一处休息点或者撤离点在哪边。没给就一直封着，撤离时照常带回
extends SpecialtyEffect

const REST := &"rest"
const EXTRACT := &"extract"


func text_values() -> Dictionary:
	return {"count": 1}


func reserves() -> bool:
	return true


func can_reserve(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.has_tag(FoodModule.TAG) and FoodModule.is_edible(inst.def) and not inst.def.is_unique() \
		and inst.stack_count() == 1 and not inst.is_locked_by_player()


## 棋盘上封着的那一份
static func ration(run: RunState) -> ItemInstance:
	if run != null and run.board != null:
		for inst: ItemInstance in run.board.items():
			if inst.is_reserved():
				return inst
	return null


func start(m: SpecialtyModule) -> String:
	return "" if ration(m.run()) != null else UiText.t("spec.no_ration")


func wire(m: SpecialtyModule) -> void:
	var run := m.run()
	run.hooks.register(&"rescue_ready", func(node: MapNode, kind: StringName) -> bool:
		return can_give(run, node) and not SpecialtyRoute.find(run, kind, [node.id]).is_empty())
	run.hooks.register(&"rescue_give", func(node: MapNode, kind: StringName) -> bool: return not give(run, node, kind).is_empty())


func on_moved(m: SpecialtyModule, node: MapNode) -> void:
	if not m.data.has("rest") and NodeEvents.effective_type(node) == REST:
		m.data["rest"] = node.id


## 现在能不能把口粮给出去：第一次走到的那个休息点、口粮还在、还没给过
static func can_give(run: RunState, node: MapNode) -> bool:
	var m := SpecialtyModule.of(run)
	return m != null and m.faction == &"greylamp" and node != null and not m.data.has("given") and NodeEvents.effective_type(node) == REST \
		and int(m.data.get("rest", node.id)) == node.id and ration(run) != null


## 交给伤员，问 [param kind]（rest / extract）在哪边。没有那种点就不收口粮，返回空
static func give(run: RunState, node: MapNode, kind: StringName) -> Dictionary:
	if not can_give(run, node):
		return {}
	var hint := SpecialtyRoute.find(run, kind, [node.id])
	if hint.is_empty():
		return {}
	var m := SpecialtyModule.of(run)
	run.board.remove(ration(run).uid)
	run.refresh_encumbrance()
	m.data["rest"] = node.id
	m.data["given"] = String(kind)
	SpecialtyRoute.point(m, hint)
	if CommissionModule.of(run) != null:
		CommissionModule.of(run).on_meal_given()     # NOTE-02：救护交付也算「留给晚到的人」
	return hint


func rows(m: SpecialtyModule) -> Array[Dictionary]:
	var it := ration(m.run())
	if it == null or m.data.has("given"):
		return []
	return [{"name": UiText.t("spec.ration_kept"), "side": Names.of(it.def), "def": UiText.t("spec.ration_tip")}]
