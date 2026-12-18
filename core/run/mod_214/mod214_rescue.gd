## MOD-214：仓库救援入库与临时页回收，对照 [method Warehouse.rescue]。
## plan 只读：先看准入（refused），再按页序找第一页放得下的位置（允许旋转，同原版 try_add）；都放不下就看一张空页放不放得下
## （放得下 = 只需加 1 页；放不下 = oversize：原版会白加 [constant Warehouse.RESCUE_PAGES] 页再失败）。
## commit 按凭据提交：只加成功所需的那一页；放不进或写盘失败整段退回 —— 本次加的页收掉，原有空页（含尾部空页）不删，件留在调用方手里。
## 已在仓库里的同一件 already_in，不重入。不管科技缩页、奖励发放、入库重试。
class_name Mod214Rescue
extends RefCounted


static func stamp(wh: Warehouse) -> String:
	var parts: Array = [wh.page_count()]
	for p in wh.pages:
		parts.append(p.items().map(func(i: ItemInstance) -> Array: return [i.uid, i.origin.x, i.origin.y, i.rotation]))
	return JSON.stringify(parts).md5_text()


static func plan(wh: Warehouse, inst: ItemInstance, cfg: Variant = {}) -> Dictionary:
	var key := Mod214Keys.resolve(cfg)
	var out := {"ok": false, "why": "", "stamp": stamp(wh), "uid": inst.uid if inst != null else -1, "page": -1, "add_pages": 0,
		"origin": [], "rot": 0, "pages_before": wh.page_count(), "detail": {}, "assist": bool(key["on"]), "assist_why": String(key["why"])}
	if inst == null or inst.def == null:
		out["why"] = "no_item"
		return out
	if wh.get_item(inst.uid) == inst:
		out["why"] = "already_in"
		return out
	if not wh.accepts(inst.def):
		out["why"] = "refused"
		return out
	for i in wh.pages.size():
		var fit: Dictionary = wh.pages[i].find_first_fit(inst.def, true)
		if fit["found"]:
			out["ok"] = true
			out["page"] = i
			out["origin"] = [fit["origin"].x, fit["origin"].y]
			out["rot"] = int(fit["rotation"])
			break
	if not bool(out["ok"]):
		var blank := GridInventory.new(wh.page_size, Warehouse.PAGE_ID_BASE + wh.page_count(), false)
		blank.accept_filter = wh.accept_filter
		var fit2: Dictionary = blank.find_first_fit(inst.def, true)
		if not fit2["found"]:
			out["why"] = "oversize"
			return out
		out["ok"] = true
		out["page"] = wh.page_count()
		out["add_pages"] = 1
		out["origin"] = [fit2["origin"].x, fit2["origin"].y]
		out["rot"] = int(fit2["rotation"])
	if bool(key["on"]):
		out["detail"] = {"def": String(inst.def.id), "page": out["page"], "pages": [wh.page_count(), wh.page_count() + int(out["add_pages"])]}
	return out


static func commit(wh: Warehouse, inst: ItemInstance, p: Dictionary, writer: Callable = Callable()) -> Dictionary:
	var out := {"ok": false, "why": "", "page": -1, "added": 0}
	if inst != null and wh.get_item(inst.uid) == inst:
		out["why"] = "already_in"
		return out
	if String(p.get("stamp", "")) != stamp(wh) or int(p.get("uid", -2)) != (inst.uid if inst != null else -1):
		out["why"] = "changed"
		return out
	if not bool(p.get("ok", false)):
		out["why"] = String(p.get("why", "refused"))
		return out
	var before := wh.page_count()
	if int(p["add_pages"]) > 0:
		wh.set_page_count(before + int(p["add_pages"]))
	var page: GridInventory = wh.pages[int(p["page"])]
	var placed := page.place(inst, Vector2i(int(p["origin"][0]), int(p["origin"][1])), int(p["rot"]))
	if not placed:
		wh.set_page_count(before)
		out["why"] = "place_failed"
		return out
	if writer.is_valid() and not bool(writer.call(wh)):
		page.remove(inst.uid)
		wh.set_page_count(before)
		out["why"] = "save_failed"
		return out
	out["ok"] = true
	out["page"] = int(p["page"])
	out["added"] = wh.page_count() - before
	return out
