## 472（作者 12-12）：这一局每场战斗的回放，给玩家在回放簿里重看 —— 存档位目录下 `replays/<局标识>/<序号>.json`，
## 一场一个文件，序号按打的先后从 1 数。和 117 的开发日志（`user://battle_logs`）分开：不看「战斗日志」开关、不滚动删，
## 开新一局时清掉这个存档位上别的局（[method keep_only]）。
##
## 一份文件：`{version, index, step, node, type, won, duration, character, enemy_content, item_names, loads, boards, result}`
## —— `result` 是 [method BattleResult.to_dict]（buff 只存 id），`boards` 是双方编译时那张棋盘（uid 与日志一致）。
## 名字不存成字：对手名、角色名打开时按 `enemy_content` / `character` 现查（换语言也对）
class_name RunReplays
extends RefCounted

const DIR_NAME := "replays"
const VERSION := 1

## 这次开着游戏写过的那几场：文件路径 → 打完那一刻的 [BattleResult]（带全部 buff 定义，读回来的只有能查到的）
static var _live: Dictionary = {}


## 这一局的目录：[param slot_dir] 是存档位目录（`user://slots/1`）
static func dir_of(slot_dir: String, run_id: String) -> String:
	return "%s/%s/%s" % [slot_dir, DIR_NAME, run_id if run_id != "" else "run"]


## 记一场；[param info] 给 step / node / type / won / character / enemy_content。返回写成的路径（没写返回空）
static func append(dir: String, result: BattleResult, info: Dictionary, player: CombatantSpec, enemy: CombatantSpec, items: ItemDatabase) -> String:
	if result == null or result.log.is_empty():
		return ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var index := count(dir) + 1
	var specs := [player, enemy]
	var names: Array = []
	var loads: Array = []
	var boards: Array = []
	for spec in specs:
		names.append(CombatantSpec.item_names(spec, items))
		loads.append(CombatantSpec.loads_of(spec))
		var b: GridInventory = spec.board if spec != null else null
		boards.append(b.to_dict() if b != null else {})
	var doc := info.duplicate(true)
	doc["version"] = VERSION
	doc["index"] = index
	doc["duration"] = result.duration
	doc["item_names"] = JSON.from_native(names)
	doc["loads"] = JSON.from_native(loads)
	doc["boards"] = JSON.from_native(boards)
	doc["result"] = JSON.from_native(result.to_dict())
	var path := path_of(dir, index)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(doc))
	f.close()
	_live[path] = result
	return path


static func path_of(dir: String, index: int) -> String:
	return "%s/%03d.json" % [dir, index]


## 这一局记了几场
static func count(dir: String) -> int:
	var n := 0
	if not DirAccess.dir_exists_absolute(dir):
		return 0
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			n += 1
	return n


## 列表，**新的在前**：`[{path, index, step, type, won, duration, enemy_content, character}]`（不带回放本体）。读不了的跳过
static func list(dir: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	var files := Array(DirAccess.get_files_at(dir))
	files.sort()
	files.reverse()
	for f in files:
		if not String(f).ends_with(".json"):
			continue
		var doc := read(dir.path_join(f))
		if doc.is_empty():
			continue
		doc.erase("result")
		doc.erase("boards")
		doc["path"] = dir.path_join(f)
		out.append(doc)
	return out


## 读一份（`item_names` / `loads` / `boards` / `result` 还原成写入时的类型）。坏文件返回空
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary):
		return {}
	var doc: Dictionary = json.data
	if int(doc.get("version", -1)) != VERSION:
		return {}
	for key in ["item_names", "loads", "boards", "result"]:
		doc[key] = JSON.to_native(doc.get(key, null))
	return doc


## 这一场的 [BattleResult]：这次开着游戏打的直接给打完那一份，读档回来的按 [param buff_defs] 查 buff 定义
static func result_of(path: String, doc: Dictionary, buff_defs: Dictionary = {}) -> BattleResult:
	if _live.has(path):
		return _live[path]
	var d = doc.get("result", null)
	return BattleResult.from_dict(d, buff_defs) if d is Dictionary else null


## 开新一局：这个存档位上别的局的回放都删掉（[param keep] 这一局留着）
static func keep_only(slot_dir: String, keep: String) -> void:
	var root := "%s/%s" % [slot_dir, DIR_NAME]
	if not DirAccess.dir_exists_absolute(root):
		return
	for d in DirAccess.get_directories_at(root):
		if d == keep:
			continue
		var sub := root.path_join(d)
		for f in DirAccess.get_files_at(sub):
			DirAccess.remove_absolute(sub.path_join(f))
			_live.erase(sub.path_join(f))
		DirAccess.remove_absolute(sub)


## GALLERY-01：把一场另存到 [param dir]（只留这一份），以后清回放簿不碰它
static func save_copy(path: String, dir: String) -> bool:
	wipe(dir)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	return DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path_of(dir, 1))) == OK


static func wipe(dir: String) -> void:
	if dir == "" or not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


## 回放里存的那一边的道具名字：uid → 名字
static func names_in(doc: Dictionary, side: int) -> Dictionary:
	var table: Variant = doc.get("item_names")
	return table[side] if table is Array and side < (table as Array).size() and table[side] is Dictionary else {}
