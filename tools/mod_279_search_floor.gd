## MOD-279：搜索保底的逐件对照（真实物品库、standard 搜索表；每组只改一项）。每行一件：位、下限、压到、放宽到、池、合格数、各档权重、抽中、档内份额。
##
##     godot --headless --path . --script res://tools/mod_279_search_floor.gd -- --out [out.md]
extends SceneTree


func _f(v: Array) -> Array[int]:
	var out: Array[int] = []
	for x in v:
		out.append(int(x))
	return out


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _tiers(d: Dictionary) -> String:
	var keys := d.keys()
	keys.sort()
	var parts: PackedStringArray = []
	for k in keys:
		parts.append("%d:%.2f" % [int(k), float(d[k])])
	return " ".join(parts)


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var db := ItemDatabase.new()
	db.load_dir()
	var nr: NodeRules = load(ContentPaths.asset_file("node_rules", "standard"))
	var rules := nr.search
	var lines: PackedStringArray = ["# MOD-279 搜索保底逐件对照", "", "standard 搜索表，每次原抽 %d-%d 件。工具：`tools/mod_279_search_floor.gd`。" % [rules.items_per_search.x, rules.items_per_search.y], ""]
	var cases := [
		["A 保底 [1]，深度 0.3", 0.3, 0, 3, -1, [1], [], 0.0],
		["B 保底 5 位超过原抽数", 0.3, 0, 11, -1, [2, 2, 1, 1, 0], [], 0.0],
		["C 上限 1 压低 [4, 3]", 0.5, 1, 7, 1, [4, 3], [], 0.0],
		["D 要 5 档（无合格高档）", 1.0, 2, 5, -1, [5], [], 0.0],
		["E 矿点类 + 25% 普通池", 0.5, 0, 21, -1, [1, 0], ["mineral"], 0.25],
		["F 种类为空", 0.5, 0, 21, -1, [1], ["no_such_tag"], 0.25],
		["G 没保底（不洗）", 0.6, 1, 17, -1, [], [], 0.0],
	]
	for cs in cases:
		var res := Mod279Draw.explain(rules, db, cs[1], cs[2], _rng(cs[3]), cs[4], _f(cs[5]), {}, cs[6], cs[7])
		lines.append("## %s" % cs[0])
		lines.append("")
		lines.append("种子 %d、危险 %d、上限 %d、保底 %s；原抽数 %d → 件数 %d（保底 %d、自由 %d）；与原入口 %s，抽完后下一随机值 %d / %d；混洗前 %s → 揭示 %s" % [cs[3], cs[2], cs[4], str(cs[5]),
			int(res["n_roll"]), (res["out"] as Array).size(), int(res["floors"]), int(res["free"]), "一致" if bool(res["same"]) else "不一致", int(res["next"]), int(res["next_orig"]),
			str(res["pre_shuffle"]), str(res["out"])])
		lines.append("")
		lines.append("| 位 | 类 | 下限 | 压到 | 放宽到 | 池 | 合格 | 各档权重（档:合计） | 抽中 | 档 | 档内份额 |")
		lines.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
		for row in res["rows"]:
			lines.append("| %d | %s | %s | %s | %s | %s | %d | %s | %s | %d | %.3f |" % [int(row["slot"]), "保底" if String(row["kind"]) == "floor" else "自由",
				str(row["want"]) if int(row["want"]) >= 0 else "—", str(row["at"]) if int(row["at"]) >= 0 else "—", str(row["relaxed_to"]) if int(row["relaxed_to"]) >= 0 else "—",
				"类" if String(row["pool"]) == "kind" else "全", int(row["eligible"]), _tiers(row["tiers"]), String(row["pick"]), int(row["rarity"]), float(row["share"])])
		lines.append("")
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
