## P05-3 紫档准备（Codex 73276fb99：只交简报，不改开关）：三张紫色配方的差异和来源证据。
## 配方字段、产物词条资格、门槛（假设紫档开 + discovered 时还差什么）、敌人构筑里有没有、受控普通搜索（同 test_p05_blue 的找法：构筑小样、首个普通搜索点、关遇敌搜三次）
## 在种子 1..N 里翻出几次、基地集市能不能买到。
## 用法：godot --headless --path . -s res://tools/p05/purple_sources.gd -- <输出 tsv 绝对路径> [种子数，默认 800]
extends SceneTree

const F := preload("res://tests/run/test_p04_flow.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const RECIPES: Array[String] = ["smith_festering_blade", "smith_magus_staff", "smith_mithril_sword"]


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path := args[0] if not args.is_empty() else "user://purple_sources.tsv"
	var seeds := int(args[1]) if args.size() > 1 else 800
	var c := P00._content()
	var items := c.items
	var all := SmithRecipeDef.load_all()
	var lines: Array[String] = ["项\t配方\t值"]
	var outs: Array[String] = []
	for rid in RECIPES:
		var rec := SmithRecipeDef.find(all, StringName(rid))
		var d := items.get_def(rec.output)
		outs.append(String(d.id))
		lines.append("配方\t%s\t产物 %s（%s）稀有度 %d · 铺 %d 级 · 科技 %s %d · 工钱 %d · 组 %s" % [rid, d.id, Names.of(d), d.rarity, rec.level, rec.tech, rec.tech_level, rec.funds, rec.group])
		lines.append("材料\t%s\t点名 %s · 材料格 %s" % [rid, JSON.stringify(rec.inputs), JSON.stringify(rec.slots())])
		var dustable: Array[String] = []
		for key in Smithy.line_keys(rec):
			dustable.append("%s=%s" % [key, "能补 %d" % Alchemy.line_cost(rec, key, items) if Alchemy.line_cost(rec, key, items) >= 0 else "不能补"])
		lines.append("尘补\t%s\t%s" % [rid, "、".join(dustable)])
		var excl := ItemAffixes.exclusion_for(d, ItemAffixes.SRC_REAL)
		var span := ItemAffixes.initial_span(d, ItemAffixes.SRC_REAL)
		lines.append("词条\t%s\t排除 %s · 全真料初始词条 %d..%d · 标签 %s" % [rid, excl if excl != "" else "无", span.x, span.y, ",".join(d.tags.map(func(t: StringName) -> String: return String(t)))])
		# 假设紫档开、门槛 discovered：铁匠铺 3 级、科技都没点 / 都点了，各差什么
		var r := StandardCraft.rules().duplicate(true)
		r["tiers"]["3"] = {"on": true, "gate": StandardCraft.GATE_DISCOVERED, "recipes": [rid]}
		var bare := MetaState.new(GameFlow.load_meta_rules())
		bare.facility_levels[Smithy.ID] = 3
		var full := MetaState.new(GameFlow.load_meta_rules())
		full.facility_levels[Smithy.ID] = 3
		if rec.tech != &"":
			full.tech_levels[String(rec.tech)] = rec.tech_level
		lines.append("门槛\t%s\t科技没点：%s · 科技点了、没发现：%s" % [rid, StandardCraft.why_closed(bare, rec, items, r), StandardCraft.why_closed(full, rec, items, r)])
		full.found_defs[String(d.id)] = true
		lines.append("门槛\t%s\t科技点了、发现了：%s" % [rid, StandardCraft.why_closed(full, rec, items, r) if StandardCraft.why_closed(full, rec, items, r) != "" else "能做"])
	# 敌人构筑
	var enemy_dir := "res://data/authoring/enemies/"
	for f in DirAccess.get_files_at(enemy_dir):
		if not f.ends_with(".json"):
			continue
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(enemy_dir + f))
		if not (raw is Dictionary):
			continue
		for b in (raw as Dictionary).get("builds", []):
			for id in (b as Dictionary).get("items", []):
				if outs.has(String(id)):
					lines.append("敌人构筑\t%s\t%s（%s）构筑 %s 强度 %s 权重 %s" % [id, raw.get("id"), raw.get("display_name", ""), b.get("id"), JSON.stringify(b.get("strength", [])), b.get("weight", 1.0)])
	# 受控普通搜索
	var hits := {}
	for sd in range(1, seeds + 1):
		var s := F._start(c, sd, true)
		if s == null:
			continue
		for inst in F._dig(s):
			var id := String((inst as ItemInstance).def.id)
			if outs.has(id) or id == "mithril_ingot":
				(hits.get_or_add(id, []) as Array).append(sd)
		s.dispose()
	for id in outs + ["mithril_ingot"]:
		var got: Array = hits.get(id, [])
		lines.append("受控搜索\t%s\t种子 1..%d 翻出 %d 次%s" % [id, seeds, got.size(), "（前几个种子 %s）" % str(got.slice(0, 5)) if not got.is_empty() else ""])
	# 基地集市
	var mr := Market.load_rules()
	var loose := Market.loose_candidates(mr, items)
	for id in outs + ["mithril_ingot"]:
		var fixed: Array[String] = []
		for st in Market.stalls():
			if (st as StallDef).fixed and Market.catalogue(mr, items, st, mr.slots_per_level.size()).has(StringName(id)):
				fixed.append(String((st as StallDef).id))
		lines.append("基地集市\t%s\t散货摊候选 %s · 固定摊（满级）%s" % [id, "是" if loose.has(StringName(id)) else "否", ",".join(fixed) if not fixed.is_empty() else "无"])
	var fa := FileAccess.open(out_path, FileAccess.WRITE)
	fa.store_string("\n".join(lines) + "\n")
	fa.close()
	print("\n".join(lines))
	quit(0)
