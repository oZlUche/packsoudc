## MOD-517：局档退回上一份时的报告归属。真开两局（自由模式章节），A 局钱包 111、棋盘放 1 件 P0，B 局钱包 222、放 2 件 P1，
## 内容标记分别写 stampA / stampB；在隔离目录 user://mod517/<名>/ 直接写主档与 AtomicFile.prev_path 两份（不经 AtomicFile.write）。
## 宿主：RunSave.read 与单份 RunSave.from_text。独立账只读自己写下的两份文本：能解析、版本等于当前、章节资源文件在 = 能用；
## 主档能用取主档，否则上一份能用取上一份（prev_used），都不能 = 空；打捞按宿主规则只留主档那一遍。止于读取，不放回仓库。
class_name Mod517Bench
extends RefCounted

const DIR := "user://mod517"

var cfg: Dictionary
var items: ItemDatabase = null
var enemies: EnemyDatabase = null
var text := {}
var pick: Array[StringName] = []
var path := ""


static func make(raw: Variant = {}) -> Mod517Bench:
	var b := Mod517Bench.new()
	b.cfg = Mod517Keys.resolve(raw)
	b.items = ItemDatabase.new()
	b.items.load_dir()
	b.enemies = EnemyDatabase.new()
	b.enemies.load_all()
	for id in b.items.ids():
		var d := b.items.get_def(StringName(id))
		if d != null and not d.is_bag and d.cell_count() == 1 and not String(id).contains("crystal"):
			b.pick.append(StringName(id))
			if b.pick.size() >= 2:
				break
	b.text["A"] = b._run_text(111, [b.pick[0]], "stampA")
	b.text["B"] = b._run_text(222, [b.pick[1], b.pick[1]], "stampB")
	return b


func _run_text(funds: int, put: Array, stamp: String) -> String:
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var run: RunState = null
	for s in range(1, 40):
		run = RunState.start(chapter, s, items, enemies, null, [&"bag_leather"] as Array[StringName])
		if run != null:
			break
	run.wallet.balance = funds
	for id in put:
		run.board.try_add(ItemInstance.create(items.get_def(id)))
	var d := run.to_dict()
	d["content_stamp"] = stamp
	run.dispose()
	return JSON.stringify(d, "  ", false) + "\n"


## 变体：good / trunc（截一半）/ nochap（章节改成不存在）/ old（版本 1）/ missing（不写文件）
func variant(key: String, how: String) -> String:
	var t: String = text[key]
	match how:
		"trunc":
			@warning_ignore("integer_division")
			return t.substr(0, t.length() / 2)
		"nochap":
			var d: Dictionary = JSON.parse_string(t)
			d["chapter"] = "mod517_no_such_chapter"
			return JSON.stringify(d)
	return t


## 写一组：main / prev 各为 [局, 变体]，变体 missing = 不写
func lay(name: String, main: Array, prev: Array) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("%s/%s" % [DIR, name]))
	path = "%s/%s/run.json" % [DIR, name]
	for pair in [[path, main], [AtomicFile.prev_path(path), prev]]:
		var p: String = pair[0]
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		if String(pair[1][1]) != "missing":
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_string(variant(String(pair[1][0]), String(pair[1][1])))
			f.close()


## 两份文件的原文（读之前、读之后比）与目录里的文件名
func files() -> Dictionary:
	var out := {}
	for p in [path, AtomicFile.prev_path(path)]:
		out[p.get_file()] = null
		if FileAccess.file_exists(p):
			out[p.get_file()] = FileAccess.get_file_as_string(p)
	out["names"] = Array(DirAccess.get_files_at(ProjectSettings.globalize_path(path.get_base_dir())))
	return out


## 宿主读一次
func read(with_report: bool) -> Dictionary:
	var rep: SaveReport = SaveReport.new() if with_report else null
	var s := RunSave.read(items, enemies, null, path, rep)
	var out := {"none": s == null, "funds": s.wallet.balance if s != null else -1, "board": _board(s)}
	if rep != null:
		out.merge({"prev_used": rep.prev_used, "salvage": rep.salvage.map(func(x: Dictionary) -> String: return String(x.get("def", ""))),
			"salvage_funds": rep.salvage_funds, "stamp": rep.stamp_saved, "lists": rep.to_dict().refunded.size() + rep.rehomed.size()})
	if s != null:
		s.dispose()
	return out


## 单份读
func read_one(t: String) -> Dictionary:
	var rep := SaveReport.new()
	var s := RunSave.from_text(t, items, enemies, null, rep)
	var out := {"none": s == null, "funds": s.wallet.balance if s != null else -1, "salvage": rep.salvage.size(), "stamp": rep.stamp_saved}
	if s != null:
		s.dispose()
	return out


func _board(s: RunState) -> Array:
	if s == null:
		return []
	var ids: Array = []
	for inst in s.board.items():
		var d: ItemDef = (inst as ItemInstance).def
		if not d.is_bag:
			ids.append(String(d.id))
	ids.sort()
	return ids


## 独立账：main / prev 同 lay 的写法
func own(main: Array, prev: Array) -> Dictionary:
	if not bool(cfg.on):
		return {}
	var m := _usable(main)
	var p := _usable(prev)
	var pick_key := String(main[0]) if m else (String(prev[0]) if p else "")
	var funds := {"A": 111, "B": 222}
	var board := {"A": [String(pick[0])], "B": [String(pick[1]), String(pick[1])]}
	var sal: Array = []
	if pick_key == "" and String(main[1]) == "nochap":
		sal = ["bag_leather"] + board[String(main[0])]     # 开局带的包也在棋盘上，一起捞
	return {"from": "" if pick_key == "" else ("main" if m else "prev"), "funds": funds.get(pick_key, -1), "board": board.get(pick_key, []),
		"prev_used": not m and p, "stamp": ("stamp" + pick_key) if pick_key != "" else "", "salvage": sal}


func _usable(pair: Array) -> bool:
	if String(pair[1]) == "missing":
		return false
	var parsed: Variant = JSON.parse_string(variant(String(pair[0]), String(pair[1])))
	if not (parsed is Dictionary) or int((parsed as Dictionary).get("version", -1)) != RunState.SAVE_VERSION:
		return false
	return FileAccess.file_exists(ContentPaths.asset_file("chapters", String((parsed as Dictionary).get("chapter", ""))))
