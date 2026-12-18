## MOD-229 宿主接点。存档只多一块：暂断时挂着的标记（uid → 原标记）。
## 原读档里 _bind_faith_watch 第一次对账时 temp_issued 还没读进来（空表直接返回），暂断标记只是碰巧留着；
## 读档顺序一变就会被当改信全清。本块是兜底：读档后标记缺了就按记录挂回，
## 只挂回给仍在这一局、选的仍是不奉神或大地、记录里那件 uid 对得上的实物。
class_name Mod229Run
extends RefCounted

const KEY := "mod229"

const HOST_POINTS := [
	{"at": "core/run/run_state.gd select_faith (UI / 神坛改信入口)", "use": "Mod229Temp.select(run, id)：大地 → 不奉神 = 暂断（挂回），改奉别的神 = 正式清除"},
	{"at": "core/run/run_state.gd _placed → _grant_temp", "use": "原样；直接授予走 Mod229Temp.grant（只在条件都成立时调原入口一次）"},
	{"at": "core/run/run_state.gd _trade_committed (TempLayers.clear)", "use": "原样：出售成交清除，回购不重发"},
	{"at": "core/run/modules/safe_module.gd lock", "use": "原样：确认托付清除"},
	{"at": "RunState.to_dict / from_dict", "use": "Mod229Run.save(run) 合进存档；RunSave.from_text 之后 Mod229Run.restore(run, d)"},
]


## 暂断（选的是不奉神）时挂着的标记；其余情况原存档已够，返回空表
static func save(run: RunState) -> Dictionary:
	if run.selected_faith != &"":
		return {}
	var marks := {}
	for raw in run._owned_now():
		var inst := raw as ItemInstance
		if TempLayers.held(inst):
			marks[str(inst.uid)] = (inst.state[TempLayers.MARK_KEY] as Dictionary).duplicate(true)
	if marks.is_empty():
		return {}
	return {KEY: {"dormant": marks}}


## 读档后挂回暂断标记。返回挂回的 uid
static func restore(run: RunState, d: Dictionary) -> Array:
	var out: Array = []
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("dormant") is Dictionary):
		return out
	if run.selected_faith != &"" and run.selected_faith != TempLayers.EARTH:
		return out     # 读档后已改奉别的神：正式改信，不挂回
	var rec: Variant = run.temp_issued.get(String(TempLayers.EARTH_GUARD))
	var issued_uid := int((rec as Dictionary).get("uid", -1)) if rec is Dictionary else -1
	var marks: Dictionary = m["dormant"]
	for raw in run._owned_now():
		var inst := raw as ItemInstance
		var mark: Variant = marks.get(str(inst.uid))
		if not (mark is Dictionary) or inst.uid != issued_uid or TempLayers.held(inst):
			continue
		if StringName(String((mark as Dictionary).get("kind", ""))) != TempLayers.EARTH_GUARD:
			continue
		if inst.def == null or inst.def.is_blessed() or inst.def.has_faith():
			continue
		inst.state[TempLayers.MARK_KEY] = (mark as Dictionary).duplicate(true)
		out.append(inst.uid)
	out.sort()
	if not out.is_empty() and run.board != null:
		run.board.changed.emit()
	return out
