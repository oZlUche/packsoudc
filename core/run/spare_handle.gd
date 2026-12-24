## TECH-NEW-01【换柄】在休息点怎么做：能折、能装、能卸哪件，放哪，柄去哪。武器变长变短本身在 [HandleShape]
class_name SpareHandle
extends HandleShape


#region 在休息点
## 这一次休息的记号；不在休息点 = 空。再走到一处休息点（同一处也算）就是下一次
static func rest_key(run: RunState) -> String:
	if run == null or run.phase != RunState.Phase.ON_MAP or KnackModule.level_of(run, KnackModule.HANDLE) <= 0 or not run.events.pending_battle.is_empty():
		return ""
	var node := run.current_node()
	return "%d:%d" % [run.run_seed, run.travel.history.size()] if node != null and NodeEvents.effective_type(node) == &"rest" else ""


## 包里、地上有没有一根柄
static func spare(run: RunState) -> ItemInstance:
	for c: ItemContainer in [run.board, run.storage]:
		for inst: ItemInstance in c.items():
			if inst.def.id == ITEM:
				return inst
	return null


## 这件武器现在能做什么：[code][{"act": "cut" / "back" / "fit" / "off", "why": 文案键或空}, …][/code]
static func choices(run: RunState, inst: ItemInstance) -> Array:
	var key := rest_key(run)
	if key == "" or not weapon_ok(inst) or run.board.get_item(inst.uid) != inst:
		return []
	var why := "handle.stack" if BoardStack.in_stack(run.board, inst.uid) else ""
	var two := KnackModule.level_of(run, KnackModule.HANDLE) >= 2
	var by := by_of(inst)
	if by != 0:
		if why == "" and String((inst.state[KEY] as Dictionary)["at"]) == key:
			why = "handle.next_rest"
		if why == "" and by == CUT and two and spare(run) == null:
			why = "handle.none"
		if why == "" and by == CUT and _spot(run, inst, plain(inst.def)).is_empty():
			why = "handle.room"
		return [{"act": "back" if by == CUT else "off", "why": why}]
	var out := [{"act": "cut", "why": why}]
	if two and spare(run) != null:
		if why == "" and _spot(run, inst, _sized(inst.def, ADD)).is_empty():
			why = "handle.room"
		out.append({"act": "fit", "why": why})
	return out


## 换成 [param def] 以后放哪：先原地伸缩，再找别处。要用掉的那根柄占的格子当空的。没地方 = 空
static func _spot(run: RunState, inst: ItemInstance, def: ItemDef) -> Dictionary:
	var trial := run.board.layout_copy()
	trial.remove(inst.uid)
	var stick := spare(run) if def.shape.cell_count() > inst.def.shape.cell_count() else null
	if stick != null and trial.has_item(stick.uid):
		trial.remove(stick.uid)
	var step := Vector2i.RIGHT if inst.size().x > inst.size().y else Vector2i.DOWN
	for at: Vector2i in [inst.origin, inst.origin - step, inst.origin + step]:
		if trial.can_place_def(def, at, inst.rotation):
			return {"at": at, "rot": inst.rotation}
	var free := trial.find_first_fit(def)
	return {"at": free["origin"], "rot": int(free["rotation"])} if free["found"] else {}


## 做一样；成了返回说给玩家的那句，不成 = 空
static func act(run: RunState, inst: ItemInstance, what: String) -> String:
	var found := choices(run, inst).filter(func(c: Dictionary) -> bool: return c["act"] == what and c["why"] == "")
	if found.is_empty():
		return ""
	var two := KnackModule.level_of(run, KnackModule.HANDLE) >= 2
	var target := plain(inst.def)
	if what in ["cut", "fit"]:
		target = _sized(inst.def, CUT if what == "cut" else ADD)
	var to := _spot(run, inst, target)
	if to.is_empty():
		return ""
	var was := {}
	for c in inst.cells():
		was[inst.origin + c] = true
	var stick := spare(run) if two and what in ["back", "fit"] else null
	var board := run.board
	var order := board.order_snapshot()
	board.begin_batch()
	if stick != null:
		var from: ItemContainer = board
		if not board.has_item(stick.uid):
			from = run.storage
		from.remove(stick.uid)
	var home := inst.container_id
	board.remove(inst.uid)
	inst.container_id = home     # 原地变长短，不算重新放进来
	if what in ["cut", "fit"]:
		_dress(inst, CUT if what == "cut" else ADD, rest_key(run))
	else:
		drop(inst)
	board.place(inst, to["at"], to["rot"])
	board.restore_order(order)
	if two and what in ["cut", "off"]:
		_leave_stick(run, inst, was)
	board.end_batch()
	return UiText.t("handle.done_" + what) % Names.of_item(inst)


## 折下来、卸下来的那一格还在原来的格子里；放不了就落在地上
static func _leave_stick(run: RunState, inst: ItemInstance, was: Dictionary) -> void:
	var stick := ItemInstance.create(run.items.get_def(ITEM), 0)
	run.record_source(stick, "handle", [inst.uid])
	run.owned_uids[stick.uid] = true
	for c in inst.cells():
		was.erase(inst.origin + c)
	for at: Vector2i in was:
		if run.board.place(stick, at, 0):
			return
	run.storage.admit(stick)


static func actions(run: RunState, inst: ItemInstance, say: Callable) -> Array:
	var out := []
	for c: Dictionary in choices(run, inst):
		var what := String(c["act"])
		var a := ItemActions.make(StringName("handle_" + what), UiText.t("handle." + what), func(): say.call(act(run, inst, what)))
		a.reason = UiText.t("handle.%s_tip" % what)
		out.append(a if c["why"] == "" else ItemActions.disable(a, UiText.t(c["why"])))
	return out


## 现在有没有一件可以改的（营地那颗键出不出）
static func any(run: RunState) -> bool:
	return rest_key(run) != "" and run.board.items().any(func(i: ItemInstance) -> bool: return weapon_ok(i))
#endregion
