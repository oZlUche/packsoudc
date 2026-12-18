## MOD-263：永久词条读回与旧值保留（只读，全在副本上）。
##
## 原版读档（[method ItemInstance.from_dict] → [method ItemInstance._normalize_affixes]）：
## [method ItemAffixes.malformed] 认出结构损坏（不是表、规则版本不认识、缺列表、条目缺 id 或值）就整份拿掉并告警，物品留下；
## 否则 v / slots / miss 与每条 value 取整后照存。改了规则表的数不追改（旧值仍合法，[method ItemAffixes.problems] 只报不符）；
## 编译（[method BuildLayers.apply_affixes]）只认主属性在表里、值为正、id 是四种之一的条目，贴边 / 留白还看棋盘。
## 这里把三类分开：结构损坏（会被拿掉）、旧值保留（与现行规则不符但照用）、当前不参与编译（及原因）。
class_name Mod263Affix
extends RefCounted

const K := preload("res://core/run/mod_263/mod263_keys.gd")


## [param saved]：一件的存档（[method ItemInstance.to_dict] 的样子，可以是 JSON 读回的）。不动它
static func read(saved: Dictionary, db: ItemDatabase, raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw)
	var out := {"on": key["on"], "why": key["why"]}
	if not key["on"]:
		return out
	var state: Dictionary = saved.get("state", {}) if saved.get("state", {}) is Dictionary else {}
	var def := db.get_def(StringName(String(saved.get("def", "")))) if db != null else null
	if not state.has(ItemAffixes.KEY):
		out["structure"] = "absent"
		out["rows"] = []
		return out
	var data: Variant = (state[ItemAffixes.KEY] as Variant)
	var broken := ItemAffixes.malformed(data)
	if not broken.is_empty():
		out["structure"] = "broken"
		out["reason"] = broken
		out["warns"] = true     # 原版这一份会 push_warning 并拿掉
		out["rows"] = []
		return out
	out["structure"] = "ok"
	out["warns"] = false
	var d := (data as Dictionary).duplicate(true)
	var probs: Array[String] = ItemAffixes.problems(def, _ints(d)) if def != null else []
	out["problems"] = probs
	var r := ItemAffixes.rules()
	var stat := ItemAffixes.stat_of(def, r) if def != null else &""
	var rows: Array = []
	for x in d["rolls"]:
		var row: Dictionary = x
		var id := StringName(String(row["id"]))
		var value := int(row["value"])
		var now_value := ItemAffixes.value_of(id, def, r) if def != null else 0
		var compile := "active"
		if def == null:
			compile = "no_def"
		elif not ItemAffixes.STATS.has(stat):
			compile = "stat_unsupported"
		elif value <= 0:
			compile = "non_positive"
		elif not [ItemAffixes.FLAT, ItemAffixes.PCT, ItemAffixes.EDGE, ItemAffixes.ROOM].has(id):
			compile = "unknown_id"
		elif id == ItemAffixes.PCT and (ItemAffixes.STATS[stat] == BattleStats.BLOCK or BattleStats.additive_only(ItemAffixes.STATS[stat])):
			compile = "pct_not_allowed"
		elif id == ItemAffixes.EDGE or id == ItemAffixes.ROOM:
			compile = "board_condition"
		rows.append({"id": String(id), "value": value, "rule_value": now_value, "old_value_kept": value != now_value, "compile": compile})
	out["rows"] = rows
	return out


## 原版读档在副本上走一遍：{uid, state, affixes, why}；不动 [param saved]
static func restore(saved: Dictionary, db: ItemDatabase) -> Dictionary:
	var copy := saved.duplicate(true)
	var mark := ItemInstance._next_uid
	var inst := ItemInstance.from_dict(copy, db)
	ItemInstance._next_uid = mark     # 原版读档会把局内号抬到这件之上；副本预演不留痕
	if inst == null:
		return {"uid": -1, "state": {}, "affixes": {}}
	return {"uid": inst.uid, "state": inst.state.duplicate(true), "affixes": ItemAffixes.of(inst).duplicate(true)}


## v / slots / miss / value 取整（同原版 _normalize_affixes），给 problems 用
static func _ints(d: Dictionary) -> Dictionary:
	for k in ["v", "slots", "miss"]:
		if d.has(k):
			d[k] = int(d[k])
	for row in d.get("rolls", []):
		(row as Dictionary)["value"] = int((row as Dictionary)["value"])
	return d
