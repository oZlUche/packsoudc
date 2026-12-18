## MOD-166：读档 / 重启后，只凭回放簿能不能还原这一局的伤害统计（只读，不写、不补、不重打）。
##
## 回放簿一场一个文件（RunReplays，原格式），伤害统计一局一个文件（DamageStatsLog）。两边都跳过空日志的场次，
## 所以按序号对齐；本卡独立解析回放文件（不走 RunReplays 的本次开机缓存），用 DamageMeter 重算，
## 与统计文件逐场比。统计里有、回放里没有的字段（when、chapter）列为缺字段证据，不推测。
class_name Mod166Source
extends RefCounted

const WHY_OK := ""
const WHY_NO_SLOT := "no_slot"
const WHY_NO_DIR := "no_replays"
const WHY_NO_FILE := "no_file"
const WHY_BAD_JSON := "bad_json"
const WHY_VERSION := "version"
const WHY_NO_RESULT := "no_result"
const WHY_EMPTY := "empty_log"
const WHY_NO_STATS := "no_stats"
const WHY_COUNT := "count_mismatch"
const WHY_DIFF := "diff"
const WHY_AMBIGUOUS := "ambiguous"
const WHY_NOT_FOUND := "not_found"

## 统计行里回放簿给不出的字段
const NOT_IN_REPLAY: Array[String] = ["when", "chapter"]
## 统计行里由本卡从回放还原的场次信息
const INFO_KEYS: Array[String] = ["node", "type", "enemy", "won"]


static func paths(slot_dir: String, run_id: String) -> Dictionary:
	return {"replays": RunReplays.dir_of(slot_dir, run_id), "stats": DamageStatsLog.path_of(slot_dir, run_id)}


## 独立解析一份回放：{ok, why, doc}。区分缺文件、坏 JSON、版本不对、缺战斗结果
static func parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "why": WHY_NO_FILE, "doc": {}}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary):
		return {"ok": false, "why": WHY_BAD_JSON, "doc": {}}
	var doc: Dictionary = json.data
	if int(doc.get("version", -1)) != RunReplays.VERSION:
		return {"ok": false, "why": WHY_VERSION, "doc": {}}
	for key in ["item_names", "loads", "boards", "result"]:
		doc[key] = JSON.to_native(doc.get(key, null))
	if not (doc.get("result", null) is Dictionary):
		return {"ok": false, "why": WHY_NO_RESULT, "doc": doc}
	return {"ok": true, "why": WHY_OK, "doc": doc}


## 由一份回放还原统计行：{ok, why, entry, missing}。entry 与 DamageStatsLog 写的行同形（除 index 与缺字段）
static func rebuild(doc: Dictionary, buff_defs: Dictionary = {}) -> Dictionary:
	var r := BattleResult.from_dict(doc.get("result", {}) as Dictionary, buff_defs)
	if r.log.is_empty():
		return {"ok": false, "why": WHY_EMPTY, "entry": {}, "missing": []}
	var names: Dictionary = {}
	var all_names: Variant = doc.get("item_names", [])
	if all_names is Array and (all_names as Array).size() > 0 and (all_names as Array)[0] is Dictionary:
		names = (all_names as Array)[0]
	var meter := DamageMeter.of_result(r, 0)
	var raw_node: Variant = doc.get("node", "")
	var node_s := str(int(raw_node)) if (raw_node is float or raw_node is int) else str(raw_node)     # JSON 读回是浮点，宿主写的是 str(int)
	var entry := {"node": node_s, "type": String(doc.get("type", "")),
		"enemy": String((doc.get("enemy_content", {}) as Dictionary).get("enemy", "")) if doc.get("enemy_content", {}) is Dictionary else "",
		"won": bool(doc.get("won", false))}
	entry.merge(meter.to_dict(func(kind: StringName, key: Variant) -> String:
		return DamageMeter.label(kind, key, names, r.buffs)), true)
	var missing: Array = []
	for id in (doc["result"] as Dictionary).get("buffs", []):
		if not buff_defs.has(StringName(String(id))):
			missing.append("buff:" + String(id))
	return {"ok": true, "why": WHY_OK, "entry": entry, "missing": missing}


## 按 JSON 往返归一（统计文件读回来数字是浮点、键是字符串）
static func _norm(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))


## 两行不同的键（跳过回放给不出的字段与 index）
static func diff(rebuilt: Dictionary, logged: Dictionary) -> Array:
	var a: Dictionary = _norm(rebuilt)
	var b: Dictionary = _norm(logged)
	var keys := {}
	for k in a:
		keys[k] = true
	for k in b:
		keys[k] = true
	var out: Array = []
	for k in keys:
		if NOT_IN_REPLAY.has(String(k)) or k == "index":
			continue
		if a.get(k, null) != b.get(k, null):
			out.append(String(k))
	out.sort()
	return out


## 一局的核对：{ok, why, replays, stats, battles: [{index, path, eligible, why, missing, diff}]}
## 按存档位目录 + 局标识；每场 eligible = 回放可解析、能还原、与统计同序号那行逐键一致
static func check(slot_dir: String, run_id: String, buff_defs: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "why": WHY_OK, "replays": 0, "stats": 0, "battles": []}
	if slot_dir == "":
		out["why"] = WHY_NO_SLOT
		return out
	var p := paths(slot_dir, run_id)
	if not DirAccess.dir_exists_absolute(p["replays"]):
		out["why"] = WHY_NO_DIR
		return out
	var files: Array = Array(DirAccess.get_files_at(p["replays"])).filter(func(f): return String(f).ends_with(".json"))
	files.sort()
	out["replays"] = files.size()
	var stats := DamageStatsLog.read(p["stats"])
	var rows: Array = stats.get("battles", []) if stats.get("battles", []) is Array else []
	out["stats"] = rows.size()
	var all_ok := true
	for i in files.size():
		var path: String = String(p["replays"]).path_join(files[i])
		var row := {"index": i + 1, "path": path, "eligible": false, "why": WHY_OK, "missing": [], "diff": []}
		var parsed := parse(path)
		if not parsed["ok"]:
			row["why"] = parsed["why"]
		else:
			var rb := rebuild(parsed["doc"], buff_defs)
			if not rb["ok"]:
				row["why"] = rb["why"]
			else:
				row["missing"] = NOT_IN_REPLAY.duplicate() + (rb["missing"] as Array)
				if i >= rows.size():
					row["why"] = WHY_NO_STATS
				else:
					row["diff"] = diff(rb["entry"], rows[i])
					row["eligible"] = (row["diff"] as Array).is_empty()
					row["why"] = WHY_OK if row["eligible"] else WHY_DIFF
		all_ok = all_ok and row["eligible"]
		(out["battles"] as Array).append(row)
	if rows.size() != files.size():
		out["why"] = WHY_COUNT
		all_ok = false
	out["ok"] = all_ok and files.size() > 0
	if out["why"] == WHY_OK and not out["ok"]:
		out["why"] = WHY_DIFF
	return out


## 按地图点（与可选步数）找一场：同点多战且没给步数 / 步数也相同 = 拒绝 ambiguous
static func find(slot_dir: String, run_id: String, node: int, step: int = -1) -> Dictionary:
	var dir := RunReplays.dir_of(slot_dir, run_id)
	if not DirAccess.dir_exists_absolute(dir):
		return {"ok": false, "why": WHY_NO_DIR, "path": "", "candidates": []}
	var hits: Array = []
	var files: Array = Array(DirAccess.get_files_at(dir)).filter(func(f): return String(f).ends_with(".json"))
	files.sort()
	for f in files:
		var parsed := parse(dir.path_join(f))
		if not parsed["ok"]:
			continue
		var doc: Dictionary = parsed["doc"]
		if int(doc.get("node", -2)) != node:
			continue
		if step >= 0 and int(doc.get("step", -1)) != step:
			continue
		hits.append(dir.path_join(f))
	if hits.is_empty():
		return {"ok": false, "why": WHY_NOT_FOUND, "path": "", "candidates": []}
	if hits.size() > 1:
		return {"ok": false, "why": WHY_AMBIGUOUS, "path": "", "candidates": hits}
	return {"ok": true, "why": WHY_OK, "path": hits[0], "candidates": hits}
