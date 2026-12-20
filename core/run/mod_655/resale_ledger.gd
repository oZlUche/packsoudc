extends RefCounted
## 转卖对账账本：只读记录店里三处容器的实物，跟独立期望对照；不改店里任何状态

const Erosion := preload("res://core/run/erosion/item_erosion.gd")

var enabled: bool = true
var rows: Array[Dictionary] = []
var errors: Array[String] = []
## uid → 首次见到的 def id（用来查被调包）
var _defs: Dictionary = {}

func capture(label: String, shop: ShopSession, expected: Dictionary) -> Dictionary:
	# 关闭或没有店：直接返回空，不写任何东西
	if not enabled or shop == null:
		return {}
	var snap: Dictionary = {"label": label, "items": [], "candidates": [], "missing": []}
	var found: Dictionary = {}
	var diffs: Array[String] = []
	_scan(shop, shop.home_board, "bag", snap, found, diffs)
	_scan(shop, shop.board, "merchant", snap, found, diffs)
	_scan(shop, shop.home_ground, "ground", snap, found, diffs)
	# 对照独立期望
	for k: Variant in expected.keys():
		var uid: int = int(k)
		var e: Array = expected[k] as Array
		if e.size() < 4:
			diffs.append("uid %d 期望格式不对" % uid)
			continue
		var loc: String = String(e[0])
		if loc == "gone":
			if found.has(uid):
				diffs.append("uid %d 应已消失，却在 %s" % [uid, String((found[uid] as Dictionary)["location"])])
			continue
		if not found.has(uid):
			diffs.append("uid %d 缺失，期望在 %s" % [uid, loc])
			continue
		var row: Dictionary = found[uid] as Dictionary
		if String(row["location"]) != loc:
			diffs.append("uid %d 位置 %s ≠ %s" % [uid, String(row["location"]), loc])
		if int(row["count"]) != int(e[1]):
			diffs.append("uid %d 侵蚀层 %d ≠ %d" % [uid, int(row["count"]), int(e[1])])
		if int(row["limit"]) != int(e[2]):
			diffs.append("uid %d 上限 %d ≠ %d" % [uid, int(row["limit"]), int(e[2])])
		if bool(row["is_merchants"]) != bool(e[3]):
			diffs.append("uid %d 归属 %s ≠ %s" % [uid, str(row["is_merchants"]), str(e[3])])
	snap["diffs"] = diffs
	snap["first"] = diffs[0] if not diffs.is_empty() else ""
	rows.append(snap)
	# 每次快照保留第一处差异
	if not diffs.is_empty():
		errors.append("%s: %s" % [label, diffs[0]])
	return snap

func _scan(shop: ShopSession, src: Object, loc: String, snap: Dictionary, found: Dictionary, diffs: Array[String]) -> void:
	# 容器缺失：记一笔，不算差异
	if src == null or not src.has_method("items"):
		(snap["missing"] as Array).append(loc)
		return
	var list: Array = src.call("items") as Array
	for v: Variant in list:
		var inst: ItemInstance = v as ItemInstance
		if inst == null:
			continue
		var uid: int = int(inst.uid)
		var def_id: StringName = inst.def.id if inst.def != null else &""
		if found.has(uid):
			diffs.append("uid %d 重复（%s 与 %s）" % [uid, String((found[uid] as Dictionary)["location"]), loc])
			continue
		# 同一 uid 的 def 被换掉
		if _defs.has(uid):
			var old: StringName = _defs[uid] as StringName
			if old != def_id:
				diffs.append("uid %d def 被换 %s → %s" % [uid, String(old), String(def_id)])
		else:
			_defs[uid] = def_id
		var row: Dictionary = {
			"uid": uid, "def": def_id, "location": loc,
			"count": Erosion.count(inst), "limit": Erosion.limit(inst),
			"is_merchants": shop.is_merchants(uid),
			"taken": shop.taken.has(uid), "given": shop.given.has(uid),
		}
		found[uid] = row
		(snap["items"] as Array).append(row)
		# 背包里可被侵蚀的候选
		if loc == "bag" and Erosion.eligible(inst):
			(snap["candidates"] as Array).append(uid)
