## FACTION-01、FACTION-HIRE：这一趟雇的几项阵营专精（[Specialties]），一项一份进度（[SpecialtySlot]）。只有雇了才装 ——
## 一项都没雇的局没有这个模块，存档也没有这一键。
## 自己只管存、转发和借箱子的结算；做什么都在各方的 [SpecialtyEffect] 里。进度跟这一局的存档走（`modules.specialty`）
class_name SpecialtyModule
extends RunModule

const ID := &"specialty"
const OLD_BOXES: Array[StringName] = [&"legion_toolbox", &"envoy_crate", &"growers_seedbag", &"society_case", &"pantheon_pilgrim_book"]
const Legion := preload("res://core/run/specialties/legion.gd")

## 状态那几行变了（开局、救了人、装了箱）
signal updated()

## 按选的先后（显示用）；效果一律按委托簿的先后做（[method ordered]），换个选法结果不变
var slots: Array[SpecialtySlot] = []
## 最后指出来的那条路，不管是哪一项指的；不进存档
var newest: Dictionary = {}
## 那条是玩家问来的，不是走一步自己换的：条数没变也要说一句
var asked := false
var _moving := false
## 指过的路，各项合在一起；两项指着同一处的只留一条
var hints: Array[Dictionary]:
	get:
		var out: Array[Dictionary] = []
		for s in slots:
			for h in s.hints:
				if not out.any(func(o: Dictionary) -> bool: return o["kind"] == h["kind"] and int(o["to"]) == int(h["to"])):
					out.append(h)
		return out


static func of(state: RunState) -> SpecialtyModule:
	return state.module(ID) as SpecialtyModule if state != null else null


## 这一局雇的 [param faction] 那一项（没雇、模块停着 = null）
static func slot_of(state: RunState, faction: StringName) -> SpecialtySlot:
	var m := of(state)
	return m.slot(faction) if m != null else null


## 这一局要不要装：雇了专精（[member RunState.module_inputs]），或者存档里有
static func wanted(state: RunState) -> bool:
	return state.modules_saved.has(String(ID)) or not state.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func slot(faction: StringName) -> SpecialtySlot:
	for s in slots:
		if s.faction == faction:
			return s
	return null


## 做得了事的几项，按委托簿的先后
func ordered() -> Array[SpecialtySlot]:
	var out: Array[SpecialtySlot] = []
	for f in Specialties.factions():
		var s := slot(f.id)
		if s != null and s.effect() != null:
			out.append(s)
	return out


func install(state: RunState) -> void:
	if state == null:
		return
	_run = state
	if slots.is_empty():
		for h: Dictionary in state.module_input(ID).get("hires", []):
			var s := SpecialtySlot.make(StringName(String(h["faction"])), StringName(String(h.get("pick", ""))))
			s.input = h
			slots.append(s)
	if state.travel != null and not state.travel.moved.is_connected(_on_moved):
		state.travel.moved.connect(_on_moved)
	if state.events != null and not state.events.search_opened.is_connected(_on_search_opened):
		state.events.search_opened.connect(_on_search_opened)
	if state.events != null and not state.events.shop_opened.is_connected(_on_shop_opened):
		state.events.shop_opened.connect(_on_shop_opened)
	for s in slots:
		s._run = state
		if not s.updated.is_connected(_on_slot_updated):
			s.updated.connect(_on_slot_updated)
			s.pointed.connect(_on_pointed)
	_tidy_old()
	for s in ordered():
		s.effect().wire(s)


func _on_pointed(hint: Dictionary) -> void:
	newest = hint
	asked = not _moving


func _on_slot_updated() -> void:
	updated.emit()


## 旧档（专精还要借箱子、封口粮的时候存的局）：空箱子收走，封着的口粮解封。装着东西的箱子留着，撤离时原样还（[method redeem]）
func _tidy_old() -> void:
	if not slots.any(func(s: SpecialtySlot) -> bool: return s.started) or _run.board == null:
		return
	for inst: ItemInstance in _run.board.items().duplicate():
		if OLD_BOXES.has(inst.def.id) and LoanCase.is_loan(inst) and not LoanCase.is_filled(inst):
			_run.board.remove(inst.uid)
		elif inst.is_reserved():
			inst.state.erase(ItemInstance.RESERVED_KEY)


## 开局站上出生点之后叫一次（[method GameFlow.begin]）；读档不会再叫。返回做不成的原因（写明是哪一项）
func start() -> String:
	for s in ordered():
		if s.started:
			continue
		var why := s.effect().start(s)
		if why != "":
			return Specialties.blame(s.faction, why)
		s.started = true
		updated.emit()
	return ""


## 最近指出来的那条路（刚读档、还没指过新的 = 记着的最后一条）
func latest() -> Dictionary:
	if not newest.is_empty() and slots.any(func(s: SpecialtySlot) -> bool: return s.hints.has(newest)):
		return newest
	var all := hints
	return all[-1] if not all.is_empty() else {}


func _on_moved(intent: MoveIntent, _first: bool) -> void:
	if not paused and _run != null and _run.map != null and _run.map.has_node(intent.to_id):
		_moving = true
		for s in ordered():
			s.effect().on_moved(s, _run.map.get_node(intent.to_id))
		_moving = false


func _on_search_opened(node: MapNode, session: SearchSession) -> void:
	if not paused and session != null and not session.detached:
		for s in ordered():
			s.effect().on_search(s, node, session)


func _on_shop_opened(_node: MapNode, session: ShopSession) -> void:
	if not paused and session != null:
		for s in ordered():
			s.effect().on_shop(s, session)


## 打赢了、尸体还没交出去
func on_loot(node: MapNode, corpse: GridInventory) -> void:
	if not paused:
		for s in ordered():
			s.effect().on_loot(s, node, corpse)


func altar_perks() -> Array[FaithPerk]:
	var out: Array[FaithPerk] = []
	if not paused:
		for s in ordered():
			out.append_array(s.effect().altar_perks(s))
	return out


func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in slots:
		if s.effect() != null:
			out.append_array(s.effect().rows(s))
	return out


func actions(inst: ItemInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if inst != null and not paused:
		for s in ordered():
			out.append_array(s.effect().actions(s, inst))
	return out


## 封着什么只写一遍：头一项说得出的
func tip(inst: ItemInstance) -> String:
	for s in ordered():
		var line := s.effect().tip(s, inst)
		if line != "":
			return line
	return ""


## 结算：撤离时借来的箱子兑成什么（[method RunResult.settle]）。模块关着也照样还原 —— 封进去的本来就是玩家的东西
static func redeem(state: RunState, box: ItemInstance) -> Array[ItemInstance]:
	if state == null or not LoanCase.is_loan(box) or not LoanCase.is_filled(box):
		return []
	var out := LoanCase.members(box, state.items)
	var m := state.modules.get(ID) as SpecialtyModule
	for s in (m.slots if m != null else [] as Array[SpecialtySlot]):
		var old := state.items.get_def(StringName(String(s.data["swap"]))) if s.data.get("swap") is String else null
		for it in out:
			if old != null and old.rarity == it.def.rarity:
				it.def = old     # 旧档：种袋、封盒里已经选好换成另一种的，照选的给
	return out


## 撤离时另外多得的东西（采种人、标本研究），每次现造。[param only] = 只算这一项的。
## 随队工匠捆着的先拆开算：捆里每件的编号和来历都在，捆不捆得的一样多
static func extras(state: RunState, only: SpecialtySlot = null) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var m := of(state)
	if m == null or state.board == null:
		return out
	var from: Array[SpecialtySlot] = m.ordered()
	if only != null:
		from = [only]
	for inst in _units(state):
		for s in from:
			var def := s.effect().extra_of(s, inst)
			for i in (inst.stack_count() if def != null else 0):
				out.append(ItemInstance.create(def, 0))
	return out


static func _units(state: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in state.board.items():
		if Legion.is_bundle(inst):
			out.append_array(LoanCase.members(inst, state.items))
		elif not inst.is_issued() and not inst.is_pinned() and not state._merchant_owns(inst.uid):
			out.append(inst)
	return out


func to_dict() -> Dictionary:
	return {"slots": slots.map(func(s: SpecialtySlot) -> Dictionary: return s.to_dict())}


## 旧档一局只有一项，那几个键直接摆在外层：转成一份，进度原样
func restore(d: Dictionary) -> void:
	slots.clear()
	for row in d.get("slots", [d] if d.has("faction") else []):
		if row is Dictionary and String(row.get("faction", "")) != "":
			slots.append(SpecialtySlot.from_dict(row))


func dispose() -> void:
	if _run != null and _run.travel != null and _run.travel.moved.is_connected(_on_moved):
		_run.travel.moved.disconnect(_on_moved)
	if _run != null and _run.events != null and _run.events.search_opened.is_connected(_on_search_opened):
		_run.events.search_opened.disconnect(_on_search_opened)
	if _run != null and _run.events != null and _run.events.shop_opened.is_connected(_on_shop_opened):
		_run.events.shop_opened.disconnect(_on_shop_opened)
	for s in slots:
		s._run = null
	super()
