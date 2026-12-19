## MOD-460：批量搬运期间两端观察者可见的物品归属。
## 在网格与列表两端各连一个只读观察者：每次 changed 时拍两端的 UID、容器号与格表，
## 独立还原被跟踪物品此刻在哪（应恰在一处）。另按操作记本段两端各发了几次、可见的中间态。
class_name Mod460Watch
extends RefCounted

const K := preload("res://core/run/mod_460/mod460_keys.gd")

var grid: GridInventory
var stash: ItemStash
var tracked: Array = []
## 每次发信一笔：{who, grid: {id, uids, occ}, stash: {id, uids}, owners: {uid: [容器号]}}
var book: Array = []
var _on_grid: Callable
var _on_stash: Callable


static func attach(p_grid: GridInventory, p_stash: ItemStash, p_tracked: Array) -> Mod460Watch:
	var w := Mod460Watch.new()
	w.grid = p_grid
	w.stash = p_stash
	w.tracked = p_tracked
	var wr: WeakRef = weakref(w)     # 观察者只弱引用自己：容器 → 回调 → 观察者 → 容器 不成环
	w._on_grid = func() -> void: Mod460Watch._record(wr, "grid")
	w._on_stash = func() -> void: Mod460Watch._record(wr, "stash")
	p_grid.changed.connect(w._on_grid)
	p_stash.changed.connect(w._on_stash)
	return w


static func _record(wr: WeakRef, who: String) -> void:
	var w: Mod460Watch = wr.get_ref()
	if w != null:
		w.book.append(w.shot(who))


func detach() -> void:
	grid.changed.disconnect(_on_grid)
	stash.changed.disconnect(_on_stash)


static func uids_of(c: ItemContainer) -> Array:
	return c.items().map(func(i: ItemInstance) -> int: return i.uid)


func shot(who: String) -> Dictionary:
	var g := uids_of(grid)
	g.sort()
	var s := uids_of(stash)
	var owners := {}
	for u in tracked:
		var at: Array = []
		if g.has(u):
			at.append(grid.id)
		if s.has(u):
			at.append(stash.id)
		owners[u] = at
	return {"who": who, "grid": {"id": grid.id, "uids": g, "occ": Array(grid._occ)}, "stash": {"id": stash.id, "uids": s}, "owners": owners}


## 一段操作：执行 [param op]，返回 {ok, emits: {grid, stash}, order: [who], shots, unique（每次发信时被跟踪的每件都恰在一处）}
func step(op: Callable) -> Dictionary:
	var start := book.size()
	var ok: Variant = op.call()
	var shots := book.slice(start)
	var n := {"grid": 0, "stash": 0}
	var order: Array = []
	var unique := true
	for s in shots:
		n[s["who"]] += 1
		order.append(s["who"])
		for u in s["owners"]:
			if (s["owners"][u] as Array).size() != 1:
				unique = false
	return {"ok": ok, "emits": n, "order": order, "shots": shots, "unique": unique}


## 当前归属（不经信号，直接查）
func owner_now(uid: int) -> Array:
	return shot("now")["owners"][uid]


static func detail(row: Dictionary, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return k
	var out := {"emits": row["emits"], "order": row["order"], "unique": row["unique"]}
	out.merge(k)
	return out
