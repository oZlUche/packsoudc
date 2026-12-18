## MOD-218：整包（带内容物的既有包）跨容器搬动与失败复位，对照 [method InventoryService.move]（指定格整体搬）
## 与 [method InventoryService.transfer_auto]（自动逐件接收：包先进、内容物再各自进，失败逆序退回）。
## plan 在两端容器的副本上跑一遍原版，给出成败与每件落点（只读）；commit 核凭据后在真容器上跑原版，
## 再核结果与预览一致、失败时源容器原样（无残留）、每个容器至多一次批量通知。不接一键拾取、替换包、开局借包。
class_name Mod218BagMove
extends RefCounted


static func _copy(c: ItemContainer, db: ItemDatabase) -> ItemContainer:
	if c is GridInventory:
		var g := c as GridInventory
		var out := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())), db, g.size)
		out.id = g.id
		out.requires_bag = g.requires_bag
		out.loose_cells = g.loose_cells
		out.only_tags = g.only_tags.duplicate()
		out.reject_tags = g.reject_tags.duplicate()
		out.accept_filter = g.accept_filter
		return out
	var s := ItemStash.from_dict(JSON.parse_string(JSON.stringify((c as ItemStash).to_dict())), db)
	s.id = c.id
	return s


## 一个容器的布局：网格按 uid 排 [uid, x, y, rot]；列表按顺序 uid
static func layout(c: ItemContainer) -> Array:
	var out: Array = []
	for it in c.items():
		var i := it as ItemInstance
		out.append([i.uid, i.origin.x, i.origin.y, i.rotation] if c is GridInventory else [i.uid])
	if c is GridInventory:
		out.sort()
	return out


static func stamp(from: ItemContainer, to: ItemContainer) -> String:
	return JSON.stringify([from.id, layout(from), to.id, layout(to)]).md5_text()


static func _run(from: ItemContainer, uid: int, to: ItemContainer, mode: String, origin: Vector2i, rot: int) -> bool:
	if mode == "grid":
		return InventoryService.move(from as GridInventory, uid, to as GridInventory, origin, rot)
	return InventoryService.transfer_auto(from, uid, to)


## 包和它身上的件（内容物 + 跨包物）uid
static func members(from: GridInventory, uid: int) -> Array:
	var out: Array = [uid]
	out.append_array(from.contents_of(uid))
	for s in from.straddlers_of(uid):
		if not out.has(s):
			out.append(s)
	return out


static func plan(from: GridInventory, uid: int, to: ItemContainer, db: ItemDatabase, mode: String = "auto",
		origin: Vector2i = Vector2i.ZERO, rot: int = 0, cfg: Variant = {}) -> Dictionary:
	var key := Mod218Keys.resolve(cfg)
	var out := {"ok": false, "why": "", "uid": uid, "mode": mode, "origin": [origin.x, origin.y], "rot": rot,
		"stamp": stamp(from, to), "members": [], "after_from": [], "after_to": [], "detail": [],
		"assist": bool(key["on"]), "assist_why": String(key["why"])}
	if from == null or to == null or not from.has_item(uid):
		out["why"] = "missing"
		return out
	if not from.is_bag_with_contents(uid):
		out["why"] = "not_loaded_bag"
		return out
	if mode == "grid" and not (to is GridInventory):
		out["why"] = "not_grid"
		return out
	out["members"] = members(from, uid)
	var f2 := _copy(from, db) as GridInventory
	var t2: ItemContainer = f2 if to == from else _copy(to, db)
	var done := _run(f2, uid, t2, mode, origin, rot)
	out["after_from"] = layout(f2)
	out["after_to"] = layout(t2)
	if not done:
		out["why"] = "refused"
		return out
	out["ok"] = true
	if bool(key["on"]):
		for m in out["members"]:
			var i := t2.get_item(int(m))
			out["detail"].append({"uid": int(m), "def": String(i.def.id) if i != null else "", "at": [i.origin.x, i.origin.y, i.rotation] if i != null else []})
	return out


static func commit(from: GridInventory, to: ItemContainer, p: Dictionary) -> Dictionary:
	var out := {"ok": false, "why": "", "notices": {}}
	if String(p.get("stamp", "")) != stamp(from, to):
		out["why"] = "changed"
		return out
	if not bool(p.get("ok", false)):
		out["why"] = String(p.get("why", "refused"))
		return out
	var before_from := layout(from)
	var notices := {"from": 0, "to": 0}
	var on_from := func() -> void: notices["from"] += 1
	var on_to := func() -> void: notices["to"] += 1
	from.changed.connect(on_from)
	if to != from:
		to.changed.connect(on_to)
	var done := _run(from, int(p["uid"]), to, String(p["mode"]), Vector2i(int(p["origin"][0]), int(p["origin"][1])), int(p["rot"]))
	from.changed.disconnect(on_from)
	if to != from:
		to.changed.disconnect(on_to)
	out["notices"] = notices
	if not done:
		out["why"] = "refused_live" if layout(from) == before_from else "residue"
		return out
	if layout(from) != p["after_from"] or layout(to) != p["after_to"]:
		out["why"] = "diverged"
		return out
	out["ok"] = true
	return out
