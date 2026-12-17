## MOD-09 进度侧的事件账：同一个事件号只出一次增量（重放、重发、读档后重试都不再写）。
## 事件号：胜利 = `battle:<run_id>:<第几场>`，撤离 / 战败结算 = `settle:<run_id>`。只记号，不记内容。
class_name Mod09Ledger
extends RefCounted

const MAX := 512

var seen: Array[String] = []


static func battle_id(run_id: String, index: int) -> String:
	return "battle:%s:%d" % [run_id, index]


static func settle_id(run_id: String) -> String:
	return "settle:%s" % run_id


func has(event_id: String) -> bool:
	return seen.has(event_id)


## 第一次见到返回 true 并记下；见过返回 false
func claim(event_id: String) -> bool:
	if event_id == "" or seen.has(event_id):
		return false
	seen.append(event_id)
	while seen.size() > MAX:
		seen.remove_at(0)
	return true


func to_dict() -> Dictionary:
	return {"seen": seen.duplicate()}


static func from_dict(d: Dictionary) -> Mod09Ledger:
	var l := Mod09Ledger.new()
	for e in (d.get("seen", []) as Array):
		l.seen.append(String(e))
	return l
