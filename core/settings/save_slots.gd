## 存档位（089，作者定）：三个位，每位一份局外（meta.json）+ 可能有一份进行中的一局（run.json）。
##
## 「新的游戏」= 在一个空位上开一份新存档（不是继续现有的）；「继续」= 读当前位；「读取存档」= 换位。
## 目录 `user://slots/<n>/`。老的单文件存档（`user://run.json` / `user://meta.json`）第一次进游戏时搬进第 1 位（[method migrate_legacy]）。
## 纯文件层：不认识 [GameFlow]，谁是当前位记在 [GameSettings.save_slot]
class_name SaveSlots
extends RefCounted

const COUNT := 3
const DEFAULT_ROOT := "user://slots"

var root: String = DEFAULT_ROOT


func _init(p_root: String = DEFAULT_ROOT) -> void:
	root = p_root


func run_path(n: int) -> String:
	return "%s/%d/run.json" % [root, n]


func meta_path(n: int) -> String:
	return "%s/%d/meta.json" % [root, n]


## 173：读档修复报告（看过即删）
func repair_path(n: int) -> String:
	return "%s/%d/%s" % [root, n, SaveReport.FILE]


func ensure_dir(n: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("%s/%d" % [root, n]))


## 这一位有没有存档（局外文件在就算有）。测试报告 12-02 P1：和读档同一套判断 —— 主文件不在、上一份（`.prev`）在也算，
## 否则两次改名之间断电留下的档会被当成空位，「新的游戏」挑中它再连上一份一起删掉
func exists(n: int) -> bool:
	return n >= 1 and n <= COUNT and (AtomicFile.exists(meta_path(n)) or AtomicFile.exists(run_path(n)))


## 这一位有没有进行中的一局（同上，上一份也算）
func has_run(n: int) -> bool:
	return AtomicFile.exists(run_path(n))


func any() -> bool:
	for n in range(1, COUNT + 1):
		if exists(n):
			return true
	return false


## 第一个空位；都满了 -1
func first_empty() -> int:
	for n in range(1, COUNT + 1):
		if not exists(n):
			return n
	return -1


## 098（作者定）：读不出来的存档**先备份再从零开始**，绝不静默覆盖。把这一位的某份文件改名成
## `<名字>.<unix 秒>.bak`，返回备份文件的路径（没这份文件、改名失败返回空）。
## [param which] 是 "meta" 或 "run"。备份文件不算存档：[method exists] / [method remove] 都不看 `.bak`
func backup(n: int, which: String) -> String:
	return backup_file(meta_path(n) if which == "meta" else run_path(n))


## 一份文件改名成 `<名字>.<unix 秒>.bak`（和它的上一份一起）。返回备份文件的路径；没这份文件、改名失败返回空
static func backup_file(from: String) -> String:
	var prev := AtomicFile.prev_path(from)
	var src := from if FileAccess.file_exists(from) else (prev if FileAccess.file_exists(prev) else "")
	if src == "":
		return ""
	var to := "%s.%d.bak" % [from, int(Time.get_unix_time_from_system())]
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(src), ProjectSettings.globalize_path(to))
	if err != OK:
		push_warning("SaveSlots: 备份 %s 失败（%d）" % [src, err])
		return ""
	# 173：上一份（`.prev`）也读不出来才会走到这里 —— 跟着备份，免得下次读档又从它「恢复」出同一面墙
	if src == from and FileAccess.file_exists(prev):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(prev), ProjectSettings.globalize_path(to + AtomicFile.PREV))
	return to


## 存档文件里写的版本号；没这个文件、不是 JSON 对象返回 -1
static func file_version(path: String) -> int:
	if not FileAccess.file_exists(path):
		path = AtomicFile.prev_path(path)     # 测试报告 12-02：主文件不在时看上一份（读档也会用它）
		if not FileAccess.file_exists(path):
			return -1
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return int((parsed as Dictionary).get("version", -1)) if parsed is Dictionary else -1


## 这一位的存档比这个版本的游戏新（局外或进行中的一局，任一份的版本号大于本版本认得的）：返回那个版本号，否则 0。
## 新档旧读不了，但它不是坏档：不备份、不覆盖，原样留着等玩家换回新版本
func newer_version(n: int) -> int:
	var v := 0
	var mv := file_version(meta_path(n))
	if mv > MetaState.SAVE_VERSION:
		v = maxi(v, mv)
	var rv := file_version(run_path(n))
	if rv > RunState.SAVE_VERSION:
		v = maxi(v, rv)
	return v


## 101 第 4 刀：切到第 n 位要做的文件层的事一次做完 —— 建目录、算两条路径、把局外读进来；
## **读不出来就先备份再从零开始**（098 作者定：版本升不上来的老档照原样留在硬盘上，不会被下一次存盘盖掉）。
## 返回 `{"slot", "run_path", "meta_path", "meta"（读出来的，或 null）, "backup"（备份文件的路径，没备份就空）,
## "newer"（这一位是更新版本的存档时它的版本号，否则 0）}`。
## 谁是当前位、要不要存设置、这一局怎么办，都还是 [GameFlow] 的事
func open(n: int, items: ItemDatabase, rules: MetaRules = null, tech_defs: Array = []) -> Dictionary:
	n = clampi(n, 1, COUNT)
	ensure_dir(n)
	var mp := meta_path(n)
	var out := {"slot": n, "run_path": run_path(n), "meta_path": mp, "meta": null, "backup": "", "newer": newer_version(n),
		"prev_used": false}
	if not MetaSave.exists(mp) or int(out["newer"]) > 0:
		return out     # 新版本的存档：不读、不备份，调用方把这一位锁成只读
	var report := SaveReport.new()     # 173：对账、挪位、用了上一份 —— 写进这一位的 last_repair.json，界面说一句
	var loaded := MetaSave.read(items, mp, rules, tech_defs, report)     # 120：先按科技算容量再装仓库
	if loaded == null:
		out["backup"] = backup(n, "meta")
	elif not report.is_empty():
		report.append_to(repair_path(n))
	out["meta"] = loaded
	out["prev_used"] = loaded != null and report.prev_used     # MOD-266：交 GameFlow 挂保护（新主档读回核对前不轮换 .prev）
	return out


## 删掉这一位的两份文件（和它们的上一份、修复报告）
func remove(n: int) -> void:
	for p in [run_path(n), meta_path(n), repair_path(n)]:
		AtomicFile.remove(p)     # 173：连同 .prev / .tmp
	var gallery := "%s/%d/gallery" % [root, n]     # GALLERY-01：雕像另存的回放
	if DirAccess.dir_exists_absolute(gallery):
		for d in DirAccess.get_directories_at(gallery):
			RunReplays.wipe(gallery.path_join(d))


## 老的单文件存档搬进第 1 位（第 1 位空着才搬）。返回搬了没有
func migrate_legacy(legacy_run: String = RunSave.DEFAULT_PATH, legacy_meta: String = MetaSave.DEFAULT_PATH) -> bool:
	var has_legacy := FileAccess.file_exists(legacy_run) or FileAccess.file_exists(legacy_meta)
	if not has_legacy or exists(1):
		return false
	ensure_dir(1)
	var moved := false
	for pair in [[legacy_run, run_path(1)], [legacy_meta, meta_path(1)]]:
		var from: String = pair[0]
		if not FileAccess.file_exists(from):
			continue
		var f := FileAccess.open(from, FileAccess.READ)
		if f == null:
			continue
		var text := f.get_as_text()
		f.close()
		var out := FileAccess.open(pair[1], FileAccess.WRITE)
		if out == null:
			continue
		out.store_string(text)
		out.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(from))
		moved = true
	return moved


## 一位的摘要（读取存档屏写一行）：{"exists", "has_run", "runs", "extractions", "deaths", "modified"（unix 秒，0 = 没有）, "newer"}
func summary(n: int, items: ItemDatabase, rules: MetaRules = null) -> Dictionary:
	var out := {"exists": exists(n), "has_run": has_run(n), "runs": 0, "extractions": 0, "deaths": 0, "modified": 0, "newer": 0}
	if not out["exists"]:
		return out
	out["newer"] = newer_version(n)
	var meta := MetaSave.read(items, meta_path(n), rules) if items != null and MetaSave.exists(meta_path(n)) else null
	if meta != null:
		out["runs"] = meta.runs
		out["extractions"] = meta.extractions
		out["deaths"] = meta.deaths
	var newest := 0
	for p in [run_path(n), meta_path(n), AtomicFile.prev_path(run_path(n)), AtomicFile.prev_path(meta_path(n))]:
		if FileAccess.file_exists(p):
			newest = maxi(newest, int(FileAccess.get_modified_time(p)))
	out["modified"] = newest
	return out
