class_name P06LostPack
extends RefCounted
## P06-3 遗失行囊（docs/collaboration/推进/发布/P06-3.md，C5、C9、C10）：
## 战败结算后，从「未保护损失」（[member RunResult.destinations] 里 target 为 lost 的）投影成二线 [P06LossSelector] 的输入，
## 按候选名单（[constant PATH] 的 `eligible`）取一件，原件（清局内临时层、保留永久属性）做成**一份**行囊记录，
## 结算时由 [method MetaState.absorb] 写进 [member MetaState.lost_pack]。已有一份（哪怕读不懂）就不再生成、不覆盖。
## 本模块只读结算、只写这一局的 [RunResult]；不另写筛选器。

const PATH := "res://data/authoring/balance/p06_loss.json"

## 新记录的状态：等追索（P06-4 起：waiting → active → recovered / expired，[P06Recovery]）
const STATUS_NEW := "waiting"
## 结算里这一件的新去向（原来是 lost）
const TARGET := "lost_pack"
## 一份记录的字段（存档逐字写）
const FIELDS := ["key", "def", "item", "run_id", "chapter", "node", "danger", "difficulty", "lost_at", "chances", "status",
		"remaining", "active_run", "charged_runs"]


## 候选名单与初始机会（作者改数不改代码）。读不到返回空名单 —— 不选任何东西，结算照常
static func load_rules(path: String = PATH) -> Dictionary:
	var out := {"eligible": [], "chances": 3, "finale_bonus": 0}
	if not FileAccess.file_exists(path):
		return out
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary):
		return out
	for id in (data as Dictionary).get("eligible", []):
		if id is String and String(id).strip_edges() != "":
			out["eligible"].append(String(id).strip_edges())
	out["chances"] = maxi(1, int((data as Dictionary).get("chances", 3)))
	out["finale_bonus"] = maxi(0, int((data as Dictionary).get("finale_bonus", 0)))     # P06-4：地图协会结案后新记录多给的机会
	return out


## 是不是装备（武器 / 盾 / 防具）—— 用道具的类别标签
static func is_equipment(def: ItemDef) -> bool:
	return def != null and (def.tags.has(&"weapon") or def.tags.has(&"shield") or def.tags.has(&"armor"))


## 一件在这一局里的稳定实物键：局 id + 局内编号（编号随远征存档走，读档不变）
static func key_of(run_id: String, uid: int) -> String:
	return "%s#%06d" % [run_id, uid]


## 战败的这一局，按 [param rules] 选一件并把结果写进 [param result]：
## `lost_pack_reason`（selected / none / pending / invalid）、选中时 `lost_pack`（记录）与那一件的去向改成 [constant TARGET]。
## [param has_pending]：局外已有一份（[method MetaState.has_lost_pack]）。成功撤离什么也不做
static func attach(result: RunResult, rules: Dictionary, has_pending: bool) -> String:
	if result == null or result.is_extracted():
		return ""
	var rows: Array = []
	var by_key := {}
	for inst: ItemInstance in result.lost_items:
		var key := key_of(result.run_id, inst.uid)
		rows.append({"item_key": key, "def_id": String(inst.def.id), "value": ItemValue.of(inst.def),
			"is_equipment": is_equipment(inst.def), "unprotected_loss": _target(result, inst.uid) == "lost"})
		by_key[key] = inst
	var out := P06LossSelector.select_loss(rows, rules.get("eligible", []), has_pending)
	var reason := String(out.get("reason", P06LossSelector.REASON_INVALID))
	if reason == P06LossSelector.REASON_SELECTED:
		var inst: ItemInstance = by_key.get(String(out["item_key"]), null)
		var why := _conflict(result, inst)
		if why != "":
			push_warning("P06LostPack: %s 归属对不上（%s），这一笔不移交" % [String(out["item_key"]), why])
			reason = P06LossSelector.REASON_INVALID
			var uid := inst.uid if inst != null else -1
			if not result.identity_conflicts.has(uid):
				result.identity_conflicts.append(uid)     # QA-Loss-Conflict：整局暂缓，不当普通损失结掉
		else:
			result.lost_pack = record_of(result, inst, String(out["item_key"]), int(rules.get("chances", 3)))
			result.destinations[inst.uid]["target"] = TARGET
			result.lost_items.erase(inst)     # 未保护损失清单里不再有它：每件只有一个去向
			result.lost_pack_item = inst
	result.lost_pack_reason = reason
	return reason


## 选中的那一件只能在「未保护损失」里出现一次，不在任何保护清单里
static func _conflict(result: RunResult, inst: ItemInstance) -> String:
	if inst == null:
		return "missing"
	if result.lost_items.count(inst) != 1 or _target(result, inst.uid) != "lost":
		return "not_lost"
	for list in [result.carried, result.safe_items, result.sacrifice_items, result.homed_items]:
		for other in list:
			if other == inst or (other as ItemInstance).uid == inst.uid:
				return "protected"
	return ""


static func _target(result: RunResult, uid: int) -> String:
	return String((result.destinations.get(uid, {}) as Dictionary).get("target", ""))


## 一份记录：原件复制一份、清局内临时层（增益之类）、永久属性（词条、附魔、品质、耐久……）照旧
static func record_of(result: RunResult, inst: ItemInstance, key: String, chances: int) -> Dictionary:
	var copy := inst.to_dict()
	var state: Dictionary = (copy.get("state", {}) as Dictionary).duplicate(true)
	var probe := ItemInstance.new()
	probe.def = inst.def
	probe.state = state
	TempLayers.clear(probe)
	copy["state"] = probe.state
	copy["origin"] = [0, 0]
	copy["rot"] = 0
	return {
		"key": key,
		"def": String(inst.def.id),
		"item": copy,
		"run_id": result.run_id,
		"chapter": String(result.chapter_id),
		"node": result.end_node,     # 倒下的那个点（没有 -1）
		"danger": maxi(0, result.end_danger),     # 那个点的危险度（[member MapNode.danger]），P06-4 选相近危险的落点
		"difficulty": result.difficulty_level,
		"lost_at": result.ended_at,
		"chances": maxi(1, chances),
		"status": STATUS_NEW,
		"remaining": maxi(1, chances),     # P06-4：还剩几次同章机会（4B 扣）
		"active_run": "",     # P06-4：正在这一趟里可取（远征 id），没有空串
		"charged_runs": [],     # P06-4：已经扣过的远征
	}


## 读回来的一份记录哪里不对（空串 = 能用）。读不懂的不丢、不补物：原样留着，照样挡住下一份
static func why_bad(record: Dictionary, items: ItemDatabase) -> String:
	for f in FIELDS:
		if not record.has(f):
			return "missing_" + f
	if not (record["item"] is Dictionary) or String(record["key"]).strip_edges() == "":
		return "bad_item"
	var def_id := String((record["item"] as Dictionary).get("def", ""))
	if def_id == "" or def_id != String(record["def"]):
		return "def_mismatch"
	if items != null and items.get_def(StringName(def_id)) == null:
		return "unknown_def"
	return item_why(record)


## QA-Recovery-Legacy 退回：嵌套原件本身读得出来、身份对得上（迁移、放置、抵达前都先过这一关；不合格原样留着、不扣次）。
## 编号是整数且等于行囊键里的编号；位置是两个数；朝向是数；状态是字典
static func item_why(record: Dictionary) -> String:
	var item: Dictionary = record["item"]
	var uid: Variant = item.get("uid", null)
	if not (uid is int or uid is float) or float(uid) != float(int(uid)) or int(uid) <= 0:
		return "bad_item_uid"
	var key := String(record["key"])
	if key != key_of(String(record["run_id"]), int(uid)):
		return "item_uid_mismatch"     # 完整键 = 来源局 + 编号，两样都得对上
	var o: Variant = item.get("origin", [0, 0])
	if not (o is Array) or (o as Array).size() != 2 or not ((o as Array)[0] is int or (o as Array)[0] is float) or not ((o as Array)[1] is int or (o as Array)[1] is float):
		return "bad_item_origin"
	var r: Variant = item.get("rot", 0)
	if not (r is int or r is float):
		return "bad_item_rot"
	if item.has("state") and not (item["state"] is Dictionary):
		return "bad_item_state"
	var seq: Variant = item.get("seq", 0)
	if not (seq is int or seq is float):
		return "bad_item_seq"
	var def_v: Variant = item.get("def", "")
	if not (def_v is String or def_v is StringName):
		return "bad_item_def"
	return ""


## 读档：JSON 读回的整数还原成整数，那一件走一遍 [method ItemInstance.from_dict] 再写回（存档逐字节往返）。
## 读不懂的（[method why_bad] 非空）原样留着，不补、不删
static func normalize(raw: Dictionary, items: ItemDatabase) -> Dictionary:
	var record := migrate_legacy(raw.duplicate(true), items)
	if record.is_empty() or why_bad(record, items) != "":
		return record
	for f in ["node", "danger", "difficulty", "lost_at", "chances", "remaining"]:
		if record[f] is float:
			record[f] = int(record[f])
	if items != null:
		var inst := ItemInstance.from_dict(record["item"] as Dictionary, items)
		if inst != null:
			record["item"] = inst.to_dict()
	return record


## P06-3 试验档的完整旧记录（11 个旧字段齐、status = "active"、chances 是正整数，三个窗口字段一个都没有）
## 迁一次：waiting、remaining = chances、没有进行中的一趟、没扣过。其他（已有新字段、残缺、状态不对）原样返回
const LEGACY_FIELDS := ["key", "def", "item", "run_id", "chapter", "node", "danger", "difficulty", "lost_at", "chances", "status"]
const WINDOW_FIELDS := ["remaining", "active_run", "charged_runs"]


static func migrate_legacy(record: Dictionary, items: ItemDatabase) -> Dictionary:
	for f in WINDOW_FIELDS:
		if record.has(f):
			return record
	for f in LEGACY_FIELDS:
		if not record.has(f):
			return record
	if String(record["status"]) != "active" or not (record["chances"] is int or record["chances"] is float):
		return record
	var chances := int(record["chances"])
	if float(record["chances"]) != float(chances) or chances < 1:
		return record
	var out := record.duplicate(true)
	out["status"] = STATUS_NEW
	out["chances"] = chances
	out["remaining"] = chances
	out["active_run"] = ""
	out["charged_runs"] = []
	if why_bad(out, items) != "":
		return record     # 原件读不懂：不放行，原样留着
	return out


## 记录里那件的定义 id（[UniqueItems] 用）；读不懂、已取回或已到期返回 &""
static func def_of(record: Dictionary) -> StringName:
	if record.is_empty() or not (record.get("item", null) is Dictionary) or String(record.get("status", "")) in ["recovered", "expired"]:
		return &""
	return StringName(String((record["item"] as Dictionary).get("def", "")))
