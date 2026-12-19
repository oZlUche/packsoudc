## MOD-412：科技等级配置与生成效果对应（[Mod412TechCheck]）。只在 docs/techs.xlsx 读出来的副本上改：
## 多级、材料分隔、重复级、缺级、无节点等级、坏参数、合法空材料；正常的逐级对独立重算，失败的定位到哪张表哪一级、看有没有残留。不写回、不删资产。
extends RefCounted

const M := preload("res://core/authoring/mod_412/mod412_tech_check.gd")
const L := TechsTable.SHEET_LEVELS


static func _loc(r: Dictionary) -> Array:
	return (r["located"] as Array).map(func(x): return "%s/%s/%s" % [x["sheet"], x["id"], x["level"]])


static func run_real(t: TestCase) -> void:
	t.begin("MOD-412 · 原表：没有问题；每份生成的 JSON 逐级对上独立重算；镜像等级表行数 = 总级数，镜像文件是最新的")
	var r := M.run_case(M.sheets())
	t.eq(r["problems"], [] as Array[String], "没有问题")
	t.check(not bool(r["built_empty"]), "生成了")
	t.eq([r["cmp"]["bad"], r["cmp"]["missing"], r["cmp"]["extra"]], [0, [], []], "%d 份文件逐项对上，不缺不多" % int(r["cmp"]["files"]))
	var omitted: Array = (r["cmp"]["rows"] as Array).filter(func(x): return String(x["field"]).ends_with("省略的默认值")).map(func(x): return x["file"].get_file())
	t.check(omitted.has("tech_bargain_1.json"), "等于默认值、导出时省略的参数单列（%s）" % [omitted])
	t.eq(r["mirror_rows"], r["tiers_total"], "镜像等级表 %d 行 = 总级数" % int(r["tiers_total"]))
	var f := {}
	TechsTable.build(M.sheets(), [] as Array[String], f)
	t.eq(TechsTable.markdown(f), FileAccess.get_file_as_string(TechsTable.MIRROR), "镜像文件就是按表生成的")


static func run_multi(t: TestCase) -> void:
	t.begin("MOD-412 · 多级：行囊三级 → tech_pack_1..3 按级次序引用，每级的效果参数落在对应那份增益里")
	var r := M.run_case(M.sheets())
	var node: Dictionary = r["built"][ContentPaths.authoring_file("techs", "pack")]
	t.eq(node["effect"]["buffs"], ["tech_pack_1", "tech_pack_2", "tech_pack_3"], "引用次序")
	var pct: Array = []
	for k in 3:
		pct.append(int(r["built"][ContentPaths.authoring_file("run_buffs", "tech_pack_%d" % (k + 1))]["effects"][0]["percent"]))
	t.eq(pct, [20, 30, 50], "三级参数")
	var pack_rows: Array = (r["cmp"]["rows"] as Array).filter(func(x): return String(x["file"]).contains("pack"))
	t.check(pack_rows.size() >= 10 and pack_rows.all(func(x): return bool(x["ok"])), "行囊相关 %d 项全对" % pack_rows.size())


static func run_materials(t: TestCase) -> void:
	t.begin("MOD-412 · 材料分隔：中英分号、中英冒号混写都认；缺冒号的那一段报错并定位到等级表那一级")
	var s := M.clone(M.sheets())
	var row := M.level_row(s, "undaunted", 1)
	t.check(row > 0, "找到不屈第 1 级")
	M.set_cell(s, L, row, "材料", "steel_ingot：2;hardwood_plank: 2；bone_dice:1")
	var r := M.run_case(s)
	t.eq(r["problems"], [] as Array[String], "混写没有问题")
	t.eq(r["built"][ContentPaths.authoring_file("techs", "undaunted")]["tiers"][0]["items"], {"steel_ingot": 2, "hardwood_plank": 2, "bone_dice": 1}, "三样材料")
	t.eq(r["cmp"]["bad"], 0, "逐项对上")
	M.set_cell(s, L, row, "材料", "steel_ingot 2；bone_dice: 1")
	var bad := M.run_case(s)
	t.eq(_loc(bad), ["等级/undaunted/1"], "缺冒号：定位到不屈第 1 级")
	t.check(bool(bad["built_empty"]), "全有或全无：一份都不生成")


static func run_levels(t: TestCase) -> void:
	t.begin("MOD-412 · 重复级 / 缺级 / 无节点等级：各自定位；build 返回空，但传进去的字段表留着读出来的科技（残留）")
	var dup := M.clone(M.sheets())
	M.add_level(dup, {"科技 id": "pack", "级": 2.0, "钱": 0.0, "效果参数（JSON）": "{\"percent\": 30}", "见识": 2.0})
	var r1 := M.run_case(dup)
	t.eq(_loc(r1), ["等级/pack/2"], "重复级：行囊第 2 级")
	t.check(bool(r1["built_empty"]) and int(r1["fields_left"]) > 0 and int(r1["partial"]) > 0,
		"build 空；f 里留了 %d 个科技；直接 generate 会出 %d 份" % [r1["fields_left"], r1["partial"]])
	var gap := M.clone(M.sheets())
	(gap[L] as Array).remove_at(M.level_row(gap, "pack", 2))
	var r2 := M.run_case(gap)
	t.eq(_loc(r2), ["等级/pack/"], "缺级：定位到行囊（不带级号）")
	t.check(String(r2["problems"][0]).contains("第 2 级缺了"), "说缺的是第 2 级")
	var orphan := M.clone(M.sheets())
	M.add_level(orphan, {"科技 id": "mod412_ghost", "级": 1.0, "钱": 10.0})
	t.eq(_loc(M.run_case(orphan)), ["等级/mod412_ghost/1"], "无节点等级：定位到那一行")


static func run_params(t: TestCase) -> void:
	t.begin("MOD-412 · 坏参数：效果参数不是 JSON → 定位；非 tech_run_buff 写了效果参数 → 也报")
	var s := M.clone(M.sheets())
	M.set_cell(s, L, M.level_row(s, "pack", 1), "效果参数（JSON）", "{percent: ")
	var r := M.run_case(s)
	t.check((r["problems"] as Array).size() >= 1 and bool(r["built_empty"]), "报错、不生成（%s）" % [r["problems"]])
	t.check(String(r["problems"][0]).contains("等级/pack 第 1 级"), "问题文字里有行囊第 1 级")
	var f := TechsTable.fields(M.sheets())
	var other := ""
	for id in f:
		if f[id]["effect"] != "tech_run_buff":
			other = id
			break
	var s2 := M.clone(M.sheets())
	M.set_cell(s2, L, M.level_row(s2, other, 1), "效果参数（JSON）", "{\"x\": 1}")
	t.eq(_loc(M.run_case(s2)), ["等级/%s/1" % other], "%s 不是 tech_run_buff，写参数报错" % other)


static func run_empty_materials(t: TestCase) -> void:
	t.begin("MOD-412 · 合法空材料：数值树清空材料只花钱 → 没有问题，生成的那一级不写 items")
	var s := M.clone(M.sheets())
	M.set_cell(s, L, M.level_row(s, "undaunted", 1), "材料", null)
	var r := M.run_case(s)
	t.eq(r["problems"], [] as Array[String], "没有问题")
	var tier: Dictionary = r["built"][ContentPaths.authoring_file("techs", "undaunted")]["tiers"][0]
	t.check(not tier.has("items") and int(tier["funds"]) == 800, "只剩钱 800（%s）" % [tier])
	t.eq(r["cmp"]["bad"], 0, "逐项对上")


static func run_readonly(t: TestCase) -> void:
	t.begin("MOD-412 · 只读：上面所有样例走完，归表管的 JSON、镜像和 xlsx 指纹都不变")
	var before := M.assets_print()
	var s := M.clone(M.sheets())
	M.add_level(s, {"科技 id": "pack", "级": 2.0})
	M.run_case(s)
	M.run_case(M.sheets())
	t.eq(M.assets_print(), before, "没写回、没删")
