## 一次背包试摆。快照只有棋盘，未在棋盘上的原件即暂存。所有落点先在副本上验证。
extends RefCounted

var board: GridInventory
var original: Dictionary
var reason := ""
var _run: RunState
var _items := {}
var _history: Array[GridInventory] = []
var _checkpoint: Dictionary
var _closed := false
## P04「试试留空」：演示用的草稿局（[EmptySlotDemo]）—— 不留检查点、[method confirm] 一律拒绝，演示布局绝不提交
var sandbox := false


func _init(run: RunState, p_sandbox := false) -> void:
	_run = run
	sandbox = p_sandbox
	_checkpoint = {} if sandbox else run.to_dict().duplicate(true)
	for inst: ItemInstance in run.board.items() + run.storage.items():
		_items[inst.uid] = inst
	board = run.board.layout_copy()
	original = measure()


func item(uid: int) -> ItemInstance:
	return _items.get(uid)


func bench() -> Array:
	return _items.keys().filter(func(uid): return not board.has_item(uid))


func outgoing(target: GridInventory = board) -> Array:
	var result := []
	for inst: ItemInstance in _run.board.items():
		if not target.has_item(inst.uid):
			result.append(inst.uid)
	return result


func _refuse(key: String) -> GridInventory:
	reason = key
	return null


## 空位整组平移。单件允许挤占，整包使用正式的局部坐标与跨包脱落规则。
func preview(uid: int, at: Vector2i, rot: int, group: Array[int] = [], park := false) -> GridInventory:
	reason = ""
	if _closed or not _items.has(uid):
		return _refuse("trial.stale")
	var next := board.layout_copy()
	var lead := next.get_item(uid)
	if lead == null:
		if park or not group.is_empty():
			return _refuse("trial.invalid")
		lead = item(uid).layout_copy()
	elif next.is_locked(uid):
		return _refuse("trial.locked")
	if not group.is_empty():
		if not group.has(uid) or rot != lead.rotation:
			return _refuse("trial.group")
		var moved: Array[ItemInstance] = []
		var delta := at - lead.origin
		for member in group:
			var part := next.get_item(member)
			if part == null or next.acts_as_bag(part.def) or next.is_locked(member):
				return _refuse("trial.locked")
			moved.append(next.remove(member))
		if not park:
			for part in moved:
				part.container_id = next.id
				if not next.place(part, part.origin + delta, part.rotation):
					return _refuse("trial.group")
	elif next.acts_as_bag(lead.def):
		var payload := next.detach_bag(uid) if next.has_item(uid) else {}
		if not park:
			var hits: Array[int] = []
			for cell in lead.def.cells_rotated(rot):
				var owner_uid := next.bag_at(at + cell)
				if owner_uid != GridInventory.EMPTY_UID and not hits.has(owner_uid):
					hits.append(owner_uid)
			if hits.size() == 1:
				if next.keeps(hits[0]) or not next.replace_bag(hits[0], lead, payload, at, rot).ok:
					return _refuse("trial.invalid")
			elif payload.is_empty():
				if not next.place(lead, at, rot):
					return _refuse("trial.invalid")
			elif not next.attach_bag_shedding(payload, at, rot).ok:
				return _refuse("trial.invalid")
	else:
		if next.has_item(uid):
			next.remove(uid)
			lead.container_id = next.id
		if not park:
			if next.any_locked(next.displaced_by(lead.def, at, rot)):
				return _refuse("trial.locked")
			if not next.place(lead, at, rot) and next.place_displacing(lead, at, rot) == null:
				return _refuse("trial.invalid")
	for inst: ItemInstance in board.items():
		if not next.has_item(inst.uid) and board.keeps(inst.uid):
			return _refuse("trial.locked")
	if _run.storage.capacity > 0 and _items.size() - next.item_count() > _run.storage.capacity:
		return _refuse("trial.full")
	return next


## P04 返修（Codex 7d45d69db）：这一次试摆里有没有**成功改变过布局**（撤销不清；放回原样、被拒的拖放不算）。
## 「试试留空」演示按它判「真摆过」，和用哪种方式关窗无关
var changed_once := false


func move(uid: int, at: Vector2i, rot: int, group: Array[int] = [], park := false) -> bool:
	var next := preview(uid, at, rot, group, park)
	if next == null:
		return false
	if not changed_once and JSON.stringify(next.to_dict()) != JSON.stringify(board.to_dict()):
		changed_once = true
	_history.append(board)
	board = next
	return true


func undo() -> bool:
	if _closed or _history.is_empty():
		return false
	board = _history.pop_back()
	reason = ""
	return true


## 只读借用编译所需的局内条件，单独统计套装。不开新局，不装模块，不绑定实物信号。
func measure(target: GridInventory = board) -> Dictionary:
	var context := RunState.new()
	for key in [&"run_seed", &"travel", &"items", &"sets", &"chapter", &"difficulty", &"character",
			&"player_baseline", &"encumbrance", &"modules", &"meta_buffs", &"buff_defs", &"selected_faith",
			&"faith_defs", &"faith_power", &"vitality"]:
		context.set(key, _run.get(key))
	context.mod08 = _run.mod08.duplicate(true)     # MOD-10：试摆按本趟物品构筑开关编译（独行、词条效果等），只读拷贝
	context.board = target
	context._bind_tracker()
	var spec := context.compile_player(true)
	var stamina := StaminaEstimate.of(spec)
	var free := target.free_cell_count()
	var usable := target.usable_cell_count()
	var totals := {"hp": StatMath.to_float(spec.max_hp), "weight": context.carry_weight(),
		"used": usable - free, "free": free, "fill": 100.0 * (usable - free) / maxi(1, usable),
		"cost": stamina.cost, "regen": stamina.regen}
	var runtime := CombatantRuntime.from_spec(spec, 0)
	var unit := {}
	for key in runtime.base.keys():
		unit[key] = runtime.stat(key)
	var values := {}
	var links := {}
	var conditions := {}
	for it in spec.items:
		# 虚拟拳头没有仓库身份，比较时单列在空编号下。
		var uid := ItemInstance.NONE if it.def_id == SkillMomentumPerk.FIST_ID else it.source_uid
		var stats := {}
		for key in it.stats.keys():
			stats[key] = it.stats.total_of(key)
		values[uid] = stats
		for other in it.linked_uids + it.above:
			if (it.source_uid < other or it.above.has(other)) and item(other) != null:
				links[["adj", mini(it.source_uid, other), maxi(it.source_uid, other)]] = true
		for rule in it.rules:
			var line := Glossary.rule_text(rule)
			if not line.is_empty():
				conditions.get_or_add(uid, []).append(line)
	for feeder in spec.loads:
		links[["load", feeder, spec.loads[feeder]]] = true
	for inst: ItemInstance in target.items():
		var bag := target.bag_of(inst.uid)
		if bag != GridInventory.EMPTY_UID:
			links[["bag", inst.uid, bag]] = true
	if context.tracker != null:
		for id in context.tracker.tracked_ids():
			for tier in context.tracker.active_tiers(id):
				links[["set", id, tier.pieces]] = true
		context.tracker.bind(null)
	return {"totals": totals, "unit": unit, "values": values, "links": links, "conditions": conditions}


## 仅在原局未变、没有外部交易时提交。逐件保留真实引用，整盘重排不重发置入事件。
func confirm() -> bool:
	if sandbox:
		reason = "trial.demo_refuse"
		return false
	if _closed or _run.is_over() or _run.events.current_shop != null or _run.to_dict() != _checkpoint:
		reason = "trial.stale"
		return false
	var live := _run.board
	var ground := _run.storage
	var ordered := board.bags()
	for inst: ItemInstance in board.items():
		if not board.acts_as_bag(inst.def):
			ordered.append(inst)
	var check := live.layout_copy()
	check.clear()
	for copy: ItemInstance in ordered:
		var real := item(copy.uid)
		if real == null or real.def != copy.def or real.state != copy.state or not check.place(real.layout_copy(), copy.origin, copy.rotation):
			reason = "trial.invalid"
			return false
	var leaving := outgoing()
	var entering: Array[ItemInstance] = []
	for uid in _items:
		var actual := live.get_item(uid) if live.has_item(uid) else ground.get_item(uid)
		if actual != item(uid) or (live.keeps(uid) and not board.has_item(uid)):
			reason = "trial.stale"
			return false
		if board.has_item(uid) and ground.has_item(uid):
			entering.append(actual)
	if not ground.room_for(leaving.size() - entering.size()):
		reason = "trial.full"
		return false
	_closed = true
	if board.to_dict() == live.to_dict():
		return true
	live.begin_batch()
	ground.begin_batch()
	for inst in entering:
		ground.remove(inst.uid)
	live.clear()
	for uid in leaving:
		ground.admit(item(uid))
	for copy: ItemInstance in ordered:
		var real := item(copy.uid)
		real.container_id = live.id
		real.placed_seq = copy.placed_seq
		live.place(real, copy.origin, copy.rotation)
	live.place_seq = board.place_seq
	live.end_batch()
	ground.end_batch()
	for inst in entering:
		live.placed.emit(inst)
	return true


## 本次出征的一份布局。只记位置和身份，不复制装备状态，不写入存档。
func remember_layout() -> bool:
	if sandbox or _closed or board.item_count() == 0:
		return false
	var slots := []
	for inst: ItemInstance in board.items():
		slots.append({"uid": inst.uid, "kind": inst.def.id, "at": inst.origin, "rot": inst.rotation})
	_run.set_meta(&"trial_blueprint", slots)
	return true


func recall_layout(allow_same: bool) -> bool:
	reason = "trial.stale"
	if sandbox or _closed or _run.is_over() or _run.events.current_shop != null or _run.to_dict() != _checkpoint:
		return false
	var slots: Array = _run.get_meta(&"trial_blueprint", [])
	var catalog := {}
	for inst: ItemInstance in _items.values():
		catalog[inst.uid] = inst.def.id
	var matched := preload("res://core/run/blueprint_match.gd").match_slots(slots, catalog, allow_same)
	reason = "trial.invalid"
	if matched.is_empty():
		return false
	var next := preload("res://core/run/blueprint_grid.gd").rebuild(board, _items, slots, matched, _run.storage.capacity)
	if next == null:
		return false
	reason = ""
	if next.to_dict() != board.to_dict():
		_history.append(board)
		board = next
		changed_once = true
	return true
