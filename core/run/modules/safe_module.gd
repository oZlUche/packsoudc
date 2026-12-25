## 保险箱（092，作者定）：放进去的东西**视为已带出** —— 就算这一局行动失败也带得出。
## 287（作者 11-07 选 C）：图上不再单放保险箱点，并进**免费撤离点** ——「托付」给出口那儿接应的人（[method GameFlow.open_safe]）。
## 一局一块格子、整局共用：关上（或者走开）时放进去的那几件交出去（[member sealed]），拿不回来；**空格照旧能放**，出口还开着就能回来再托。
##
## 101 第 0 / 1 刀的样板模块：状态（容器、锁没锁）、存档、接线全在这里，[RunState] 一行都不认识保险箱。
## 自己接两处：走开就锁上（`RunState.leaving`）、节点事件问「还能开吗」（`RunHooks` 的 `safe_open`）。
## 取它用 [method of]。
class_name SafeModule
extends RunModule

const ID := &"safe"
## 容器 id（092 就是 3，存档里按它认 —— 别改）
const CONTAINER_ID := 3

## 关上了：里面的 n 件送回基地，不能再改
signal closed(count: int)

## 几格。内容里写默认，局外成长（[member MetaRules.safe_size]）在开局时按 `module_inputs` 覆盖
@export var size: Vector2i = Vector2i(3, 3)

var inventory: GridInventory = null
## 092 时代整块锁上；287 起不再整块锁（老档读进来转成 [member sealed]）
var locked: bool = false
## 287：已经交出去的件（uid → true）：拿不回来、不能挪出格子
var sealed: Dictionary = {}
## P06-1：信使背囊这一趟已经远程托付了几次。随远征存档，换包、重载、换区都不清零；老档没这个键 = 0
var remote_used: int = 0
## 读档拿到的那份，等 install 里有内容库了再还原
var _saved: Dictionary = {}


## 这一局的保险箱模块（没装返回 null）
static func of(run: RunState) -> SafeModule:
	return run.module(ID) as SafeModule if run != null else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if inventory == null:
		var want: Vector2i = run.module_input(ID).get("size", size)
		size = want if want.x > 0 and want.y > 0 else size
		var saved_grid: Variant = _saved.get("inventory", null)
		if saved_grid is Dictionary:
			var lost: Array = []     # 173：原位放不回的先箱里找空位、再落地
			inventory = GridInventory.from_dict(saved_grid as Dictionary, run.items, Vector2i.ZERO, lost)
			inventory.id = CONTAINER_ID
			size = inventory.size
			for inst in lost:
				run.rehome(inst, inventory, "modules.safe")
		else:
			inventory = GridInventory.new(size, CONTAINER_ID, false)
		locked = bool(_saved.get("locked", locked))
		for u in _saved.get("sealed", []):
			sealed[int(u)] = true
		if locked:     # 287：老档整块锁着的 —— 里面的都算交出去了，格子还能用
			for inst in inventory.items():
				sealed[(inst as ItemInstance).uid] = true
			locked = false
	# 作者定：走开 = 关上（里面有东西才算关）。走一步、被事件挪走都在真正动之前发 leaving
	var previous := inventory.accept_filter
	inventory.accept_filter = func(def: ItemDef) -> bool:
		return def.id != &"scrap_launcher" and (not previous.is_valid() or bool(previous.call(def)))
	if not run.leaving.is_connected(_on_leaving):
		run.leaving.connect(_on_leaving)
	run.hooks.register(&"safe_open", is_open)     # 092：锁上的保险箱再踩上去不开
	run.hooks.register(&"entrust_open", entrust_at)


## 287：[param node] 上能不能托付 —— 免费撤离点、出口没关、托付还开着
func entrust_at(node: MapNode) -> bool:
	if _run == null or node == null or NodeEvents.effective_type(node) != &"extract" or PaidExtracts.fee_of(node) > 0:
		return false
	var cd := CountdownModule.of(_run)
	return (cd == null or not cd.extract_closed(node)) and not _run.hooks.extract_out_of_reach(node) and is_open()


## 还能开（装了、没锁）
func is_open() -> bool:
	if paused:
		return false
	return inventory != null and not locked


## 287：这一件已经交出去了（拿不回来）
func is_sealed(uid: int) -> bool:
	return sealed.has(uid)


## 关上：格子里还没交出去的几件交出去，不能再拿回；空格留着。没有新放的不算关。返回这次交没交
func lock() -> bool:
	if paused:
		return false
	if locked or inventory == null:
		return false
	var fresh := 0
	for inst in inventory.items():
		var uid := (inst as ItemInstance).uid
		if not sealed.has(uid):
			sealed[uid] = true
			TempLayers.clear(inst as ItemInstance)     # P04：确认托付清除临时层，次数不退
			fresh += 1
	if fresh == 0:
		return false
	if _run != null and _run.map != null and _run.travel != null:
		for id_ in _run.map.node_ids():
			if _run.map.get_node(id_).type == &"safe":
				_run.travel.mark_visited(id_)     # 老档的保险箱点：交过就灰
	closed.emit(fresh)
	return true


## 里面的件数（没装就是 0）
func item_count() -> int:
	return inventory.item_count() if inventory != null else 0


func to_dict() -> Dictionary:
	var inv: Variant = null
	if inventory != null:
		inv = inventory.to_dict()
	var out := {
		"inventory": inv,
		"locked": locked,
		"sealed": sealed.keys(),
	}
	if remote_used > 0:
		out["remote_used"] = remote_used     # P06-1：没用过不写键，旧档逐字节不变
	return out


func restore(d: Dictionary) -> void:
	_saved = d.duplicate(true)
	locked = bool(d.get("locked", false))
	remote_used = maxi(0, int(d.get("remote_used", 0)))


func _on_leaving(_node_id: int) -> void:
	lock()


#region P06-1 信使远程托付
## 和普通托付共用这一块格子（[member inventory]）、同一份 [member sealed]：先交的占着格子，后交的只能用剩下的空格。
## 不看地点（不用站在免费撤离点上），每趟按棋盘上生效的信使背囊给的次数（[member ItemDef.bag_entrust_uses]，几只包取最大，不相加），一次一件。
## 送出即封存，拿不回来；格子里还有没交出去的（普通托付的草稿）时不送，免得连带封存它们。

## 拒绝的原因（界面按 `entrust_remote.why_<原因>` 取文案）
const WHY_OVER := "over"               # 这一趟已经结束
const WHY_NO_MESSENGER := "no_messenger"     # 棋盘上没有生效的信使背囊
const WHY_NO_USES := "no_uses"         # 这一趟的次数用完了
const WHY_DRAFTS := "drafts"           # 托付格子里还有没交出去的
const WHY_GONE := "gone"               # 这一件不在棋盘或地上（不是你手上的）
const WHY_BAG := "bag"                 # 包不进托付
const WHY_KEPT := "kept"               # 动不了的（随身之物、扎根、基石、锁着的）
const WHY_COMMISSION := "commission"   # 委托物
const WHY_RUN_ONLY := "run_only"     # GARDENER-02：只在本趟有用的
const WHY_MERCHANT := "merchant"       # 还没成交的商人货
const WHY_NO_ROOM := "no_room"         # 剩下的空格放不下它（按它的真实形状和能转的朝向）
const WHY_STALE := "stale"             # 确认时和预览时不一样了（来源位置、数量、落点、次数变了）


## 这一趟一共能远程托付几次：棋盘上生效的包里 [member ItemDef.bag_entrust_uses] 的最大值（没有信使背囊 = 0）
func remote_allowance() -> int:
	if _run == null or _run.board == null:
		return 0
	var most := 0
	for inst in _run.board.bags():
		most = maxi(most, (inst as ItemInstance).def.bag_entrust_uses)
	return most


## 还剩几次（不会是负数）
func remote_left() -> int:
	return maxi(0, remote_allowance() - remote_used)


## 托付格子里还没交出去的那几件（普通托付的草稿）
func drafts() -> Array[int]:
	var out: Array[int] = []
	if inventory == null:
		return out
	for inst in inventory.items():
		if not sealed.has((inst as ItemInstance).uid):
			out.append((inst as ItemInstance).uid)
	out.sort()
	return out


## 这一趟还能不能远程托付（不看是哪一件）。能 = 空串
func remote_why() -> String:
	if _run == null or inventory == null or _run.is_over():
		return WHY_OVER
	if remote_allowance() <= 0:
		return WHY_NO_MESSENGER
	if remote_left() <= 0:
		return WHY_NO_USES
	if not drafts().is_empty():
		return WHY_DRAFTS
	return ""


## 只读预览：把 [param uid] 远程托付出去会落在哪。一格都不动。
## 返回 {why, uid, def, count, from（"board" / "ground"）, from_origin, from_rot, origin, rot, cells, left, key}；why 非空 = 不能送
func remote_plan(uid: int) -> Dictionary:
	return _plan(uid, remote_why())


## COLLECTOR-04 专人运输：和信使托付同一套规则、同一块格子，只是不要信使背囊、不占它的次数。能 = 空串
func courier_why() -> String:
	if _run == null or inventory == null or not is_open() or _run.is_over():
		return WHY_OVER
	return "" if drafts().is_empty() else WHY_DRAFTS


## 专人运输的只读预览，内容同 [method remote_plan]
func courier_plan(uid: int) -> Dictionary:
	return _plan(uid, courier_why())


func _plan(uid: int, why: String) -> Dictionary:
	var out := {"why": "", "uid": uid, "def": "", "count": 0, "from": "", "from_origin": Vector2i.ZERO, "from_rot": 0,
		"origin": Vector2i.ZERO, "rot": 0, "cells": [] as Array[Vector2i], "left": remote_left(), "sid": "", "state": "", "key": ""}
	if why != "":
		out["why"] = why
		return out
	var from := _run.holder_of(uid)
	var inst := from.get_item(uid) if from != null else null
	if inst == null or inst.def == null:
		out["why"] = WHY_GONE
		return out
	out["def"] = String(inst.def.id)
	out["count"] = inst.stack_count()
	out["from"] = "board" if from == _run.board else "ground"
	out["from_origin"] = inst.origin
	out["from_rot"] = inst.rotation
	if _run._merchant_owns(uid):
		why = WHY_MERCHANT
	elif inst.def.is_commission():
		why = WHY_RUN_ONLY if inst.def.is_run_only() else WHY_COMMISSION
	elif inst.is_pinned() or (from == _run.board and _run.board.keeps(uid)) or inst.is_locked_by_player() or LoanCase.is_loan(inst):
		why = WHY_KEPT
	elif not MetaState.keeps(inst.def):
		why = WHY_BAG
	elif inst.is_issued():
		why = WHY_KEPT     # COLLECTOR-07：借来的贵宾通行证送不走
	if why != "":
		out["why"] = why
		return out
	var fit := inventory.find_first_fit(inst.def, true)
	if not bool(fit["found"]):
		out["why"] = WHY_NO_ROOM
		return out
	out["origin"] = fit["origin"]
	out["rot"] = int(fit["rotation"])
	var cells: Array[Vector2i] = []
	for c in inst.def.shape.cells_rotated(int(fit["rotation"])):
		cells.append((c as Vector2i) + (fit["origin"] as Vector2i))
	out["cells"] = cells
	out["sid"] = _run.session_tag
	out["state"] = JSON.stringify(inst.state, "", true).sha256_text()
	out["key"] = _plan_key(out)
	return out


## 确认用的钥匙：编号、定义、数量、来源位置、落点、已用次数，加上这一局本次载入的标识（[member RunState.session_tag]）
## 和实物完整状态的摘要 —— 任何一样变了就不认（QA-Entrust-Session：换档 / 切回 / 重读后的旧确认都对不上）
static func _plan_key(p: Dictionary) -> String:
	return "%d|%s|%d|%s|%s|%d|%s|%d|%d|%s|%s" % [int(p["uid"]), String(p["def"]), int(p["count"]), String(p["from"]),
		str(p["from_origin"]), int(p["from_rot"]), str(p["origin"]), int(p["rot"]), int(p["left"]),
		String(p.get("sid", "")), String(p.get("state", ""))]


## 确认远程托付：重新核对一遍（[param key] 是预览给的 `key`），然后从原处拿出、清临时层、放进格子、封存、记一次 —— 一起做完。
## 不能送就一格不动。返回 {why, undo}：why 空 = 送出了；undo 给 [method undo_remote]（存档写不进时整笔退回）
func remote_entrust(uid: int, key: String) -> Dictionary:
	return _entrust(uid, key, remote_plan(uid), 1)


## 专人运输送走 [param uid]：同 [method remote_entrust]，不记信使的次数
func courier_entrust(uid: int, key: String) -> Dictionary:
	return _entrust(uid, key, courier_plan(uid), 0)


func _entrust(uid: int, key: String, plan: Dictionary, uses: int) -> Dictionary:
	if String(plan["why"]) != "":
		return {"why": plan["why"], "undo": {}}
	if key != String(plan["key"]):
		return {"why": WHY_STALE, "undo": {}}
	var from := _run.holder_of(uid)
	var inst := from.get_item(uid)
	var undo := {"uid": uid, "from": plan["from"], "origin": inst.origin, "rot": inst.rotation, "state": inst.state.duplicate(true), "uses": uses}
	if from == _run.storage:
		undo["index"] = _run.storage.index_of(uid)
		undo["spot"] = _run.storage.spot_of(uid)
		undo["tilt"] = _run.storage.tilt_of(uid)
	if from.remove(uid) == null:
		return {"why": WHY_GONE, "undo": {}}
	if not inventory.place(inst, plan["origin"], int(plan["rot"])):
		_put_back(inst, undo)     # 预览刚核对过放得下，这里只是兜底
		return {"why": WHY_NO_ROOM, "undo": {}}
	TempLayers.clear(inst)     # P04：确认托付清除临时层，次数不退
	sealed[uid] = true
	remote_used += uses
	closed.emit(1)
	return {"why": "", "undo": undo}


## 存档写不进时整笔退回：从格子里拿出来、放回原处（棋盘原位 / 地上原来的位置）、临时层还原、解封、次数退一次
func undo_remote(undo: Dictionary) -> bool:
	if undo.is_empty() or inventory == null:
		return false
	var uid := int(undo["uid"])
	var inst := inventory.remove(uid)
	if inst == null:
		return false
	sealed.erase(uid)
	remote_used = maxi(0, remote_used - int(undo.get("uses", 1)))
	inst.state = (undo["state"] as Dictionary).duplicate(true)
	return _put_back(inst, undo)


func _put_back(inst: ItemInstance, undo: Dictionary) -> bool:
	if String(undo["from"]) == "board":
		return _run.board.put_back(inst, undo["origin"], int(undo["rot"]))
	var ok := _run.storage.insert(inst, int(undo.get("index", -1)), undo.get("spot", ItemStash.NO_SPOT))
	if ok and undo.has("tilt"):
		_run.storage.set_tilt(inst.uid, float(undo["tilt"]))
	return ok
#endregion
