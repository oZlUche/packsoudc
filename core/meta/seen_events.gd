## SEEN-01 见过的事快一点过（docs/plans/2026-12-24-less-at-once.md 第四节）：每则事件见过几次、上回选了哪一项、每一项上回得到了什么。
##
## 记在 [member MetaState.event_seen]，跟局外存档：{事件 id: {"n": 选过几次, "last": 上回选的第几项, "got": {第几项: 上回的得失}}}。
## 选完才算见过一次。只影响画面快慢和提醒，不碰规则和随机数。箱子的开场也记在这里（[constant CHEST]）
class_name SeenEvents
extends RefCounted

## 见过这么多次的事件，下一次不翻页
const EVENT_TIMES := 2
## 见过这么多次的箱子，开箱只花 [constant SHORT] 秒
const OPEN_TIMES := 3
const SHORT := 0.2
const CHEST := &"#chest"
## 上回的得失只记这几样
const FACTS: Array[String] = ["items", "restored", "spent", "xp", "money", "rep", "buffs", "buffs_removed", "belt", "items_lost", "items_dropped"]
## 路上反复出现的过场，选什么看当时，不画脚印
const PLAIN: Array[String] = ["search_", "extract_", "rest_", "tut"]


## 选完了 [param event] 的第 [param i] 项，[param detail] 是这回的结果。选项是现合成的那几种只记次数
static func note(meta: MetaState, event: StringName, i: int, detail: Dictionary) -> void:
	var row := _bump(meta, event)
	if not marks(event):
		return
	row["last"] = i
	var facts := {}
	for key in FACTS:
		if detail.has(key):
			facts[key] = detail[key]
	(row.get_or_add("got", {}) as Dictionary)[str(i)] = facts.duplicate(true)


static func note_chest(meta: MetaState) -> void:
	_bump(meta, CHEST)


static func _bump(meta: MetaState, id: StringName) -> Dictionary:
	var row: Dictionary = meta.event_seen.get_or_add(_key(id), {"n": 0})
	row["n"] = int(row["n"]) + 1
	return row


## 现合成的选项（`…@…`）和原来那则算同一则
static func _key(id: StringName) -> String:
	return String(id).get_slice("@", 0)


static func marks(event: StringName) -> bool:
	return not String(event).contains("@") and not PLAIN.any(func(head: String) -> bool: return String(event).begins_with(head))


static func times(meta: MetaState, id: StringName) -> int:
	return int((meta.event_seen.get(_key(id), {}) as Dictionary).get("n", 0))


## 上回选的第几项；没选过、不画脚印的 = -1
static func last(meta: MetaState, event: StringName) -> int:
	return int((meta.event_seen.get(_key(event), {}) as Dictionary).get("last", -1)) if marks(event) else -1


## 第 [param i] 项的奖励要不要写出来：以前选过才写（作者 12-28）。路上反复出现的过场不记选过什么，照旧写
static func knows(meta: MetaState, event: StringName, i: int) -> bool:
	if meta == null or not marks(event):
		return true
	return ((meta.event_seen.get(_key(event), {}) as Dictionary).get("got", {}) as Dictionary).has(str(i))


## 第 [param i] 项上回的得失；没选过是空的
static func got(meta: MetaState, event: StringName, i: int) -> Dictionary:
	var all: Dictionary = (meta.event_seen.get(_key(event), {}) as Dictionary).get("got", {})
	return all.get(str(i), {}) if marks(event) else {}


## 这则事件这回可以快一点；[param slow] = 设置里的【见过的也慢慢来】。[param result] = 问的是结果页：这一次已经记上了，不算它
static func quick(meta: MetaState, event: StringName, slow: bool, result: bool = false) -> bool:
	return not slow and meta != null and times(meta, event) - int(result) >= EVENT_TIMES


static func quick_chest(meta: MetaState, slow: bool) -> bool:
	return not slow and meta != null and times(meta, CHEST) >= OPEN_TIMES


## 读档：认不出的行丢掉
static func from_save(raw: Variant) -> Dictionary:
	var out := {}
	for id: Variant in raw if raw is Dictionary else {}:
		var row: Variant = raw[id]
		if not (id is String and row is Dictionary and int(row.get("n", 0)) > 0):
			continue
		var kept := {"n": int(row["n"])}
		if row.has("last"):
			kept["last"] = int(row["last"])
		if row.get("got") is Dictionary:
			kept["got"] = (row["got"] as Dictionary).duplicate(true)
		out[id] = kept
	return out
