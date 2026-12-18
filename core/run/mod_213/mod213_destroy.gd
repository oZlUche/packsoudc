## MOD-213：销毁实物时核对来源与通知。check 只读：容器是不是这一局的棋盘 / 地上、件在不在里面、里面那件是不是同一个实例
## （旧实例、别的局同号都不算）；destroy 核过才调原版 [method RunState.destroy_item]，原版负责移除与发 item_destroyed，
## 这里只数这一次发了几回（重入时第二次会被 check 拦下）。watch / diff 把一段操作前后的去向分成
## 留着 / 换位 / 丢下 / 捡起 / 销毁 / 无声消失，换位和丢下不算销毁。不碰侵蚀概率、耐久、碎片掉落，也不扩大可销毁对象。
class_name Mod213Destroy
extends RefCounted

const REASONS: Array[StringName] = [&"erosion"]


static func _where(run: RunState, from: ItemContainer) -> String:
	if from == null:
		return ""
	if from == run.board:
		return "board"
	if from == run.storage:
		return "storage"
	return ""


static func check(run: RunState, inst: ItemInstance, from: ItemContainer, reason: StringName = &"erosion") -> Dictionary:
	if inst == null or inst.def == null:
		return {"ok": false, "why": "no_item"}
	if not REASONS.has(reason):
		return {"ok": false, "why": "reason_unknown"}
	var where := _where(run, from)
	if where == "":
		return {"ok": false, "why": "not_this_run"}
	if not from.has_item(inst.uid):
		var now := _where(run, run.holder_of(inst.uid))
		return {"ok": false, "why": "moved" if now != "" else "missing", "now": now}
	if from.get_item(inst.uid) != inst:
		return {"ok": false, "why": "other_instance"}
	return {"ok": true, "why": "", "where": where}


static func destroy(run: RunState, inst: ItemInstance, from: ItemContainer, reason: StringName = &"erosion", cfg: Variant = {}) -> Dictionary:
	var key := Mod213Keys.resolve(cfg)
	var c := check(run, inst, from, reason)
	var out := {"ok": false, "why": String(c["why"]), "events": 0, "log": []}
	if not bool(c["ok"]):
		return out
	var seen: Array = [0]
	var count := func(i: ItemInstance, _r: StringName) -> void:
		if i == inst:
			seen[0] += 1
	run.item_destroyed.connect(count)
	var done := run.destroy_item(inst, from, reason)
	run.item_destroyed.disconnect(count)
	out["ok"] = done
	out["events"] = seen[0]
	if not done:
		out["why"] = "remove_failed"
	elif bool(key["on"]):
		out["log"].append({"uid": inst.uid, "def": String(inst.def.id), "from": c["where"], "reason": String(reason)})
	return out


## 记下此刻每件在哪：uid → [容器, 原点, 实例]
static func watch(run: RunState) -> Dictionary:
	var out := {}
	for pair in [["board", run.board], ["storage", run.storage]]:
		for it in (pair[1] as ItemContainer).items():
			var i := it as ItemInstance
			out[i.uid] = [pair[0], [i.origin.x, i.origin.y, i.rotation], i]
	return out


## 前后对比：destroyed 里的 uid 算销毁，别的消失算 vanished（没走销毁入口）
static func diff(before: Dictionary, after: Dictionary, destroyed: Array) -> Dictionary:
	var out := {}
	for uid in before:
		var a: Array = before[uid]
		if not after.has(uid) or after[uid][2] != a[2]:
			out[uid] = "destroyed" if destroyed.has(uid) else "vanished"
			continue
		var b: Array = after[uid]
		if a[0] == b[0]:
			out[uid] = "kept" if a[1] == b[1] else "moved"
		else:
			out[uid] = "dropped" if a[0] == "board" else "picked"
	return out
