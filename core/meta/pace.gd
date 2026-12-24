## PACE-01 新东西一样一样来（docs/plans/2026-12-24-one-thing-at-a-time.md）：新建的存档走完几趟主图，才头一次见到某样东西。
##
## 哪一样放在第几趟写在 [constant PATH] 里，加新东西加一行，再在它露面的地方问一声 [method open]（营地、出发页）或 [method on]（局里）。
## 行里的 `camp` = 营地里亮哪颗键，`events` = 没到时从事件表里拿掉的几则，`commissions` = 没到时先不露的委托。
##
## 趟数记在 [member MetaState.pace]：`{"runs": 走完几趟, "at": 上一次在营地里亮是第几趟, "lit": [亮过的]}`。
## 空的 = 不分批，全开着（这张卡以前的存档、试用台、测试直接建的局外都是这样）。
class_name Pace
extends RefCounted

const PATH := "res://data/authoring/pace/pace.json"
## 开局的输入（[member RunState.module_inputs]）：这一局还没露面的几样；没有就不带
const INPUT := &"pace"
## 回一次营地最多亮几样
const LIT_AT_ONCE := 2

## 新建的存档分不分批。测试运行器关掉它：各套件测的是东西露面以后的样子；测分批的套件自己打开
static var for_new_saves := true

static var _rows: Array = []
static var _by_id: Dictionary = {}


#region 表
static func rows() -> Array:
	if _rows.is_empty():
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if raw is Dictionary:
			_rows = raw["rows"]
			for row: Dictionary in _rows:
				_by_id[row["id"]] = row
	return _rows


static func row_of(id: String) -> Dictionary:
	rows()
	return _by_id.get(id, {})
#endregion


#region 局外
static func fresh() -> Dictionary:
	return {"runs": 0, "at": 0, "lit": []} if for_new_saves else {}


## 存档里的坏数不要：读不懂的整份当没有（全开着，不会把玩家见过的东西收回去）
static func from_save(raw: Variant) -> Dictionary:
	var n: Variant = (raw as Dictionary).get("runs") if raw is Dictionary else null
	if not (n is int or n is float) or int(n) < 0:
		return {}
	var at: Variant = raw.get("at", 0)
	var lit: Variant = raw.get("lit", [])
	var out := {"runs": int(n), "at": int(at) if at is int or at is float else 0, "lit": []}
	for id: Variant in (lit if lit is Array else []):
		if id is String and not row_of(id).is_empty() and not out["lit"].has(id):
			out["lit"].append(id)
	return out


## 分着批没有（老存档、开着【全部解锁】的不分）
static func paced(meta: MetaState) -> bool:
	return meta != null and not meta.pace.is_empty() and not meta.pace_off


static func open(meta: MetaState, id: String) -> bool:
	return not paced(meta) or int(meta.pace["runs"]) >= int(row_of(id).get("after", 0))


## 还没露面的几样
static func closed(meta: MetaState) -> Array[String]:
	var out: Array[String] = []
	if paced(meta):
		for row: Dictionary in rows():
			if not open(meta, row["id"]):
				out.append(row["id"])
	return out


## 走完了一趟主图（输赢都算）。返回这一趟新露面的
static func count_run(meta: MetaState) -> Array[String]:
	var out: Array[String] = []
	if meta == null or meta.pace.is_empty():
		return out
	var before := closed(meta)
	meta.pace["runs"] = int(meta.pace["runs"]) + 1
	for id in before:
		if open(meta, id):
			out.append(id)
	sync(meta)
	return out


## 没到时先不露的委托抄给委托簿（它不认识局外）
static func sync(meta: MetaState) -> void:
	if meta == null or meta.commissions == null:
		return
	meta.commissions.unopened.clear()
	for id in closed(meta):
		meta.commissions.unopened.append_array(row_of(id).get("commissions", []))


## 这次回营该亮哪几样：露面了、还没亮过、[param ready] 说营地里真有那颗键的，先到先亮。走完一趟只给一次，给过就记下。
## 返回那几行；剩下的下一趟再说
static func light(meta: MetaState, ready: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not paced(meta) or int(meta.pace["at"]) >= int(meta.pace["runs"]):
		return out
	for row: Dictionary in rows():
		if out.size() >= LIT_AT_ONCE:
			break
		if row.has("camp") and open(meta, row["id"]) and not meta.pace["lit"].has(row["id"]) and ready.call(row["id"]):
			meta.pace["lit"].append(row["id"])
			out.append(row)
	if not out.is_empty():
		meta.pace["at"] = meta.pace["runs"]
	return out
#endregion


#region 局里
## 这一局开局时露面了没有（开局定下来，跟着局内存档走）
static func on(run: RunState, id: String) -> bool:
	return run != null and not run.unopened.has(id)


## 存档、开局输入里读回来的一份
static func read(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in (raw if raw is Array else []):
		if id is String and not row_of(id).is_empty():
			out.append(id)
	return out


## 没露面的几样占着的事件：`{事件 id: true}`，给 [method NodeRules.without_events]
static func events_off(run: RunState) -> Dictionary:
	var out := {}
	for id in run.unopened:
		for event: String in row_of(id).get("events", []):
			out[event] = true
	return out
#endregion
