## MOD-467：容器标签与临时准入条件的执行顺序。
## 独立真值表：空定义 → 拒（不看别的）；允许表非空且一个都没命中 → 拒；拒绝表命中任一 → 拒；
## 否则有回调才问回调（回调拒 → 拒）；都过 → 准入。只在前面都过时才会问到回调。
## 实际：数回调次数，区分未调用就拒、回调明确拒绝、准入但没有空间、放入。
class_name Mod467Gate
extends RefCounted

const K := preload("res://core/run/mod_467/mod467_keys.gd")


## 真值表：{stage（null / only / reject / callback / ok）, asks（会不会问回调）}
static func truth(only: Array, reject: Array, tags: Array, has_def: bool, has_cb: bool, cb_ok: bool) -> Dictionary:
	if not has_def:
		return {"stage": "null", "asks": false}
	if not only.is_empty() and not _any(tags, only):
		return {"stage": "only", "asks": false}
	if not reject.is_empty() and _any(tags, reject):
		return {"stage": "reject", "asks": false}
	if has_cb and not cb_ok:
		return {"stage": "callback", "asks": true}
	return {"stage": "ok", "asks": has_cb}


static func _any(tags: Array, wanted: Array) -> bool:
	for t in tags:
		if wanted.has(t):
			return true
	return false


## 一次放入：{result（not_asked / refused / no_room / placed）, calls（回调被问次数）, changed, placed, owner}
static func try_add(g: GridInventory, inst: ItemInstance, f: Mod467Filter) -> Dictionary:
	var c0 := f.calls if f != null else 0
	var ch := [0, 0]
	var on_c := func() -> void: ch[0] += 1
	var on_p := func(_i: ItemInstance) -> void: ch[1] += 1
	g.changed.connect(on_c)
	g.placed.connect(on_p)
	var admitted := g.accepts(inst.def)
	var calls_accepts := (f.calls - c0) if f != null else 0
	var ok := g.try_add(inst)
	g.changed.disconnect(on_c)
	g.placed.disconnect(on_p)
	var result := "placed"
	if not ok:
		if admitted:
			result = "no_room"
		elif calls_accepts > 0:
			result = "refused"
		else:
			result = "not_asked"
	return {"result": result, "calls": ((f.calls - c0) if f != null else 0) - calls_accepts, "changed": ch[0], "placed": ch[1], "owner": inst.container_id}


static func detail(m: Dictionary, got: Dictionary, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return k
	var out := {"model": m, "got": got}
	out.merge(k)
	return out
