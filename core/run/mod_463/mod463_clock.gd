## MOD-463：原地重新置入与存档序号续接。
## 独立模型：
## - 原地置新（reseat）：找到 → 全局序号 +1 盖到这件，发 changed、不发 placed、不动格；找不到 → 什么都不变
## - 实际放入（place）：从别的容器来（container_id 不等于 本容器）才 +1 并发 placed；同容器挪位置不盖、不发 placed
## - 移除：全局序号不回拨
## - 读回：每件取存档里的序号；全局 = max(存档全局（缺 = 0）, 读回各件最大)；下一笔 = 全局 + 1
## 观察者弱引用自己，按段数 changed / placed。
class_name Mod463Clock
extends RefCounted

const K := preload("res://core/run/mod_463/mod463_keys.gd")

var grid: GridInventory
var n_changed := 0
var n_placed := 0
var _on_changed: Callable
var _on_placed: Callable


static func watch(g: GridInventory) -> Mod463Clock:
	var w := Mod463Clock.new()
	w.grid = g
	var wr: WeakRef = weakref(w)
	w._on_changed = func() -> void: Mod463Clock._bump(wr, "n_changed")
	w._on_placed = func(_i: ItemInstance) -> void: Mod463Clock._bump(wr, "n_placed")
	g.changed.connect(w._on_changed)
	g.placed.connect(w._on_placed)
	return w


static func _bump(wr: WeakRef, what: String) -> void:
	var w: Mod463Clock = wr.get_ref()
	if w != null:
		w.set(what, int(w.get(what)) + 1)


## 容器此刻：{seq（全局）, by_uid: {uid: 序号}, occ（格表）}
static func shot(g: GridInventory) -> Dictionary:
	var by := {}
	for it in g.items():
		by[(it as ItemInstance).uid] = (it as ItemInstance).placed_seq
	return {"seq": g.place_seq, "by_uid": by, "occ": Array(g._occ)}


## 一段操作：返回 {ok, before, after, changed, placed, moved（格表变没变）}
func step(op: Callable) -> Dictionary:
	var c0 := n_changed
	var p0 := n_placed
	var before := shot(grid)
	var ok: Variant = op.call()
	var after := shot(grid)
	return {"ok": ok, "before": before, "after": after, "changed": n_changed - c0, "placed": n_placed - p0, "moved": before["occ"] != after["occ"]}


## 模型：原地置新后的全局序号与这件的序号
static func reseat_model(before: Dictionary, uid: int) -> Dictionary:
	if not (before["by_uid"] as Dictionary).has(uid):
		return {"ok": false, "seq": before["seq"], "item": -1, "changed": 0, "placed": 0}
	var s := int(before["seq"]) + 1
	return {"ok": true, "seq": s, "item": s, "changed": 1, "placed": 0}


## 模型：读回后的全局序号（存档字典）
static func restore_model(d: Dictionary) -> Dictionary:
	var top := 0
	var by := {}
	for raw in d.get("items", []):
		var r := raw as Dictionary
		by[int(r["uid"])] = int(r.get("seq", 0))
		top = maxi(top, int(r.get("seq", 0)))
	var saved := int(d.get("place_seq", 0))
	return {"seq": maxi(saved, top), "by_uid": by, "next": maxi(saved, top) + 1, "source": "saved" if saved >= top else "items"}


static func detail(m: Dictionary, got: Dictionary, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return k
	var out := {"same": int(m["seq"]) == int(got["seq"]), "model": m, "got": got}
	out.merge(k)
	return out
