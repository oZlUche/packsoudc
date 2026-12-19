## MOD-412：科技等级 → 生成产物逐级对照表（[Mod412TechCheck]）。只读 docs/techs.xlsx 的副本，不写回、不删资产、不跑正式导入。
## 一、原表每个科技每一级：钱 / 见识 / 材料 / 效果参数 → 增益 ID，生成结果逐项对独立重算；二、改坏的副本：问题定位、是否全有或全无、残留。
##
##     godot --headless --path . --script res://tools/mod_412_tech_table.gd -- [--out=路径.md]
extends CliTool

const L := TechsTable.SHEET_LEVELS


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var before := Mod412TechCheck.assets_print()
	var base := Mod412TechCheck.sheets()
	var r := Mod412TechCheck.run_case(base)
	var f := TechsTable.fields(base)
	var lines: Array[String] = ["## MOD-412 科技等级 → 生成产物", "",
		"原表：科技 %d 个、%d 级，生成 %d 份 JSON；逐项对照 %d 项，不一致 %d、缺 %d、多 %d；镜像等级表 %d 行。" % [f.size(), r["tiers_total"], (r["built"] as Dictionary).size(),
			(r["cmp"]["rows"] as Array).size(), r["cmp"]["bad"], (r["cmp"]["missing"] as Array).size(), (r["cmp"]["extra"] as Array).size(), r["mirror_rows"]], "",
		"### 一 原表逐级", "", "| 科技 | 构件 | 级 | 钱 | 见识 | 材料 | 效果参数 | 增益 ID（引用位次） | 生成对上 |", "|---|---|---|---|---|---|---|---|---|"]
	var bad_by_file := {}
	for row in r["cmp"]["rows"]:
		if not bool(row["ok"]):
			bad_by_file[row["file"]] = true
	for id in f:
		var t: Dictionary = f[id]
		for k in (t["tiers"] as Array).size():
			var tier: Dictionary = t["tiers"][k]
			var bid := "tech_%s_%d（%d）" % [id, k + 1, k + 1] if t["effect"] == "tech_run_buff" else "—"
			var mats: Array = []
			for it in tier["items"]:
				mats.append("%s×%d" % [it, tier["items"][it]])
			var ok := not bad_by_file.has(ContentPaths.authoring_file("techs", id)) and not bad_by_file.has(ContentPaths.authoring_file("run_buffs", "tech_%s_%d" % [id, k + 1]))
			lines.append("| %s | %s | %d | %d | %d | %s | %s | %s | %s |" % [id, t["effect"], k + 1, tier["funds"], tier.get("insight", 0), "、".join(mats) if not mats.is_empty() else "—",
				JSON.stringify(tier["params"]) if not (tier["params"] as Dictionary).is_empty() else "—", bid, "是" if ok else "否"])
	var omitted: Array = (r["cmp"]["rows"] as Array).filter(func(x): return String(x["field"]).ends_with("省略的默认值"))
	lines.append("")
	lines.append("导出时等于默认值而省略的参数（已按效果脚本默认值补回再比）：" + "；".join(omitted.map(func(x): return "%s %s" % [String(x["file"]).get_file(), JSON.stringify(x["want"])])))
	lines.append_array(["", "### 二 改坏的副本", "", "| 样例 | 问题 | 定位（表/科技/级） | build 空 | f 残留科技数 | 直接 generate 份数 |", "|---|---|---|---|---|---|"])
	for cs in _cases(base):
		var c := Mod412TechCheck.run_case(cs[1])
		lines.append("| %s | %s | %s | %s | %d | %d |" % [cs[0], "<br>".join(c["problems"]).replace("|", "\\|") if not (c["problems"] as Array).is_empty() else "无",
			"、".join((c["located"] as Array).map(func(x): return "%s/%s/%s" % [x["sheet"], x["id"], x["level"]])) if not (c["located"] as Array).is_empty() else "—",
			"是" if c["built_empty"] else "否", c["fields_left"], c["partial"]])
	lines.append("")
	lines.append("资产指纹前后一致（没写回、没删）：%s" % ("是" if Mod412TechCheck.assets_print() == before else "否"))
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s" % out)
	else:
		print(md)
	finish(0)


func _cases(base: Dictionary) -> Array:
	var out: Array = []
	var s := Mod412TechCheck.clone(base)
	Mod412TechCheck.set_cell(s, L, Mod412TechCheck.level_row(s, "undaunted", 1), "材料", "steel_ingot：2;hardwood_plank: 2；bone_dice:1")
	out.append(["材料中英分隔混写", s])
	s = Mod412TechCheck.clone(base)
	Mod412TechCheck.set_cell(s, L, Mod412TechCheck.level_row(s, "undaunted", 1), "材料", "steel_ingot 2；bone_dice: 1")
	out.append(["材料缺冒号", s])
	s = Mod412TechCheck.clone(base)
	Mod412TechCheck.set_cell(s, L, Mod412TechCheck.level_row(s, "undaunted", 1), "材料", null)
	out.append(["合法空材料", s])
	s = Mod412TechCheck.clone(base)
	Mod412TechCheck.add_level(s, {"科技 id": "pack", "级": 2.0, "钱": 0.0, "效果参数（JSON）": "{\"percent\": 30}", "见识": 2.0})
	out.append(["重复级", s])
	s = Mod412TechCheck.clone(base)
	(s[L] as Array).remove_at(Mod412TechCheck.level_row(s, "pack", 2))
	out.append(["缺级", s])
	s = Mod412TechCheck.clone(base)
	Mod412TechCheck.add_level(s, {"科技 id": "mod412_ghost", "级": 1.0, "钱": 10.0})
	out.append(["无节点等级", s])
	s = Mod412TechCheck.clone(base)
	Mod412TechCheck.set_cell(s, L, Mod412TechCheck.level_row(s, "pack", 1), "效果参数（JSON）", "{percent: ")
	out.append(["坏参数", s])
	return out
