## FACTION-01：这一局带的阵营专精（[Specialties]）。只有带了才装 —— 不带专精的局没有这个模块，存档也没有这一键。
## 自己只管存、转发和借箱子的结算；做什么都在各方的 [SpecialtyEffect] 里。进度跟这一局的存档走（`modules.specialty`）
class_name SpecialtyModule
extends RunModule

const ID := &"specialty"

## 状态那几行变了（开局、救了人、装了箱）
signal updated()

var faction: StringName = &""
## 出征时挑的那一种（勘探员：rest / resource / shop）
var pick: StringName = &""
## 效果自己记的东西，只放存得进 JSON 的
var data: Dictionary = {}
var started := false
## 指过的路 [{"kind", "from", "to", "steps"}]（[SpecialtyRoute]）：界面按图上的位置写成方位
var hints: Array[Dictionary] = []


static func of(state: RunState) -> SpecialtyModule:
	return state.module(ID) as SpecialtyModule if state != null else null


## 这一局要不要装：带了专精（[member RunState.module_inputs]），或者存档里有
static func wanted(state: RunState) -> bool:
	return state.modules_saved.has(String(ID)) or not state.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func run() -> RunState:
	return _run


func effect() -> SpecialtyEffect:
	return Specialties.effect_of(faction) if faction != &"" else null


func install(state: RunState) -> void:
	if state == null:
		return
	_run = state
	if faction == &"":
		var input := state.module_input(ID)
		faction = StringName(String(input.get("faction", "")))
		pick = StringName(String(input.get("pick", "")))
	if state.travel != null and not state.travel.moved.is_connected(_on_moved):
		state.travel.moved.connect(_on_moved)
	if state.events != null and not state.events.search_opened.is_connected(_on_search_opened):
		state.events.search_opened.connect(_on_search_opened)
	if effect() != null:
		effect().wire(self)


## 开局站上出生点之后叫一次（[method GameFlow.begin]）；读档不会再叫。返回做不成的原因
func start() -> String:
	if started or effect() == null:
		return ""
	var why := effect().start(self)
	if why == "":
		started = true
		updated.emit()
	return why


func add_hint(hint: Dictionary) -> void:
	if not hint.is_empty():
		hints.append(hint)
		updated.emit()


func _on_moved(intent: MoveIntent, _first: bool) -> void:
	if not paused and _run != null and _run.map != null and _run.map.has_node(intent.to_id) and effect() != null:
		effect().on_moved(self, _run.map.get_node(intent.to_id))


func _on_search_opened(node: MapNode, session: SearchSession) -> void:
	if not paused and session != null and not session.detached and effect() != null:
		effect().on_search(self, node, session)


func rows() -> Array[Dictionary]:
	if effect() == null:
		return []
	return effect().rows(self)


func actions(inst: ItemInstance) -> Array[Dictionary]:
	if effect() == null or inst == null or paused:
		return []
	return effect().actions(self, inst)


func tip(inst: ItemInstance) -> String:
	return effect().tip(self, inst) if effect() != null else ""


## 结算：撤离时借来的箱子兑成什么（[method RunResult.settle]）。模块关着也照样还原 —— 封进去的本来就是玩家的东西
static func redeem(state: RunState, box: ItemInstance) -> Array[ItemInstance]:
	if state == null or not LoanCase.is_loan(box) or not LoanCase.is_filled(box):
		return []
	var m := state.modules.get(ID) as SpecialtyModule
	if m != null and m.effect() != null:
		return m.effect().redeem(state, box)
	return LoanCase.members(box, state.items)


func to_dict() -> Dictionary:
	return {"faction": String(faction), "pick": String(pick), "started": started, "data": data.duplicate(true), "hints": hints.duplicate(true)}


func restore(d: Dictionary) -> void:
	faction = StringName(String(d.get("faction", "")))
	pick = StringName(String(d.get("pick", "")))
	started = bool(d.get("started", false))
	data = MapGraph.normalize(d.get("data", {}))
	hints.clear()
	for h in d.get("hints", []):
		if h is Dictionary:
			hints.append(MapGraph.normalize(h))


func dispose() -> void:
	if _run != null and _run.travel != null and _run.travel.moved.is_connected(_on_moved):
		_run.travel.moved.disconnect(_on_moved)
	if _run != null and _run.events != null and _run.events.search_opened.is_connected(_on_search_opened):
		_run.events.search_opened.disconnect(_on_search_opened)
	super()
