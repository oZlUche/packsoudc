## TECH-TREE-02：这一局带着的探索规则（[TechRunMode]）：定搜、听风、余粮。科技都用标准选法的局不装，存档也没有这一键。
## 进度跟这一局的存档走（`modules.tech_modes`）；余粮留着抵扣的那一点在 [member Vitality.cover]
class_name TechModeModule
extends RunModule

const ID := &"tech_modes"
## 走不到的猎手距离是 INF，存不进 JSON
const FAR := 9999.0

## 状态那几行变了
signal updated()

## 规则 → 数，出发那一刻定
var modes: Dictionary = {}
var looks_left: int = 0
var ration_used := false
## 听风：猎手 uid → {"step": 第几步记的, "base": 上一步末的距离, "now": 这一步的距离}
var heard: Dictionary = {}


static func of(run: RunState) -> TechModeModule:
	return run.module(ID) as TechModeModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func amount(mode: StringName) -> int:
	return int(modes.get(String(mode), 0))


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if modes.is_empty():
		modes = run.module_input(ID).duplicate()
		looks_left = amount(TechRunMode.LOOK)
	run.hooks.register(&"look_left", left_looks)
	run.hooks.register(&"look_two", look_two)
	if not run.events.rested.is_connected(_on_rested):
		run.events.rested.connect(_on_rested)
	if not run.vitality.covered.is_connected(_on_covered):
		run.vitality.covered.connect(_on_covered)
	if amount(TechRunMode.LISTEN) > 0 and run.hunters != null and not run.hunters.changed.is_connected(_on_hunters):
		run.hunters.changed.connect(_on_hunters)


#region 定搜
func left_looks() -> int:
	return looks_left


## 在 [param node] 上定下两份；两份同类不扣次数
func look_two(node: MapNode) -> bool:
	if looks_left <= 0 or not LookTwo.state_of(node).is_empty() or not LookTwo.draw(_run, node):
		return false
	if not LookTwo.same_kind(LookTwo.state_of(node)):
		looks_left -= 1
	return true
#endregion


#region 余粮
## 头一次休息：再回一点；歇完已经满了就留着抵下一次扣的
func _on_rested(_node: MapNode, _got: int) -> void:
	var more := amount(TechRunMode.RATION)
	if paused or ration_used or more <= 0:
		return
	ration_used = true
	if _run.vitality.is_full():
		_run.vitality.cover += more
	else:
		_run.vitality.restore(more, TechRunMode.RATION)
	updated.emit()


func _on_covered(_amount: int, _reason: StringName) -> void:
	updated.emit()
#endregion


#region 听风
func _on_hunters() -> void:
	if paused:
		return
	var step := _run.hunters.step_count()
	for h in _run.hunters.alive():
		var d := minf(_run.hunters.distance_to_player(h), FAR)
		var rec: Dictionary = heard.get(str(h.uid), {})
		if rec.is_empty():
			heard[str(h.uid)] = {"step": step, "base": d, "now": d}
		else:
			if int(rec["step"]) != step:
				rec["base"] = rec["now"]
				rec["step"] = step
			rec["now"] = d
	updated.emit()


## 范围内最近的那个看不见的猎手：{"from", "to": 点号（写方位用）, "trend": -1 近了 / 0 没变 / 1 远了}；没有返回空
func heard_nearest() -> Dictionary:
	var reach := amount(TechRunMode.LISTEN)
	if paused or reach <= 0 or _run == null or _run.hunters == null or _run.hunters.paused():
		return {}
	var seen := _run.hunters.visible_hunters()
	var best: Hunter = null
	var best_d := INF
	for h in _run.hunters.alive():
		var d := _run.hunters.distance_to_player(h)
		if d <= reach and d < best_d and not seen.has(h):
			best = h
			best_d = d
	if best == null:
		return {}
	var rec: Dictionary = heard.get(str(best.uid), {})
	return {"from": _run.travel.current_id, "to": best.node_id, "trend": int(signf(snappedf(best_d - float(rec.get("base", best_d)), 0.01)))}
#endregion


func to_dict() -> Dictionary:
	return {"modes": modes.duplicate(), "looks_left": looks_left, "ration_used": ration_used, "heard": heard.duplicate(true)}


func restore(d: Dictionary) -> void:
	modes = MapGraph.normalize(d.get("modes", {}))
	looks_left = int(d.get("looks_left", 0))
	ration_used = bool(d.get("ration_used", false))
	heard.clear()
	var saved: Dictionary = d.get("heard", {})
	for key in saved:
		heard[key] = {"step": int(saved[key]["step"]), "base": float(saved[key]["base"]), "now": float(saved[key]["now"])}


func dispose() -> void:
	if _run != null:
		if _run.events != null and _run.events.rested.is_connected(_on_rested):
			_run.events.rested.disconnect(_on_rested)
		if _run.vitality != null and _run.vitality.covered.is_connected(_on_covered):
			_run.vitality.covered.disconnect(_on_covered)
		if _run.hunters != null and _run.hunters.changed.is_connected(_on_hunters):
			_run.hunters.changed.disconnect(_on_hunters)
	super()
