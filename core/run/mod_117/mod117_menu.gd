## MOD-117：食堂套用菜单与缺料预览。按 Canteen.load_menu / load_cells 的原匹配顺序在副本上预演，
## 列出留锅、退库、取料、缺格与实际摆位；应用时重核菜单内容、锅、仓库与已吃状态，旧索引不套另一份菜单。
## 只备饭：不开锅吃、不出发。原 Canteen 与 GameFlow 只读。
class_name Mod117Menu
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

const SRC_MENU := "menu"
const SRC_LAST := "last"

const X_OK := ""
const X_BAD := "bad"
const X_OFF := "off"                     # 备饭键关：锅不动
const X_CLOSED := "closed"               # 食堂没开
const X_EATEN := "eaten"                 # 开过饭：锅不能再动
const X_NO_MENU := "no_menu"             # 没有这份菜单 / 没有上次记录
const X_MENU_CHANGED := "menu_changed"   # 预览时的序号现在是另一份菜单（删了前面的、改了内容或名字）
const X_STALE := "stale"                 # 锅、仓库或菜单变了
const X_SAVE := "save"
const X_REPLAY := "replay"
const X_REQ_CLASH := "req_clash"
const X_MISMATCH := "mismatch"           # 真实结果与预演不同：退回
const X_LOST := "lost"                   # 实例总数不守恒：退回
const X_WRITE := "write"

var flow: GameFlow = null
var snap: Dictionary = {}
var save := ""
var book: Dictionary = {}
## 写盘：空 = flow.save_meta
var writer: Callable = Callable()


static func fresh_book() -> Dictionary:
	return {"reqs": {}}


func _init(p_flow: GameFlow, p_snap: Dictionary, p_save: String, p_book: Dictionary = {}) -> void:
	flow = p_flow
	snap = p_snap
	save = p_save
	book = p_book.duplicate(true) if p_book.has("reqs") else fresh_book()


static func _cells(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for c in raw as Array:
			if c is Dictionary:
				var d := c as Dictionary
				out.append({"id": String(d.get("id", "")), "x": int(d.get("x", 0)), "y": int(d.get("y", 0)), "rot": int(d.get("rot", 0))})
	return out


## 菜单身份：名字 + 摆法
static func menu_digest(p_name: String, cells: Array) -> String:
	return JSON.stringify([p_name, _cells(cells)]).sha256_text()


## 一块盘的实例：uid → [id, x, y, rot, 玩家锁]
static func _grid_of(g: GridInventory) -> Dictionary:
	var out := {}
	for inst in g.items():
		var it := inst as ItemInstance
		out[str(it.uid)] = [String(it.def.id), it.origin.x, it.origin.y, it.rotation, it.is_locked_by_player()]
	return out


static func _sorted(d: Dictionary) -> Array:
	var ks: Array = d.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	var out: Array = []
	for k in ks:
		out.append([k, d[k]])
	return out


static func _uids(c: Canteen) -> Array:
	var out: Array = []
	for g in [c.store, c.pot]:
		for inst in (g as GridInventory).items():
			out.append((inst as ItemInstance).uid)
	out.sort()
	return out


## 这份来源现在的摆法：{why, cells, name, digest}
func _source(kind: String, i: int) -> Dictionary:
	var c := flow.meta.canteen
	if kind == SRC_MENU:
		if i < 0 or i >= c.menus.size():
			return {"why": X_NO_MENU}
		var m: Dictionary = c.menus[i]
		var cells := _cells(m.get("cells", []))
		return {"why": X_OK, "cells": cells, "name": String(m.get("name", "")), "digest": menu_digest(String(m.get("name", "")), cells)}
	if kind == SRC_LAST:
		var cells := _cells(c.last.get("cells", []) if c.last is Dictionary else [])
		if cells.is_empty():
			return {"why": X_NO_MENU}
		var nm := String(c.last.get("name", ""))
		return {"why": X_OK, "cells": cells, "name": nm, "digest": menu_digest(String(c.last.get("kind", "")) + ":" + nm, cells)}
	return {"why": X_BAD}


func _gate() -> String:
	if flow == null:
		return X_BAD
	if not K.on(snap, K.CANTEEN_COOK):
		return X_OFF
	if not flow.canteen_open():
		return X_CLOSED
	if flow.meta.canteen.eaten:
		return X_EATEN
	return X_OK


## 在食堂上照原样执行一次，返回明细（会动 [param c]）
static func _apply(c: Canteen, kind: String, i: int, cells: Array) -> Dictionary:
	var pot0 := _grid_of(c.pot)
	var store0 := _grid_of(c.store)
	var gaps: Array = c.load_menu(i) if kind == SRC_MENU else c.load_cells(cells)
	var pot1 := _grid_of(c.pot)
	var keep: Array = []
	var back: Array = []
	var stuck: Array = []
	var take: Array = []
	for u in pot0:
		if not pot1.has(u):
			back.append(int(u))
		elif pot1[u] == pot0[u]:
			keep.append(int(u))
		else:
			stuck.append(int(u))
	for u in pot1:
		if store0.has(u):
			take.append(int(u))
	for a in [keep, back, stuck, take]:
		(a as Array).sort()
	return {"keep": keep, "back": back, "stuck": stuck, "take": take, "gaps": _cells(gaps), "pot": _sorted(pot1), "store": _sorted(_grid_of(c.store)),
		"active": c.active}


## 预览：{why, save, kind, i, name, digest, sim, stamp}。不动锅
func quote(kind: String, i: int = -1) -> Dictionary:
	var out := {"why": X_BAD, "save": save, "kind": kind, "i": i, "name": "", "digest": "", "sim": {}, "stamp": ""}
	var g := _gate()
	if g != X_OK:
		out["why"] = g
		return out
	var src := _source(kind, i)
	if String(src["why"]) != X_OK:
		out["why"] = String(src["why"])
		return out
	out["name"] = src["name"]
	out["digest"] = src["digest"]
	var copy := Canteen.from_dict(JSON.parse_string(JSON.stringify(flow.meta.canteen.to_dict())), flow.items)
	out["sim"] = _apply(copy, kind, i, src["cells"])
	var c := flow.meta.canteen
	out["stamp"] = JSON.stringify([kind, i, src["digest"], _sorted(_grid_of(c.pot)), _sorted(_grid_of(c.store)), c.active, c.eaten, out["sim"]]).sha256_text()
	out["why"] = X_OK
	return out


## 应用：{ok, why, receipt}
func apply(ticket: Dictionary, req: String) -> Dictionary:
	if flow == null or req == "" or String(ticket.get("kind", "")) == "":
		return {"ok": false, "why": X_BAD, "receipt": {}}
	var reqs: Dictionary = book["reqs"]
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		if String(old["save"]) == save and String(old["stamp"]) == String(ticket.get("stamp", "")):
			return {"ok": true, "why": X_REPLAY, "receipt": old.duplicate(true)}
		return {"ok": false, "why": X_REQ_CLASH, "receipt": {}}
	if String(ticket.get("save", "")) != save:
		return {"ok": false, "why": X_SAVE, "receipt": {}}
	var g := _gate()
	if g != X_OK:
		return {"ok": false, "why": g, "receipt": {}}
	var kind := String(ticket["kind"])
	var i := int(ticket.get("i", -1))
	var src := _source(kind, i)
	if String(src["why"]) != X_OK:
		return {"ok": false, "why": X_MENU_CHANGED if kind == SRC_MENU else String(src["why"]), "receipt": {}}
	if String(src["digest"]) != String(ticket.get("digest", "")):
		return {"ok": false, "why": X_MENU_CHANGED, "receipt": {}}
	var now := quote(kind, i)
	if String(now["why"]) != X_OK:
		return {"ok": false, "why": String(now["why"]), "receipt": {}}
	if String(now["stamp"]) != String(ticket.get("stamp", "")):
		return {"ok": false, "why": X_STALE, "receipt": {}}
	var before := flow.meta.canteen.to_dict()
	var uids0 := _uids(flow.meta.canteen)
	var real := _apply(flow.meta.canteen, kind, i, src["cells"])
	if JSON.stringify(real) != JSON.stringify(now["sim"]):
		_restore(before)
		return {"ok": false, "why": X_MISMATCH, "receipt": {"want": now["sim"], "have": real}}
	if _uids(flow.meta.canteen) != uids0:
		_restore(before)
		return {"ok": false, "why": X_LOST, "receipt": {}}
	var w: Callable = writer if writer.is_valid() else flow.save_meta
	if not bool(w.call()):
		_restore(before)
		return {"ok": false, "why": X_WRITE, "receipt": {}}
	var receipt := {"req": req, "save": save, "kind": kind, "i": i, "name": String(now["name"]), "digest": String(now["digest"]),
		"stamp": String(now["stamp"]), "keep": real["keep"], "back": real["back"], "stuck": real["stuck"], "take": real["take"], "gaps": real["gaps"],
		"pot": real["pot"], "active": real["active"]}
	var b := book.duplicate(true)
	(b["reqs"] as Dictionary)[req] = receipt
	book = b
	return {"ok": true, "why": X_OK, "receipt": receipt}


func _restore(before: Dictionary) -> void:
	flow.meta.canteen = Canteen.from_dict(JSON.parse_string(JSON.stringify(before)), flow.items)
