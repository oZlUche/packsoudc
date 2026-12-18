## MOD-219 收藏切档与批量出售保护：包住原 ItemFavorites.attach / source / has / toggle 与 MetaState.is_favorite、sell_selected，不改它们。
##
## 收藏仍按定义（种类 id）记在当前档局外。本层把三件事分开：
## - 读：[method has] / [method badge] / [method look] 只问，不发 changed、不重画、不写盘
## - 写：[method toggle] 凭单子切；单子记着当时的档位与局外对象，换了档（或来源释放了）旧单拒，不会写进新档
## - 出售保护：照原 sell_selected，[method sell_look] 在局外副本上真跑一遍报跳过数、钱与物品集合
class_name Mod219Fav
extends RefCounted

const PREFIX := "mod219:"
const X_NO_SOURCE := "no_source"     # 没挂局外 / 来源已释放
const X_EDIT_OFF := "edit_off"       # 切收藏关着（非布尔同样）
const X_READONLY := "readonly"       # 当前档只读（更新版本的存档）
const X_NO_DEF := "no_def"
const X_NO_RID := "no_request"
const X_STALE := "stale"
const X_DONE := "done"
const X_MISMATCH := "mismatch"
const X_WRITE := "write_failed"      # 存档写失败：已切回原样

const BLOCKED := [
	"core/inventory/item_favorites.gd toggle: flips whatever meta is attached now; an old press after a slot switch lands in the new slot",
	"core/run/game_flow.gd: favorite toggles are not saved until the next save_meta; no write-failure path",
]


static func new_book() -> Dictionary:
	return {"v": 1, "done": {}}


#region 读（不发信号、不重画、不写）
static func _src() -> MetaState:
	return ItemFavorites.source()


## 当前档有没有收藏这一种（出售保护、图鉴筛选用这个，不看角标开关）
static func has(id: StringName) -> bool:
	var m := _src()
	return m != null and m.is_favorite(id)


## 角标 / 丝带画不画：角标开着且收藏着。关了只是不画，保护照旧
static func badge(id: StringName, cfg: Mod219Config) -> bool:
	return cfg.why(Mod219Config.BADGE) == "" and has(id)


## 切收藏的单子。[param slot] = 当前档位；[param writable] = 当前档可写
static func look(id: StringName, cfg: Mod219Config, slot: int, writable: bool = true) -> Dictionary:
	var m := _src()
	var out := {"ok": false, "why": "", "def": String(id), "slot": slot}
	if m == null:
		out["why"] = PREFIX + X_NO_SOURCE
		return out
	out["obj"] = m.get_instance_id()
	out["on"] = m.is_favorite(id)
	out["target"] = not bool(out["on"])
	if id == &"":
		out["why"] = PREFIX + X_NO_DEF
	elif cfg.why(Mod219Config.EDIT) != "":
		out["why"] = PREFIX + X_EDIT_OFF
	elif not writable:
		out["why"] = PREFIX + X_READONLY
	else:
		out["ok"] = true
	return out
#endregion


#region 写
static func _key(t: Dictionary) -> String:
	return "%d@%d@%s@%s" % [int(t.get("slot", 0)), int(t.get("obj", 0)), String(t.get("def", "")), str(t.get("target", false))]


## 切收藏。[param opts]：slot（当前档位，必给）、writable（缺省真）、save（Callable → bool；假 = 切回原样）。
## 按单子上的目标值设（不是翻）：已经是目标 = 不动、照样出回执。返回 {why, receipt}
static func toggle(ticket: Dictionary, cfg: Mod219Config, book: Dictionary, rid: String, opts: Dictionary = {}) -> Dictionary:
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	var done: Dictionary = book["done"]
	if done.has(rid):
		if String(done[rid]["key"]) != _key(ticket):
			return {"why": PREFIX + X_MISMATCH}
		return {"why": PREFIX + X_DONE, "receipt": (done[rid] as Dictionary).duplicate(true)}
	if not bool(ticket.get("ok", false)):
		return {"why": String(ticket.get("why", PREFIX + X_STALE))}
	if cfg.why(Mod219Config.EDIT) != "":
		return {"why": PREFIX + X_EDIT_OFF}
	if not bool(opts.get("writable", true)):
		return {"why": PREFIX + X_READONLY}
	var m := _src()
	if m == null:
		return {"why": PREFIX + X_NO_SOURCE}
	if int(opts.get("slot", -1)) != int(ticket["slot"]) or m.get_instance_id() != int(ticket["obj"]):
		return {"why": PREFIX + X_STALE + ":slot"}     # 换了档：旧单不写进新档
	var id := StringName(String(ticket["def"]))
	if m.is_favorite(id) != bool(ticket["on"]):
		return {"why": PREFIX + X_STALE}
	var target := bool(ticket["target"])
	var changed := false
	if m.is_favorite(id) != target:
		ItemFavorites.toggle(id)     # 原入口一次（切当前档 + 角标重画）
		changed = true
		if m.is_favorite(id) != target:
			return {"why": PREFIX + X_STALE + ":toggle"}
	if changed and opts.get("save") is Callable and not bool((opts["save"] as Callable).call()):
		ItemFavorites.toggle(id)     # 写不成：切回原样
		return {"why": PREFIX + X_WRITE}
	var rec := {"key": _key(ticket), "slot": int(ticket["slot"]), "def": String(id), "target": target, "changed": changed}
	done[rid] = rec
	return {"why": "", "receipt": rec.duplicate(true)}
#endregion


#region 出售保护
## 一键出售前看一眼：局外副本上真跑原 sell_selected。返回 {count, funds, locked, favorite, sold, kept, funds_after, rows}
static func sell_look(meta: MetaState, uids: Array, ratio: float, items: ItemDatabase, rules: MetaRules = null, techs: Array = []) -> Dictionary:
	var copy := MetaState.from_dict(meta.to_dict(), items, rules if rules != null else meta.rules, techs)
	var rows: Array = []
	for uid in uids:
		var it := meta.warehouse.get_item(int(uid))
		if it == null:
			continue
		rows.append({"uid": it.uid, "def": String(it.def.id), "locked": it.is_locked_by_player(), "favorite": meta.is_favorite(it.def.id)})
	var got := copy.sell_selected(uids, ratio)
	var sold: Array = []
	var kept: Array = []
	for r in rows:
		(kept if copy.warehouse.get_item(int(r["uid"])) != null else sold).append(int(r["uid"]))
	got["sold"] = sold
	got["kept"] = kept
	got["funds_after"] = copy.funds
	got["rows"] = rows
	return got


## 真卖：调原 sell_selected 一次，与 [param seen]（[method sell_look] 的结果）对账；对不上标 check（卖已成交，不退）
static func sell(meta: MetaState, uids: Array, ratio: float, seen: Dictionary) -> Dictionary:
	var got := meta.sell_selected(uids, ratio)
	var sold: Array = []
	for uid in seen.get("sold", []):
		if meta.warehouse.get_item(int(uid)) == null:
			sold.append(int(uid))
	var ok := int(got["count"]) == int(seen.get("count", -1)) and int(got["favorite"]) == int(seen.get("favorite", -1)) \
			and int(got["locked"]) == int(seen.get("locked", -1)) and meta.funds == int(seen.get("funds_after", -1)) \
			and sold == (seen.get("sold", []) as Array)
	got["check"] = not ok
	return got
#endregion
