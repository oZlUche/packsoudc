## MOD-273：真实章节开局图上的宝箱点逐点对照（开局原 roll 布的 / 本服务副本算的 / 抹掉后单点揭的），外加随机点经原 NodeEvents.reveal 揭成宝箱的几例。
##
##     godot --headless --path . --script res://tools/mod_273_chest_seed.gd -- --out [out.md]
extends SceneTree


func _c(d: Dictionary) -> String:
	return "%s/%s" % [str(d.get("rarity", "-")), String(d.get("skin", "-"))] if not d.is_empty() else "—"


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var lines: PackedStringArray = ["# MOD-273 宝箱布点与随机点揭晓对照", "", "格子写「稀有度/皮肤」。工具：`tools/mod_273_chest_seed.gd`。", "",
		"## 开局宝箱点", "", "| 章节 种子 | 点 | 档位 | 危险 | 开局原 roll | 副本算 | 抹掉后单点揭 | 一致 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
	for pair in [["free_mode", 4], ["free_mode", 14], ["clockwork_hourglass", 6], ["clockwork_hourglass", 9]]:
		var c := TestSupport.load_content(pair[0], ["buffs"])
		var run := RunState.start(c.chapter, pair[1], c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
		var rules: ChestRules = run.node_rules.chest if run.node_rules != null else null
		var skin: StringName = run.chapter.chest_skin
		var p := Mod273Place.new()
		for id in run.map.node_ids():
			var node := run.map.get_node(id)
			if node.type != &"chest":
				continue
			var plan := Mod273Place.plan_one(node, rules, skin)
			var bare := MapNode.from_dict(node.to_dict())
			bare.content.erase(ChestPlacer.KEY)
			var r := p.reveal(bare, rules, skin)
			var same: bool = plan == ChestPlacer.chest_of(node) and r["chest"] == plan
			lines.append("| %s %d | %d | %d | %d | %s | %s | %s | %s |" % [pair[0], pair[1], id, node.tier, node.danger, _c(ChestPlacer.chest_of(node)), _c(plan), _c(r["chest"]), "是" if same else "否"])
	lines.append_array(["", "## 随机点经原 reveal 揭成宝箱", "", "| 种子 | 点 | 档位 | 危险 | 原揭晓布的 | 副本算 | 一致 | 再访 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"])
	var c2 := TestSupport.load_content("free_mode", ["buffs"])
	var found := 0
	for seed_ in range(1, 40):
		if found >= 5:
			break
		var run := RunState.start(c2.chapter, seed_, c2.items, c2.enemies, c2.sets, [] as Array[StringName], c2.buffs)
		for id in run.map.node_ids():
			var node := run.map.get_node(id)
			if node.type != &"random" or String(node.content.get("resolved_type", "")) != "" or run.events.reveal(node) != &"chest":
				continue
			var plan := Mod273Place.plan_one(node, run.events.chest_rules(), run.events.chest_skin)
			var again := Mod273Place.new().reveal(node, run.events.chest_rules(), run.events.chest_skin)
			lines.append("| %d | %d | %d | %d | %s | %s | %s | %s |" % [seed_, id, node.tier, node.danger, _c(ChestPlacer.chest_of(node)), _c(plan),
				"是" if plan == ChestPlacer.chest_of(node) else "否", String(again["why"])])
			found += 1
			break
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
