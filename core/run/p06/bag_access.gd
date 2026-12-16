## P06-2A（docs/collaboration/推进/发布/P06-2A.md）：玩家怎么拿到三只包，出发前看懂牺牲匣。
##
## 1. 探索：信使背囊和牺牲匣在 P06 新局的魔法废墟普通搜索蓝档主抽里，和 P04 的两只包（孤王行囊、铆钉挎包）同档等权。
##    名单与档位在 [constant PATH]，按定义 id 显式放行；默认关。开着时试验配发不再发包（[method GameFlow._grant_trial_bags]）。
## 2. 包架：旅人的旧背包每档在局外免费领一只（[method claim_why] / [method claim]），领过记 [member MetaState.old_pack_claimed]。
## 3. 出发：整备页按真实结算的认法（[P06Protection] + [RunResult] 的去向判定）算生效的匣与能保几件（[method box_preview]）。
class_name P06BagAccess
extends RefCounted

const PATH := "res://data/authoring/balance/p06_bags.json"
## 免费领的那只
const OLD_PACK := &"travelers_old_pack"

## 领取不了的原因（空串 = 能领）
const WHY_OFF := "off"     # P06 试验开关关着：不显示
const WHY_CLAIMED := "claimed"     # 这档领过了：不显示
const WHY_IN_RUN := "in_run"     # 有进行中的远征
const WHY_PENDING := "pending"     # 带回来还没置入的东西、待入库里有一只
const WHY_OWNED := "owned"     # 包架或仓库里已经有真包
const WHY_OCCUPIED := "occupied"     # 别处（集市货架等）占着这件独有道具
const WHY_UNCLEAR := "unclear"     # 定义、包架读不到：说不清
const WHY_NO_ROOM := "no_room"     # 包架没收
const WHY_SAVE_FAILED := "save_failed"     # 存档没写进去，已经退回原样
## 这几种原因按钮照样露出来（压灰 + 说明，资格保留）；其余（关着、领过、已经有了）整块不露
const SHOWN_WHY: Array[String] = [WHY_IN_RUN, WHY_PENDING, WHY_OCCUPIED, WHY_UNCLEAR, WHY_NO_ROOM, WHY_SAVE_FAILED]

static var _cached: Dictionary = {}


#region 探索来源
## 读过的配置（[method load_rules] 的结果）
static func rules() -> Dictionary:
	if _cached.is_empty():
		_cached = load_rules(PATH)
	return _cached


## 测试注入配置用；传空字典 = 下次重新读文件
static func set_rules_for_test(raw: Dictionary) -> void:
	_cached = parse(raw) if not raw.is_empty() else {}


static func load_rules(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return parse({})
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parse(raw if raw is Dictionary else {})


## 校验原始配置：{"on": 开着且没错, "tier": 档位, "ids": 放行的 id, "errors": 问题列表}。有错就当关着
static func parse(raw: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var on: Variant = raw.get("search_source", false)
	if not (on is bool):
		errors.append("search_source 要是 true / false")
		on = false
	var tier_raw: Variant = raw.get("search_tier", 2)
	var tier := -1
	if (tier_raw is int) or (tier_raw is float and is_equal_approx(float(tier_raw), roundf(float(tier_raw)))):
		tier = int(tier_raw)
	if tier < 0 or tier > 4:
		errors.append("search_tier 要是 0～4 的整数")
	var ids: Array[StringName] = []
	var ids_raw: Variant = raw.get("search_ids", [])
	if not (ids_raw is Array):
		errors.append("search_ids 要是 id 列表")
	else:
		for v in ids_raw:
			if not (v is String) or String(v).strip_edges() == "" or String(v) != String(v).strip_edges():
				errors.append("search_ids 里有不是 id 的值")
				continue
			if ids.has(StringName(v)):
				errors.append("search_ids 里 %s 重复" % v)
				continue
			ids.append(StringName(v))
	return {"on": bool(on) and errors.is_empty(), "tier": tier, "ids": ids, "errors": errors}


## 候选来源开着（配置没错）
static func source_on(r: Dictionary = rules()) -> bool:
	return bool(r.get("on", false))


## 这次新局普通搜索要额外放行的包：id → 加进的档位。关着、配置有错、名单里有不是包或独有的定义都返回空（整份不放行）
static func search_tiers(items: ItemDatabase, r: Dictionary = rules()) -> Dictionary:
	var out := {}
	if not source_on(r) or items == null:
		return out
	for id: StringName in r.get("ids", []):
		var d := items.get_def(id)
		if d == null or not d.is_bag or d.is_unique():
			return {}
		out[id] = int(r["tier"])
	return out


## QA-Bag-Save：局内存档里记的放行名单。只认配置名单里的包（是包、不是独有）、档位 = 配置档位；
## 格式不对或任何一项不认，整份不认（这一局不放行）。不看开关：合法开局快照在来源关掉后照样读。配置本身有错也整份不认
static func read_snapshot(raw: Variant, items: ItemDatabase, r: Dictionary = rules()) -> Dictionary:
	var out := {}
	if not (raw is Dictionary) or items == null or not (r.get("errors", []) as Array).is_empty():
		return out
	var ids: Array = r.get("ids", [])
	var tier := int(r.get("tier", -1))
	for k in raw:
		var v: Variant = (raw as Dictionary)[k]
		var whole := v is int or (v is float and is_equal_approx(float(v), roundf(float(v))))
		if not (k is String or k is StringName) or not whole or int(v) != tier or not ids.has(StringName(String(k))):
			return {}
		var d := items.get_def(StringName(String(k)))
		if d == null or not d.is_bag or d.is_unique():
			return {}
		out[StringName(String(k))] = tier
	return out
#endregion


#region 包架领取
## 有没有出了发还没结算的远征（存档里记的出发局还没进结算名单）
static func expedition_open(meta: MetaState) -> bool:
	if meta == null:
		return false
	var id := meta.departed_run
	return id != "" and id != MetaState.NO_RUN and not meta.settled_runs.has(id)


## 能不能领：空串 = 能；否则 WHY_*。[param p06_on]：P06 试验开关；[param run_active]：手上有一局（含读档接回的）
static func claim_why(meta: MetaState, items: ItemDatabase, p06_on: bool, run_active: bool) -> String:
	if not p06_on:
		return WHY_OFF
	if meta == null or items == null:
		return WHY_UNCLEAR
	if meta.old_pack_claimed:
		return WHY_CLAIMED
	var def := items.get_def(OLD_PACK)
	if def == null or not def.is_bag or not def.is_unique() or not BagRack.holds(def) or meta.rack == null or meta.warehouse == null:
		return WHY_UNCLEAR
	if run_active or expedition_open(meta):
		return WHY_IN_RUN
	if _has(meta.reward_pending, OLD_PACK) or (meta.board != null and _has(meta.board.items(), OLD_PACK)):
		return WHY_PENDING
	if meta.rack.count_of(OLD_PACK) > 0 or _has(meta.warehouse.items(), OLD_PACK):
		return WHY_OWNED
	if UniqueItems.owned(OLD_PACK, meta, null, items):
		return WHY_OCCUPIED
	return ""


## 领一只放进包架并记下领过。成了返回 {"uid": 新包的 uid, "next_uid": 领之前的号段}（给 [method undo]），不成返回空。
## 先过 [method claim_why]；这里不存档
static func claim(meta: MetaState, items: ItemDatabase) -> Dictionary:
	var def := items.get_def(OLD_PACK) if items != null else null
	if meta == null or def == null or meta.rack == null:
		return {}
	var before := meta._next_uid
	var inst := ItemInstance.create(def, 0)
	inst.uid = meta.allocate_uid()
	if not meta.rack.insert(inst):
		meta._next_uid = before
		return {}
	meta.old_pack_claimed = true
	meta.changed.emit()
	return {"uid": inst.uid, "next_uid": before}


## 存档没写进去：包撤回、领取记号与号段退回原样
static func undo(meta: MetaState, got: Dictionary) -> void:
	if meta == null or got.is_empty():
		return
	meta.rack.remove(int(got["uid"]))
	meta.old_pack_claimed = false
	meta._next_uid = int(got["next_uid"])
	meta.changed.emit()


static func _has(insts: Array, id: StringName) -> bool:
	return insts.any(func(i) -> bool: return i is ItemInstance and (i as ItemInstance).def != null and (i as ItemInstance).def.id == id)
#endregion


#region 出发前预告
## 整备棋盘上的牺牲匣：{"box": 生效的那只（没有 null）, "boxes": 一共几只, "protect": 战败时能送回的件数}。
## 件数按结算的认法（[RunResult] 去向）：完整在生效匣里、仓库收得下（[method MetaState.keeps]）、不是委托物、不是旧背包（它自己回包架）
static func box_preview(board: GridInventory) -> Dictionary:
	var box := P06Protection.active_box(board)
	var n := 0
	if box != null:
		for uid in P06Protection.boxed(board):
			var inst := board.get_item(uid)
			if inst != null and protectable(inst):
				n += 1
	return {"box": box, "boxes": P06Protection.box_count(board), "protect": n}


## 这件在生效的匣里时战败会不会送回（与 [RunResult] 的去向判定同序：钉住、委托物、旧背包先走自己的去向）
static func protectable(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and not inst.is_pinned() and not inst.def.is_commission() \
		and not inst.def.bag_homing and MetaState.keeps(inst.def)
#endregion
