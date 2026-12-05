## 433（作者 12-05）：每场战斗打完，把我方的伤害统计（[DamageMeter]）追加进这一局的文件 ——
## 存档位目录下 `damage_stats/<局标识>.json`，一局一个文件，`battles` 按打的先后排。
## 只记不读：游戏里没有地方读它，给作者 / 玩家自己翻
class_name DamageStatsLog
extends RefCounted

const DIR_NAME := "damage_stats"


## 这一局的文件：[param slot_dir] 是存档位目录（`user://slots/1`）
static func path_of(slot_dir: String, run_id: String) -> String:
	return "%s/%s/%s.json" % [slot_dir, DIR_NAME, run_id if run_id != "" else "run"]


## 算一场、追加一条。没有伤害事件的（秒杀、空回放）不记；返回写了没有
static func append_battle(path: String, run_id: String, result: BattleResult, info: Dictionary, item_names: Dictionary) -> bool:
	if result == null or result.log.is_empty():
		return false
	var meter := DamageMeter.of_result(result, 0)
	var entry := info.duplicate()
	entry.merge(meter.to_dict(func(kind: StringName, key: Variant) -> String:
		return DamageMeter.label(kind, key, item_names, result.buffs)), true)
	var doc := read(path)
	doc["run_id"] = run_id
	var battles: Array = doc.get("battles", [])
	entry["index"] = battles.size() + 1
	battles.append(entry)
	doc["battles"] = battles
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(doc, "\t", false))
	f.close()
	return true


static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
