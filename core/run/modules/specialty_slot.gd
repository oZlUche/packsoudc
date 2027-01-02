## FACTION-HIRE：这一趟雇的一项专精在局内的那份进度。一趟最多三份（[member SpecialtyModule.slots]），各存各的，互不影响。
## 各方的 [SpecialtyEffect] 只认自己这一份：挑的哪一种、记的东西、指过的路
class_name SpecialtySlot
extends RefCounted

## 状态那几行变了（开局、救了人、装了捆）
signal updated()
## 又指了一条路
signal pointed(hint: Dictionary)

var faction: StringName = &""
## 出征时挑的那一种（追迹者：哪种野兽）
var pick: StringName = &""
## 效果自己记的东西，只放存得进 JSON 的
var data: Dictionary = {}
var started := false
## 指过的路 [{"kind", "from", "to", "steps"}]（[SpecialtyRoute]）：界面按图上的位置写成方位
var hints: Array[Dictionary] = []
## 出征时带进来的那几样（辨迹、关税协定），只在开局用，不进存档
var input: Dictionary = {}

var _run: RunState = null


static func make(p_faction: StringName, p_pick: StringName = &"", run_: RunState = null) -> SpecialtySlot:
	var s := SpecialtySlot.new()
	s.faction = p_faction
	s.pick = p_pick
	s._run = run_
	return s


func run() -> RunState:
	return _run


func effect() -> SpecialtyEffect:
	return Specialties.effect_of(faction) if faction != &"" else null


func paused() -> bool:
	var m := _run.modules.get(SpecialtyModule.ID) as SpecialtyModule if _run != null else null
	return m != null and m.paused


func add_hint(hint: Dictionary) -> void:
	if not hint.is_empty():
		hints.append(hint)
		pointed.emit(hint)
		updated.emit()


func to_dict() -> Dictionary:
	return {"faction": String(faction), "pick": String(pick), "started": started, "data": data.duplicate(true), "hints": hints.duplicate(true)}


static func from_dict(d: Dictionary) -> SpecialtySlot:
	var s := make(StringName(String(d.get("faction", ""))), StringName(String(d.get("pick", ""))))
	s.started = bool(d.get("started", false))
	s.data = MapGraph.normalize(d.get("data", {}))
	for h in d.get("hints", []):
		if h is Dictionary:
			s.hints.append(MapGraph.normalize(h))
	return s
