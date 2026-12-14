## P05-1 诊断：全部装备的品类适用表 + 各来源能不能出词条 + 普通加工池（候选、排除理由、空池理由）。
## 只读，不改任何数据。输出三张 TSV：
##   categories.tsv  每件装备：稀有度、标签、清单主属性、品类推的主属性、槽位范围、复杂条上限、加工上限
##   sources.tsv     每件装备 × 每个来源：能不能有词条（空 = 能），初始条数范围
##   process_pool.tsv 每件装备：普通加工池的候选、被排除的候选和理由、空池理由
## 用法：godot --headless --path . --script res://tools/p05/affix_pools.gd -- <输出目录>
## 退出码：0 写好；2 写不了；3 规则表没有 sources（还是 P04 结构）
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
	var r := ItemAffixes.rules()
	if not ItemAffixes.has_sources(r):
		printerr("规则表没有 sources")
		quit(3)
		return
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var db: ItemDatabase = c.items
	var gear: Array = db.ids(true).map(func(id: Variant) -> String: return String(id)).filter(func(id: Variant) -> bool:
		var d := db.get_def(StringName(String(id)))
		return d != null and (d.is_bag or (d.combat != null and _gear_tag(d) != "")))
	gear.sort()
	var sources: Array = (r["sources"] as Dictionary).keys()
	var cat_rows: Array[String] = ["id\trarity\ttag\tlisted_stat\tmain_stat\tslots\tcomplex_cap\tprocess_cap"]
	var src_rows: Array[String] = ["id\tsource\tscope\tinitial\texclusion"]
	var pool_rows: Array[String] = ["id\tok\texcluded\tempty"]
	var counts := {}
	for id in gear:
		var def := db.get_def(StringName(String(id)))
		var span := ItemAffixes.slot_range(def.rarity, r)
		cat_rows.append("%s\t%d\t%s\t%s\t%s\t%d-%d\t%d\t%d" % [id, def.rarity, "bag" if def.is_bag else _gear_tag(def),
			ItemAffixes.stat_of(def, r), ItemAffixes.main_stat(def, r), span.x, span.y,
			ItemAffixes.complex_cap(def.rarity, r), ItemAffixes.process_cap(def, r)])
		for src in sources:
			var row := ItemAffixes.source_row(String(src), r)
			var why := ItemAffixes.exclusion_for(def, String(src), r)
			var init := ItemAffixes.initial_span(def, String(src), r)
			src_rows.append("%s\t%s\t%s\t%d-%d\t%s" % [id, src, row.get("scope", ""), init.x, init.y, why])
			if why.is_empty():
				counts[src] = int(counts.get(src, 0)) + 1
		var p := ItemAffixes.pool(def, ItemAffixes.POOL_PROCESS, db, r)
		var ex: Array[String] = []
		for k in (p["excluded"] as Dictionary):
			ex.append("%s=%s" % [k, (p["excluded"] as Dictionary)[k]])
		pool_rows.append("%s\t%s\t%s\t%s" % [id, ",".join((p["ok"] as Array).map(func(x: Variant) -> String: return String(x))), "; ".join(ex), p["empty"]])
	for pair in [["categories.tsv", cat_rows], ["sources.tsv", src_rows], ["process_pool.tsv", pool_rows]]:
		var f := FileAccess.open(dir.path_join(String(pair[0])), FileAccess.WRITE)
		if f == null:
			printerr("写不了 %s" % pair[0])
			quit(2)
			return
		f.store_string("\n".join(pair[1] as Array[String]) + "\n")
		f.close()
	print("装备 %d 件；各来源可出词条件数 %s" % [gear.size(), JSON.stringify(counts)])
	quit(0)


## 装备的品类标签（盾 / 甲 / 武器），都不是返回空串
static func _gear_tag(def: ItemDef) -> String:
	for tag in ["shield", "armor", "weapon"]:
		if def.has_tag(StringName(tag)):
			return tag
	return ""
