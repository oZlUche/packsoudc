## MOD-553：连走时序记录。挂在旅程的 moved / refused 上记每一步（到哪、首访、实扣、时刻），
## 调用方在每个节点（连走开始、手动触发回调、打断、计时器到期）补一行快照：位置、剩余队列、是否还在连走、时钟。
## 只读：不改旅程、不改队列；剩余队列由调用方从界面读出后传进来。
class_name Mod553Log
extends RefCounted

var on := true
var why := "default"
var travel: MapTravel = null
var rows: Array = []
var t0 := 0


static func watch(p_travel: MapTravel, raw: Variant = {}) -> Mod553Log:
	var l := Mod553Log.new()
	var cfg := Mod553Keys.resolve(raw)
	l.on = cfg.on
	l.why = cfg.why
	l.travel = p_travel
	l.t0 = Time.get_ticks_msec()
	if l.on:
		p_travel.moved.connect(l._on_moved)
		p_travel.refused.connect(l._on_refused)
	return l


func unbind() -> void:
	if travel != null and on:
		if travel.moved.is_connected(_on_moved):
			travel.moved.disconnect(_on_moved)
		if travel.refused.is_connected(_on_refused):
			travel.refused.disconnect(_on_refused)
	travel = null


func _on_moved(intent: MoveIntent, first_visit: bool) -> void:
	rows.append({"ev": "moved", "ms": Time.get_ticks_msec() - t0, "to": intent.to_id, "first": first_visit,
		"cost": travel.last_cost, "clock": travel.clock.total})


func _on_refused(intent: MoveIntent, _why: String, code: StringName) -> void:
	rows.append({"ev": "refused", "ms": Time.get_ticks_msec() - t0, "to": intent.to_id, "code": String(code), "clock": travel.clock.total})


## 调用方补一行快照
func mark(label: String, queue: Array, walking: bool) -> Dictionary:
	if not on:
		return {}
	var row := {"ev": label, "ms": Time.get_ticks_msec() - t0, "at": travel.current_id, "queue": queue.duplicate(),
		"walking": walking, "clock": travel.clock.total, "moves": moves()}
	rows.append(row)
	return row


func moves() -> int:
	return rows.filter(func(r): return r.ev == "moved").size()


## 两行快照之间的移动（到达点序列）
func moved_between(a: Dictionary, b: Dictionary) -> Array:
	return rows.filter(func(r): return r.ev == "moved" and int(r.ms) >= int(a.get("ms", 0)) and rows.find(r) > rows.find(a) and rows.find(r) < rows.find(b)).map(func(r): return r.to)
