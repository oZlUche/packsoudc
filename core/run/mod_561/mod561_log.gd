## MOD-561：停走再点的时序记录。挂在旅程的 moved / refused 上记每一步（到哪、实扣、时刻）；
## 调用方补记输入（按下 / 松开 / 右键：屏幕位置、按下时与松开时各自复算出的节点、镜头位置）、站定时刻与快照。
## 只读：不改旅程、队列与输入。核心不认界面：位置、节点、镜头都由调用方读好传进来。
class_name Mod561Log
extends RefCounted

var on := true
var why := "default"
var travel: MapTravel = null
var rows: Array = []
var t0 := 0


static func watch(p_travel: MapTravel, raw: Variant = {}) -> Mod561Log:
	var l := Mod561Log.new()
	var cfg := Mod561Keys.resolve(raw)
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


func _ms() -> int:
	return Time.get_ticks_msec() - t0


func _on_moved(intent: MoveIntent, first_visit: bool) -> void:
	rows.append({"ev": "moved", "ms": _ms(), "from": intent.from_id, "to": intent.to_id, "first": first_visit,
		"cost": travel.last_cost, "clock": travel.clock.total})


func _on_refused(intent: MoveIntent, _why: String, code: StringName) -> void:
	rows.append({"ev": "refused", "ms": _ms(), "to": intent.to_id, "code": String(code), "clock": travel.clock.total})


## 棋子站定（调用方接界面的站定信号后调）
func settled(at: int) -> void:
	if on:
		rows.append({"ev": "settled", "ms": _ms(), "at": at})


## 一次鼠标输入：[param kind] = left_down / left_up / right；[param hit] = 这一刻按屏幕位置复算出的节点；
## [param press_hit] = 松开时宿主实际按「按下时的位置」复算出的节点（只有 left_up 有）
func input(kind: String, screen: Vector2, hit: int, pan: Vector2, extra := {}) -> Dictionary:
	if not on:
		return {}
	var row := {"ev": "in_" + kind, "ms": _ms(), "x": snappedf(screen.x, 0.1), "y": snappedf(screen.y, 0.1), "hit": hit,
		"pan": [snappedf(pan.x, 0.1), snappedf(pan.y, 0.1)], "at": travel.current_id, "clock": travel.clock.total}
	row.merge(extra)
	rows.append(row)
	return row


func mark(label: String, queue: Array, walking: bool) -> Dictionary:
	if not on:
		return {}
	var row := {"ev": label, "ms": _ms(), "at": travel.current_id, "queue": queue.duplicate(), "walking": walking,
		"clock": travel.clock.total, "moves": moves()}
	rows.append(row)
	return row


func moves() -> int:
	return rows.filter(func(r): return r.ev == "moved").size()


## 逐步核：每一步到达时，上一步是否已站定（没有站定 = 在落地前就推进了下一步）、离上一步到达多少毫秒
func steps() -> Array:
	var out: Array = []
	var last_move := -1
	var settled_since := true
	for r in rows:
		if r.ev == "settled":
			settled_since = true
		elif r.ev == "moved":
			out.append({"to": r.to, "ms": r.ms, "gap": -1 if last_move < 0 else int(r.ms) - last_move,
				"after_settle": settled_since, "cost": r.cost})
			last_move = int(r.ms)
			settled_since = false
	return out


## 输入分类：未命中（松开时宿主复算的点 不等于 按下时指着的点，或复算为空）、拖动取消、右键
func gestures() -> Array:
	var out: Array = []
	var down: Dictionary = {}
	for r in rows:
		match r.ev:
			"in_left_down":
				down = r
			"in_left_up":
				var kind := "click"
				if bool(r.get("cancelled", false)):
					kind = "cancelled"
				elif bool(r.get("dragged", false)):
					kind = "drag"
				elif int(r.get("press_hit", -1)) != int(down.get("hit", -1)):
					kind = "miss"
				out.append({"kind": kind, "aimed": down.get("hit", -1), "landed": r.get("press_hit", -1), "ms": r.ms})
				down = {}
			"in_right":
				out.append({"kind": "right_hold" if not down.is_empty() else "right", "ms": r.ms})
	return out


## 把整段明细收成一行汇总
func summary() -> Dictionary:
	if not on:
		return {"own": "off", "why": why}
	var st := steps()
	var any_settle := rows.any(func(r): return r.ev == "settled")
	# 一次站定都没发（动画关）= 没有可比的站定时刻，记 -1，不算早到
	var early := st.filter(func(s): return not s.after_settle and s.gap >= 0).size() if any_settle else -1
	return {"own": "on", "moves": st.size(), "early": early,
		"dup": _dups(), "spent": st.reduce(func(a, s): return a + int(s.cost), 0), "gestures": gestures()}


## 重复移动：同一 from → to 连续出现两次以上（并行回调链把同一步走两遍）
func _dups() -> int:
	var seen := {}
	var n := 0
	for r in rows:
		if r.ev != "moved":
			continue
		var k := "%d>%d" % [r.from, r.to]
		if seen.has(k):
			n += 1
		seen[k] = true
	return n
