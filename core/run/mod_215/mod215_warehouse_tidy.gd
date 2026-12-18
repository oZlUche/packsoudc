## MOD-215：仓库单页和跨页整理的预览与提交。对照 [method GridTidy.tidy] / [method GridTidy.tidy_all]（仓库页、整备页的「整理」键）：
## 原来按下就排，排完不写局外（要等别的动作顺带写），也没有预览；排不开时原样不动、返回 false。
## 这里：
##   [method preview] 在每页的副本上用同一套 [method GridTidy.sorter] 和同一段整理代码跑一遍，给出每件的去处（页、坐标、朝向）、
##   挪了几件，和一份报价（绑存档位、模式、范围、当前页、页数，以及每页的尺寸和每件的号、定义、占格、坐标、朝向）。
##   [method confirm] 先按报价重查，对不上就拒；再在真页上跑同一段代码，结果和预览不一样就整批退回；写局外，写不成也整批退回。
##   同一请求号成了只做一次，拒过的请求号可以再试。
## 开关：[constant KEY_TIDY] 关 = 不整理（手动搬照旧）；[constant KEY_CROSS] 关 = 不跨页，当前页照样能整。没写 = 开。
## 只认局外仓库的自由页；不碰带回来的棋盘、页数、售卖资格、锁、置入序号，也不发置入信号。
class_name Mod215WarehouseTidy
extends RefCounted

const KEY_TIDY := &"warehouse.tidy"
const KEY_CROSS := &"warehouse.tidy_cross"

const SCOPE_PAGE := "page"
const SCOPE_ALL := "all"

const NO_META := "mod215:no_meta"
const OFF := "mod215:off"
const CROSS_OFF := "mod215:cross_off"
const READ_ONLY := "mod215:read_only"
const BAD_SCOPE := "mod215:bad_scope"
const BAD_PAGE := "mod215:bad_page"
const BAD_MODE := "mod215:bad_mode"
const NOT_FREE := "mod215:not_free"      # 不是自由页（要求包的格子）
const EMPTY := "mod215:empty"
const CANT_FIT := "mod215:cant_fit"      # 排完放不回去（异形件装箱）：原样不动
const STALE := "mod215:stale"
const MISMATCH := "mod215:mismatch"      # 真页排出来和预览不一样：整批退回
const WRITE_FAILED := "mod215:write_failed"

var flow: GameFlow = null
## 请求号 → 回执（只记成了的）
var done: Dictionary = {}


func _init(f: GameFlow) -> void:
	flow = f


func on(key: StringName) -> bool:
	if flow == null:
		return false
	return bool(flow.module_switches.get(String(key), flow.module_switches.get(key, true)))


## 预览。[param mode] 不给 = 记住的排法（[member MetaState.tidy_sort]）；[param scope] page = 只整第 [param page] 页，all = 整个仓库。
## 返回 [code]{ok, why, mode, scope, page, moved, plan: {uid: [页, x, y, 朝向]}, rows, ticket}[/code]
func preview(scope: String = SCOPE_ALL, page: int = 0, mode: int = -1) -> Dictionary:
	var m := _mode(mode)
	var out := {"ok": false, "why": "", "mode": m, "scope": scope, "page": page, "moved": 0, "plan": {}, "rows": [], "ticket": {}}
	var why := _gate(scope, page, m)
	if why != "":
		out["why"] = why
		return out
	var pages := _pages(scope, page)
	var copies: Array[GridInventory] = []
	var keep := ItemInstance._next_uid
	for p in pages:
		copies.append(GridInventory.from_dict(p.to_dict(), flow.items, p.size))
	ItemInstance._next_uid = keep
	var before := _layout(pages, scope, page)
	if not _run(copies, scope, m):
		out["why"] = CANT_FIT
		return out
	var plan := _layout(copies, scope, page)
	var rows: Array = []
	var moved := 0
	var uids: Array = before.keys()
	uids.sort()
	for uid in uids:
		var a: Array = before[uid]
		var b: Array = plan[uid]
		if a != b:
			moved += 1
		var inst := flow.meta.warehouse.get_item(int(uid))
		rows.append({"uid": int(uid), "def": String(inst.def.id), "from": a, "to": b})
	out["ok"] = true
	out["moved"] = moved
	out["plan"] = plan
	out["rows"] = rows
	out["ticket"] = {"scope": scope, "page": page, "mode": m, "ver": _ver(scope, page, m), "plan": plan.duplicate(true)}
	return out


## 提交。返回 [code]{ok, why, replayed, moved, saved, mode, scope, page}[/code]
func confirm(ticket: Dictionary, req: String = "") -> Dictionary:
	if req != "" and done.has(req):
		var again: Dictionary = (done[req] as Dictionary).duplicate(true)
		again["replayed"] = true
		return again
	if ticket.is_empty():
		return _no(STALE, ticket)
	var scope := String(ticket.get("scope", ""))
	var page := int(ticket.get("page", -1))
	var m := int(ticket.get("mode", -1))
	var why := _gate(scope, page, m)
	if why != "":
		return _no(why, ticket)
	if _ver(scope, page, m) != String(ticket.get("ver", "")):
		return _no(STALE, ticket)
	var pages := _pages(scope, page)
	var homes := _layout(pages, scope, page)
	var plan: Dictionary = ticket.get("plan", {})
	var moved := 0
	for uid in homes:
		if homes[uid] != plan.get(uid, []):
			moved += 1
	if moved == 0:
		return _ok(req, {"moved": 0, "saved": false, "mode": m, "scope": scope, "page": page})
	if not _run(pages, scope, m):
		return _no(CANT_FIT, ticket)
	if _layout(pages, scope, page) != plan:
		_back(pages, homes, scope, page)
		return _no(MISMATCH, ticket)
	if not flow.save_meta():
		_back(pages, homes, scope, page)
		return _no(WRITE_FAILED, ticket)
	return _ok(req, {"moved": moved, "saved": true, "mode": m, "scope": scope, "page": page})


func _ok(req: String, r: Dictionary) -> Dictionary:
	r["ok"] = true
	r["why"] = ""
	r["replayed"] = false
	if req != "":
		done[req] = r.duplicate(true)
	return r


func _no(why: String, ticket: Dictionary) -> Dictionary:
	return {"ok": false, "why": why, "replayed": false, "moved": 0, "saved": false, "mode": int(ticket.get("mode", -1)),
		"scope": String(ticket.get("scope", "")), "page": int(ticket.get("page", -1))}


func _mode(mode: int) -> int:
	if mode >= 0:
		return mode
	return flow.meta.tidy_sort if flow != null and flow.meta != null else GridTidy.SORT_KIND


func _gate(scope: String, page: int, mode: int) -> String:
	var f := flow
	if f == null or f.meta == null or f.meta.warehouse == null:
		return NO_META
	if not on(KEY_TIDY):
		return OFF
	if scope != SCOPE_PAGE and scope != SCOPE_ALL:
		return BAD_SCOPE
	if scope == SCOPE_ALL and not on(KEY_CROSS):
		return CROSS_OFF
	if mode < 0 or mode >= GridTidy.SORT_COUNT:
		return BAD_MODE
	var wh := f.meta.warehouse
	if page < 0 or page >= wh.page_count():
		return BAD_PAGE
	if not f.writable():
		return READ_ONLY
	var n := 0
	for p in _pages(scope, page):
		if p == null or p.requires_bag:
			return NOT_FREE
		n += p.item_count()
	if n == 0:
		return EMPTY
	return ""


func _pages(scope: String, page: int) -> Array[GridInventory]:
	var wh := flow.meta.warehouse
	if scope == SCOPE_PAGE:
		return [wh.page(page)] as Array[GridInventory]
	return wh.pages.duplicate()


## 原整理代码：单页 [method GridTidy.tidy]，跨页 [method GridTidy.tidy_all]（同一个 [method GridTidy.sorter]）
func _run(pages: Array[GridInventory], scope: String, mode: int) -> bool:
	if scope == SCOPE_PAGE:
		return GridTidy.tidy(pages[0], mode)
	return GridTidy.tidy_all(pages, mode)


## uid → [页号, x, y, 朝向]（页号按仓库页序）
func _layout(pages: Array[GridInventory], scope: String, page: int) -> Dictionary:
	var out := {}
	for i in pages.size():
		var at := page if scope == SCOPE_PAGE else i
		for v in pages[i].items():
			var inst := v as ItemInstance
			out[inst.uid] = [at, inst.origin.x, inst.origin.y, inst.rotation]
	return out


## 报价：存档位、模式、范围、当前页、页数；每页尺寸、自由与否；每件号、定义、占格、坐标、朝向
func _ver(scope: String, page: int, mode: int) -> String:
	var wh := flow.meta.warehouse
	var parts: Array = [flow.slot, mode, scope, page, wh.page_count()]
	for i in wh.page_count():
		var p := wh.page(i)
		var items: Array = []
		for v in p.items():
			var inst := v as ItemInstance
			items.append([inst.uid, String(inst.def.id), inst.def.cell_count(), inst.origin.x, inst.origin.y, inst.rotation])
		items.sort()
		parts.append([i, p.size.x, p.size.y, p.requires_bag, items])
	return JSON.stringify(parts).md5_text().substr(0, 12)


## 整批退回：拿下这几页的东西，按原页原坐标原朝向放回（同仓库内挪位，不算置入）
func _back(pages: Array[GridInventory], homes: Dictionary, scope: String, page: int) -> void:
	var all: Array[ItemInstance] = []
	for p in pages:
		p.begin_batch()
	for p in pages:
		for v in p.items():
			all.append(v as ItemInstance)
	for inst in all:
		for p in pages:
			if p.has_item(inst.uid):
				p.remove(inst.uid)
	for inst in all:
		var h: Array = homes[inst.uid]
		var into: GridInventory = pages[0] if scope == SCOPE_PAGE else pages[int(h[0])]
		if scope == SCOPE_PAGE and int(h[0]) != page:
			continue
		inst.container_id = into.id
		into.place(inst, Vector2i(int(h[1]), int(h[2])), int(h[3]))
	for p in pages:
		p.end_batch()
