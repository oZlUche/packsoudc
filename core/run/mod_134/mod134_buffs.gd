## MOD-134：地图增益授予与过期。封装 BuffModule.grant / remove / tick / defs，不改原规则：
## 授予与移除按实际来源（事件实例、选项、序号等宿主给的来源键）去重 —— 同一来源再来一次是重放，不再刷新；
## 两个不同来源授予同名增益都是合法授予，照原规则第二次刷新时限。时限只由原模块在行动通知（stepped）里走；
## 每次变化记一行（授予 / 移除 / 走表 / 其他钩子），到期的单独记。暂停与已过期分开：暂停时条目还在、时限不走、不算生效；
## 恢复时原样继续，不重授、不补扣。地图增益关（开局就没装）时各接口回 off，不碰行动时钟、口粮与营地餐食。
class_name Mod134Buffs
extends RefCounted

const X_OK := ""
const X_OFF := "off"
const X_PAUSED := "paused"
const X_BAD := "bad"
const X_NOT_MAP := "not_map"            # 不认识、或不是地图增益（原 grant 也给不了）
const X_MISSING := "missing"            # 移除的增益本来就不在

const S_ACTIVE := "active"
const S_PERMANENT := "permanent"
const S_PAUSED := "paused"

var run: RunState = null
var save := ""
var book: Dictionary = {}
var changes := 0
var _cause := ""
var _last: Array = []
var _last_clock := 0
var _watching := false


static func fresh_book() -> Dictionary:
	return {"grants": {}, "removes": {}, "rows": [], "expired": [], "refused": []}


func _init(p_run: RunState, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	save = p_save
	book = p_book.duplicate(true) if p_book.has("grants") else fresh_book()


func _module() -> BuffModule:
	return run.modules.get(BuffModule.ID, null) as BuffModule if run != null else null


func state() -> String:
	var m := _module()
	if m == null:
		return X_OFF
	return S_PAUSED if run.module_paused(BuffModule.ID) else S_ACTIVE


func _clock() -> int:
	return run.travel.clock.total if run.travel != null and run.travel.clock != null else 0


func seq() -> String:
	return "%d|%d|%d" % [_clock(), run.travel.history.size(), run.travel.current_id] if run.travel != null else ""


## 开始记变化（装好模块后调一次；读档后也调）
func watch() -> void:
	var m := _module()
	if m == null or _watching:
		return
	m.buffs_changed.connect(_on_changed)
	_watching = true
	_last = m.entries.duplicate(true)
	_last_clock = _clock()


func unwatch() -> void:
	var m := _module()
	if m != null and _watching:
		m.buffs_changed.disconnect(_on_changed)
	_watching = false


func _left_of(entries: Array, bid: String) -> Variant:
	for e in entries:
		if String(e["id"]) == bid:
			return int(e["left"])
	return null


func _on_changed() -> void:
	changes += 1
	var now := _module().entries.duplicate(true)
	var cause := _cause
	if cause == "":
		cause = "tick" if _clock() != _last_clock else "hook"
	var gone: Array = []
	for e in _last:
		if _left_of(now, String(e["id"])) == null:
			gone.append(String(e["id"]))
	var row := {"seq": seq(), "cause": cause, "before": _last.duplicate(true), "after": now, "gone": gone}
	book["rows"].append(row)
	if cause == "tick":
		for bid in gone:
			book["expired"].append({"id": bid, "seq": row["seq"]})
	_last = now
	_last_clock = _clock()


## 只读：每条挂着的增益、剩几步、状态；现在真正生效的定义（暂停时为空）；到期记录
func read() -> Dictionary:
	var out := {"state": state(), "entries": [], "effective": [], "expired": (book["expired"] as Array).duplicate(true)}
	var m := _module()
	if m == null:
		return out
	var st := state()
	for e in m.entries:
		var left := int(e["left"])
		out["entries"].append({"id": String(e["id"]), "left": left, "state": S_PAUSED if st == S_PAUSED else (S_PERMANENT if left < 0 else S_ACTIVE)})
	for d in m.defs():
		out["effective"].append(String((d as RunBuffDef).id))
	return out


func _gate(source: String, kind: String) -> String:
	if source.is_empty():
		return X_BAD
	if state() == X_OFF:
		return X_OFF
	if state() == S_PAUSED:
		book["refused"].append({"source": source, "kind": kind, "why": X_PAUSED, "seq": seq()})
		return X_PAUSED
	return X_OK


## 按来源授予一次：同一来源再来 = 重放（原样回执，不刷新）；不同来源同名 = 原规则刷新
func grant(source: String, bid: StringName) -> Dictionary:
	var done: Dictionary = book["grants"]
	if done.has(source):
		var again: Dictionary = (done[source] as Dictionary).duplicate(true)
		again["replay"] = true
		return again
	var why := _gate(source, "grant")
	if why != X_OK:
		return {"ok": false, "why": why, "id": String(bid), "replay": false}
	var def: RunBuffDef = run.buff_defs.get(bid, null)
	if def == null or not def.is_map():
		return {"ok": false, "why": X_NOT_MAP, "id": String(bid), "replay": false}
	var m := _module()
	var before: Variant = _left_of(m.entries, String(bid))
	_cause = "grant:" + source
	var ok := m.grant(bid)
	_cause = ""
	var rec := {"ok": ok, "why": X_OK if ok else X_NOT_MAP, "id": String(bid), "kind": "new" if before == null else "refresh",
		"before": before, "after": _left_of(m.entries, String(bid)), "seq": seq(), "replay": false}
	if ok:
		done[source] = rec
	return rec


## 按来源移除一次：同一来源再来 = 重放；本来就不在 = missing（也记下，重放同样不再动）
func remove(source: String, bid: StringName) -> Dictionary:
	var done: Dictionary = book["removes"]
	if done.has(source):
		var again: Dictionary = (done[source] as Dictionary).duplicate(true)
		again["replay"] = true
		return again
	var why := _gate(source, "remove")
	if why != X_OK:
		return {"ok": false, "why": why, "id": String(bid), "replay": false}
	var m := _module()
	var before: Variant = _left_of(m.entries, String(bid))
	_cause = "remove:" + source
	var ok := m.remove(bid)
	_cause = ""
	var rec := {"ok": ok, "why": X_OK if ok else X_MISSING, "id": String(bid), "before": before, "seq": seq(), "replay": false}
	done[source] = rec
	return rec
