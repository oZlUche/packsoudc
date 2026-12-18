## MOD-274：真实一局（自由模式 + 进阶十二）里守卫候选逐名对照：能不能当、原因、联动与增援、去掉后各出生点能到的首领；原 place_guard 挑的与本服务副本挑的。
##
##     godot --headless --path . --script res://tools/mod_274_guard_path.gd -- --out [out.md]
extends SceneTree

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var d: DifficultyDef = null
	for x in GameFlow.load_difficulties():
		if (x as DifficultyDef).id == &"ascension_12":
			d = x
	var c = NodeScreens._content()
	var lines: PackedStringArray = ["# MOD-274 守卫候选与布点对照", "", "自由模式 + 进阶十二，真实敌人库与物品库。原因：空 = 候选。工具：`tools/mod_274_guard_path.gd`。", ""]
	var shown := 0
	for s in range(1, 30):
		if shown >= 4:
			break
		var run := RunState.start(c.chapter, s, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], d)
		var have := Mod274Guard.read(run.map)
		var copy := MapGraph.from_dict(run.map.to_dict())
		Mod274Guard.strip(copy)
		var p := Mod274Guard.new()
		var lk := p.look(copy, d, run.pool, c.enemies, c.items, s)
		var res := p.place(copy, d, run.pool, c.enemies, c.items, s)
		lines.append("## 种子 %d（池 %s，出生点 %s，首领 %s）" % [s, String(run.pool.id) if run.pool != null else "—", str(lk["entries"]), str(lk["cores"])])
		lines.append("")
		lines.append("开局原 place_guard 挑 **%d**；本服务副本挑 **%d**；重布 %s；对账 %s；图与开局 %s。" % [int(have["guard"]), int(lk["pick"]),
			"成功" if bool(res["ok"]) else String(res["why"]), "无差" if p.check(copy, d, run.pool, c.enemies, c.items).is_empty() else "有差",
			"一字相同" if JSON.stringify(copy.to_dict()) == JSON.stringify(run.map.to_dict()) else "不同"])
		lines.append("")
		lines.append("| 精英 | 敌人 | 属性 | 原因 | 联动 | 增援 | 去掉后可达（出生点: 首领） |")
		lines.append("| --- | --- | --- | --- | --- | --- | --- |")
		for r in lk["rows"]:
			lines.append("| %d | %s | %s | %s | %s | %s | %s |" % [int(r["id"]), String(r["enemy"]), String(r["element"]) if String(r["element"]) != "" else "—",
				String(r["why"]) if String(r["why"]) != "" else "候选", String(r["link"]), String(r["buff"]), str(r["reach"])])
		lines.append("")
		shown += 1
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
