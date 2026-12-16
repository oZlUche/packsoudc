## P05-4 只读准备（推进/P05-4-refresh.md、tasks.md 2026-12-15「设计答复，尚未开工」）：
## 按现有定义列出单槽刷新的候选，按「候选为空 / 仅一项可换 / 多项可换」分类，给出代表样本。
## 规则按设计页：普通加工池（ItemAffixes.pool POOL_PROCESS）→ 在副本中去掉目标条 → 按其余永久词条过滤重复、互斥、复杂度
## → 排除与原条完全相同的结果；概率按既有抽法（先按类别权重，再类内等权）。不改任何数据、配置或存档。
## 用法：godot --headless --path . --script res://tools/p05/refresh_samples.gd -- <输出目录>
## 输出：refresh_slots.tsv（每件 × 每种合法词条组合 × 每一位）、samples.txt（分类计数 + 代表样本）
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
	var r := ItemAffixes.rules()
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var db: ItemDatabase = c.items
	var ids: Array = db.ids(true).map(func(id: Variant) -> String: return String(id))
	ids.sort()
	var rows: Array[String] = ["id\trarity\tstat\tcombo\tslot\torig\tclass\tcandidates"]
	var counts := {"empty": 0, "single": 0, "multi": 0}
	var first := {}     # 类别 → 第一条多词条样本
	var by_stat := {}
	var skipped: Array[String] = []
	for id in ids:
		var def := db.get_def(StringName(String(id)))
		if def == null or def.combat == null or def.is_bag:
			continue
		var cap := ItemAffixes.process_cap(def, r)
		var pool: Dictionary = ItemAffixes.pool(def, ItemAffixes.POOL_PROCESS, db, r)
		var ok: Array = pool["ok"]
		if cap <= 0 or ok.is_empty():
			if ItemAffixes.main_stat(def, r) != &"":
				skipped.append("%s\t%s" % [id, pool["empty"] if String(pool["empty"]) != "" else "加工上限 0（白装无普通位）"])
			continue
		var stat := ItemAffixes.main_stat(def, r)
		for combo in _combos(ok, cap, def.rarity, r):
			for i in (combo as Array).size():
				var orig := StringName(String(combo[i]))
				var others: Array = (combo as Array).duplicate()
				others.remove_at(i)
				var cands := _refresh_candidates(ok, others, orig, def.rarity, r)
				var cls := "empty" if cands.is_empty() else ("single" if cands.size() == 1 else "multi")
				counts[cls] = int(counts[cls]) + 1
				var key := "%s/%s" % [stat, cls]
				by_stat[key] = int(by_stat.get(key, 0)) + 1
				var line := "%s\t%d\t%s\t%s\t%d\t%s\t%s\t%s" % [id, def.rarity, stat, ",".join(combo), i, orig, cls, _odds(cands, r)]
				rows.append(line)
				var sample_key := "%s/%d" % [cls, (combo as Array).size()]
				if not first.has(sample_key):
					first[sample_key] = line
	var summary: Array[String] = ["# P05-4 单槽刷新候选分类（只读，现有定义）", "",
		"每件 × 每种合法词条组合 × 每一位：empty %d，single %d，multi %d" % [counts["empty"], counts["single"], counts["multi"]], ""]
	var keys := by_stat.keys()
	keys.sort()
	for k in keys:
		summary.append("%s\t%d" % [k, by_stat[k]])
	summary.append("")
	summary.append("## 代表样本（类别/词条条数 → 第一条）")
	var sk := first.keys()
	sk.sort()
	for k in sk:
		summary.append("%s\t%s" % [k, first[k]])
	summary.append("")
	summary.append("## 有主属性但不进刷新的件")
	summary.append_array(skipped)
	for pair in [["refresh_slots.tsv", rows], ["samples.txt", summary]]:
		var f := FileAccess.open(dir.path_join(String(pair[0])), FileAccess.WRITE)
		if f == null:
			printerr("写不了 %s" % pair[0])
			quit(2)
			return
		f.store_string("\n".join(pair[1] as Array) + "\n")
		f.close()
	print("\n".join(summary))
	quit(0)


## 合法词条组合（无序、不重复、互斥不同现、复杂条不超上限），条数 1..cap
func _combos(ok: Array, cap: int, rarity: int, r: Dictionary) -> Array:
	var out: Array = []
	var n := ok.size()
	for mask in range(1, 1 << n):
		var pick: Array = []
		for b in n:
			if mask & (1 << b):
				pick.append(String(ok[b]))
		if pick.size() > cap or not _legal(pick, rarity, r):
			continue
		out.append(pick)
	return out


func _legal(pick: Array, rarity: int, r: Dictionary) -> bool:
	var table: Dictionary = r.get("candidates", {})
	var complex := 0
	for id in pick:
		var row: Dictionary = table.get(String(id), {})
		if bool(row.get("complex", false)):
			complex += 1
		for other in row.get("excludes", []):
			if pick.has(String(other)):
				return false
	return complex <= ItemAffixes.complex_cap(rarity, r)


## 设计页：去掉目标条后按其余条过滤重复、互斥、复杂度，再排除与原条相同
func _refresh_candidates(ok: Array, others: Array, orig: StringName, rarity: int, r: Dictionary) -> Array:
	var out: Array = []
	for raw in ok:
		var id := String(raw)
		if id == String(orig) or others.has(id):
			continue
		var trial := others.duplicate()
		trial.append(id)
		if _legal(trial, rarity, r):
			out.append(id)
	return out


## 候选及概率：先按类别权重抽类别，再类内等权（ItemAffixes.roll 的抽法）
func _odds(cands: Array, r: Dictionary) -> String:
	if cands.is_empty():
		return ""
	var table: Dictionary = r.get("candidates", {})
	var weights: Dictionary = r.get("category_weights", {})
	var by_cat := {}
	for id in cands:
		var cat := String((table.get(String(id), {}) as Dictionary).get("category", ""))
		if not by_cat.has(cat):
			by_cat[cat] = []
		(by_cat[cat] as Array).append(id)
	var total := 0.0
	for cat in by_cat:
		total += maxf(0.0, float(weights.get(cat, 0)))
	var parts: Array[String] = []
	for id in cands:
		var cat := String((table.get(String(id), {}) as Dictionary).get("category", ""))
		var p := 0.0 if total <= 0.0 else maxf(0.0, float(weights.get(cat, 0))) / total / float((by_cat[cat] as Array).size())
		parts.append("%s:%.3f" % [id, p])
	return ",".join(parts)
