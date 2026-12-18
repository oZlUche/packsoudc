## MOD-136：科技上交区的拖入移交与退件。站在 [Mod05CampHost] 外面，围绕原 TechService.deposit
## （「东西已经离开仓库：拖进上交区的那一件」）：
## lift 把一件从仓库拿到手上（离仓、记原页原位原朝向，尚在拖动，不算已交）；quote 对选定科技只读出一张凭据
## （科技、当前级、那一件的 UID 与种类、本级还差几件、已交几件）；drop 重核研究开关、级别、手上那件、缺料与已交，
## 过了才调一次 TechService.deposit，再核对结果（只加一件进度、不再从仓库扣件、等级不动）。
## drop 被拒、cancel 撤销时把那件交还仓库原位；原位放不下就找空位；仍放不下留一条可核对的待处理记录，不静默丢弃。
## 同一请求号成交后重发只回原结果，写盘失败时重发只重试写盘。已交的 UID 记账，同一件不会记第二次。
## 已学效果、正式拖拽组件本卡不碰。
class_name Mod136ResearchDrop
extends RefCounted

const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")

const PREFIX := "mod136:"
const X_BUSY := PREFIX + "busy"        # 手上已经拿着一件
const X_GONE := PREFIX + "gone"        # 要拿的那件不在仓库
const X_EMPTY := PREFIX + "empty"      # 手上没有东西
const X_OTHER := PREFIX + "other"      # 凭据上的那件不是手上这件（含同名另一件）
const X_TECH := PREFIX + "tech"        # 没有这项科技
const X_MAX := PREFIX + "max"          # 已满级
const X_LEVEL := PREFIX + "level"      # 凭据的级别不是现在的级别
const X_NEED := PREFIX + "need"        # 这件本级已交满 / 不需要
const X_STALE := PREFIX + "stale"      # 已交进度或缺料与凭据不同
const X_GIVEN := PREFIX + "given"      # 这个 UID 已经交过一次
const X_REQ := PREFIX + "req"          # 同一请求号配了另一张凭据
const X_DIFF := PREFIX + "diff"        # 原服务的结果和应有的对不上（不该出现；出现就照实回报）

const BACK_HOME := "home"              # 回到原页原位
const BACK_MOVED := "moved"            # 原位被占，放到别的空位
const BACK_STRANDED := "stranded"      # 仓库放不下，留待处理记录

var host: Mod05CampHost = null
var hand: Dictionary = {}          # 尚在拖动：{"uid", "item"(ItemInstance.to_dict), "page"}；空 = 手上没东西
var given: Dictionary = {}         # 已交：UID 字符串 → {"tech", "level", "item"}
var stranded: Array = []           # 待处理：[{"uid", "item", "why"}]
var receipts: Dictionary = {}      # 请求号 → {"ticket", "res"}


func _init(p_host: Mod05CampHost) -> void:
	host = p_host


func _flow_ok() -> bool:
	return host != null and host.flow != null and host.flow.meta != null


func _def(id: StringName) -> TechDef:
	return host.flow.tech_of(id)


func holding() -> int:
	return int(hand.get("uid", -1)) if not hand.is_empty() else -1


#region 拿起 / 撤销
## 从仓库拿起一件（离仓，尚在拖动）。不问研究开关：拖动本身是仓库操作；交不交在 drop 时定
func lift(uid: int) -> Dictionary:
	if not _flow_ok():
		return {"ok": false, "why": H.PREFIX + H.WHY_NO_SERVICE}
	if not hand.is_empty():
		return {"ok": false, "why": X_BUSY}
	var wh := host.flow.meta.warehouse
	var page := wh.page_of(uid)
	if page < 0:
		return {"ok": false, "why": X_GONE}
	var inst := wh.remove(uid)
	hand = {"uid": inst.uid, "item": inst.to_dict(), "page": page}
	return {"ok": true, "why": "", "uid": inst.uid, "item": String(inst.def.id)}


## 撤销：手上那件交还仓库
func cancel() -> Dictionary:
	if hand.is_empty():
		return {"ok": false, "why": X_EMPTY, "back": ""}
	return {"ok": true, "why": "", "back": _give_back(X_EMPTY)}


## 交还原持有方：原页原位原朝向 → 别的空位 → 待处理记录
func _give_back(why: String) -> String:
	var row := hand
	hand = {}
	var inst := ItemInstance.from_dict(row["item"], host.flow.items)
	var wh := host.flow.meta.warehouse
	if inst != null and wh.place(inst, inst.origin, inst.rotation, int(row["page"])):
		return BACK_HOME
	if inst != null and wh.try_add(inst, true):
		return BACK_MOVED
	stranded.append({"uid": int(row["uid"]), "item": (row["item"] as Dictionary).duplicate(true), "why": why})
	return BACK_STRANDED
#endregion


#region 凭据 / 放下
## 只读：手上那件对选定科技的凭据。换科技 = 换一项再报一次，不动手上那件
func quote(id: StringName) -> Dictionary:
	if not _flow_ok():
		return {"ok": false, "why": H.PREFIX + H.WHY_NO_SERVICE, "ticket": {}}
	if hand.is_empty():
		return {"ok": false, "why": X_EMPTY, "ticket": {}}
	var def := _def(id)
	if def == null:
		return {"ok": false, "why": X_TECH, "ticket": {}}
	if TechService.next_tier(host.flow.meta, def) == null:
		return {"ok": false, "why": X_MAX, "ticket": {}}
	var t := _ticket(id, int(hand["uid"]), StringName(String((hand["item"] as Dictionary).get("def", ""))))
	if int(t["need"]) <= 0:
		return {"ok": false, "why": X_NEED, "ticket": t}
	return {"ok": true, "why": "", "ticket": t}


func _ticket(id: StringName, uid: int, item: StringName) -> Dictionary:
	var meta := host.flow.meta
	var def := _def(id)
	return {"tech": String(id), "level": TechService.level(meta, id), "uid": uid, "item": String(item),
		"need": int(TechService.needed(meta, def).get(String(item), 0)) if def != null else 0,
		"dep": TechService.deposited(meta, id, item)}


## 放进上交区。被拒时手上那件交还（同号配另一张凭据除外：那是请求号问题，手上照旧）
func drop(ticket: Dictionary, req: String) -> Dictionary:
	if receipts.has(req):
		return _replay(ticket, req)
	if not _flow_ok():
		return _no(H.PREFIX + H.WHY_NO_SERVICE)
	if hand.is_empty():
		return _no(X_EMPTY)
	var uid := int(ticket.get("uid", -1))
	if uid != int(hand["uid"]):
		return _back(X_OTHER)
	if given.has(str(uid)):
		return _back(X_GIVEN)
	var r := host.ask("tech.submit")
	if not bool(r["ok"]):
		return _back(H.refused(r))
	var id := StringName(String(ticket.get("tech", "")))
	var def := _def(id)
	if def == null:
		return _back(X_TECH)
	var meta := host.flow.meta
	if TechService.next_tier(meta, def) == null:
		return _back(X_MAX)
	if TechService.level(meta, id) != int(ticket.get("level", -1)):
		return _back(X_LEVEL)
	var item := StringName(String((hand["item"] as Dictionary).get("def", "")))
	var now := _ticket(id, uid, item)
	if int(now["need"]) <= 0:
		return _back(X_NEED)
	if not _same(now, ticket):
		return _back(X_STALE)
	var item_def := host.flow.items.get_def(item)
	var held0 := meta.warehouse.item_count()
	var levels0 := _ints(meta.tech_levels)
	if not TechService.deposit(meta, def, item_def):
		return _back(X_DIFF)
	var dep := TechService.deposited(meta, id, item)
	var ok: bool = dep == int(now["dep"]) + 1 and meta.warehouse.item_count() == held0 \
		and not meta.warehouse.has_item(uid) and _ints(meta.tech_levels) == levels0
	given[str(uid)] = {"tech": String(id), "level": int(now["level"]), "item": String(item)}
	hand = {}
	var res := {"ok": ok, "why": "" if ok else X_DIFF, "dep": dep, "back": ""}
	res["saved"] = host.flow.save_meta()
	res["replay"] = false
	receipts[req] = {"ticket": _norm(ticket), "res": res.duplicate(true)}
	return res


func _back(why: String) -> Dictionary:
	var out := _no(why)
	out["back"] = _give_back(why)
	return out


func _replay(ticket: Dictionary, req: String) -> Dictionary:
	var old: Dictionary = receipts[req]
	if not _same(old["ticket"], ticket):
		return _no(X_REQ)
	var res: Dictionary = (old["res"] as Dictionary).duplicate(true)
	if not bool(res["saved"]) and _flow_ok():
		res["saved"] = host.flow.save_meta()     # 只重试写盘，不再记投料
		(old["res"] as Dictionary)["saved"] = res["saved"]
	res["replay"] = true
	return res
#endregion


static func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "dep": -1, "back": "", "saved": false, "replay": false}


static func _ints(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k in d:
			out[String(k)] = int(d[k])
	return out


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return _norm(a) == _norm(b)


## 存读后数字可能变成浮点：统一整数化
static func _norm(v: Variant) -> Variant:
	if v is float:
		return int(v)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_norm(x))
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			out[String(k)] = _norm(v[k])
		return out
	return v


#region 存读
func to_dict() -> Dictionary:
	return {"hand": hand.duplicate(true), "given": given.duplicate(true), "stranded": stranded.duplicate(true),
		"receipts": receipts.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	hand = _norm(d.get("hand", {}))
	given = _norm(d.get("given", {}))
	stranded = _norm(d.get("stranded", []))
	receipts = {}
	var src: Dictionary = d.get("receipts", {})
	for req in src:
		var row: Dictionary = src[req]
		receipts[String(req)] = {"ticket": _norm(row.get("ticket", {})), "res": _norm(row.get("res", {}))}
#endregion
