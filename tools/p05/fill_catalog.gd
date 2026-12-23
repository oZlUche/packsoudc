## P05-5 补空槽 · 全定义对照（推进/P05-5-fill.md「验证清单」：动态列出应测定义，不写死名单）。
## 每个道具定义：能不能进补槽列表（品类能做普通加工）、容量（process_cap）、从零条起一直补能补到几条（所有补法里最多的）、
## 补满后剩几个补不进去的空位。只读，不改数据、配置或存档。
## 用法：godot --headless --path . --script res://tools/p05/fill_catalog.gd -- <输出目录>
## 输出：fill_defs.tsv（每个可补定义一行）、summary.txt（按稀有度计数 + 有空位却空池的定义）
## 退出码：0 写好；2 写不了
extends SceneTree


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("用法：-- <输出目录>")
		quit(2)
		return
	var dir := args[0]
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		printerr("建不了目录 %s" % dir)
		quit(2)
		return
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var table := catalog(c.items)
	var rows: Array[String] = ["id\trarity\tstat\tcap\tmax_fill\tgap"]
	var by_rarity := {}
	var gaps: Array[String] = []
	for row in table:
		rows.append("%s\t%d\t%s\t%d\t%d\t%d" % [row["id"], row["rarity"], row["stat"], row["cap"], row["max"], int(row["cap"]) - int(row["max"])])
		var k := int(row["rarity"])
		by_rarity[k] = int(by_rarity.get(k, 0)) + 1
		if int(row["max"]) < int(row["cap"]):
			gaps.append("%s（稀有度 %d，容量 %d，最多 %d）" % [row["id"], row["rarity"], row["cap"], row["max"]])
	var summary: Array[String] = ["可补定义共 %d 个" % table.size()]
	var keys := by_rarity.keys()
	keys.sort()
	for k in keys:
		summary.append("  稀有度 %d：%d 个" % [k, by_rarity[k]])
	summary.append("有空位却补不满（最后一位报「没有可添加的词条」）：%d 个" % gaps.size())
	for g in gaps:
		summary.append("  " + g)
	var ok := _write(dir.path_join("fill_defs.tsv"), "\n".join(rows) + "\n") and _write(dir.path_join("summary.txt"), "\n".join(summary) + "\n")
	print("\n".join(summary))
	quit(0 if ok else 2)


## 全部可补定义：[{id, rarity, stat, cap, max}]，按 id 排序
static func catalog(db: ItemDatabase, r: Dictionary = ItemAffixes.rules()) -> Array:
	var ids: Array = db.ids(true).map(func(id: Variant) -> String: return String(id))
	ids.sort()
	var out: Array = []
	for id in ids:
		var def := db.get_def(StringName(String(id)))
		if def == null:
			continue
		var probe := ItemInstance.create(def, 0)
		if not AffixFill.listed(probe, r):
			continue
		var cap := ItemAffixes.process_cap(def, r)
		out.append({"id": String(id), "rarity": def.rarity, "stat": String(ItemAffixes.main_stat(def, r)), "cap": cap,
			"max": _deepest(def, [], cap, db, r)})
	return out


## 从现有 [param ids] 起一直补，所有补法里最多能有几条
static func _deepest(def: ItemDef, ids: Array, cap: int, db: ItemDatabase, r: Dictionary) -> int:
	if ids.size() >= cap:
		return ids.size()
	var rolls: Array = ids.map(func(x: Variant) -> Dictionary: return {"id": String(x), "value": 0})
	var best := ids.size()
	for id in AffixFill.candidates(def, {"rolls": rolls}, db, r):
		var next := ids.duplicate()
		next.append(String(id))
		best = maxi(best, _deepest(def, next, cap, db, r))
	return best


static func _write(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	return true
