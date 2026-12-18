## MOD-297：free_mode 开局（种子 4 / 11 / 14）逐个战斗点按生成口径复演档位、候选与实抽，与原 pick 和节点里预置的敌人对照；
## 再取一个搜索点按步数 / 搜索次数列临时遭遇的档位与实抽。
##
##     godot --headless --path . --script res://tools/mod_297_enemy_pick.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_297_pick.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var lines: PackedStringArray = ["# MOD-297 遭遇强度与实际候选敌人", "", "free_mode 开局，章节池 standard_ruins。工具：`tools/mod_297_enemy_pick.gd`。", "",
		"## 生成时固定的敌人", "", "| 种子 | 点 | 类型 | 危险 | 原始档 | 池内档 | 候选行 | 取最近 | 复演实抽 | 原 pick | 下一随机值同 | 预置敌人 / 档 | 同预置 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var diff_rows := 0
	var total := 0
	var run4: RunState = null
	for s in [4, 11, 14]:
		var run := T._start("297tool%d" % s, s)
		if s == 4:
			run4 = run
		for id in run.map.node_ids():
			var node := run.map.get_node(id)
			if not run.events.pool.combat_types.has(node.type) or not EnemyKit.has_enemy(node.content):
				continue
			total += 1
			var v := Mod297Pick.node_view(run.events, id)
			var fx: Dictionary = v["fixed"]
			if not bool(v["preset_same"]):
				diff_rows += 1
			lines.append("| %d | %d | %s | %d | %d | %d | %d | %s | %s | %s | %s | %s / %d | %s |" % [s, id, String(node.type), node.danger, int(fx["strength"]["raw"]), int(fx["wanted"]),
				(fx["candidates"]["picked"] as Array).size(), "是" if bool(fx["candidates"]["nearest"]) else "否", String(fx.get("pick", "—")), String(fx.get("orig_pick", "—")),
				"是" if bool(fx.get("next_same", false)) else "否", String(v["preset"]["enemy"]), int(v["preset"]["strength"]), "是" if bool(v["preset_same"]) else "**否**"])
	lines.insert(4, "战斗点 %d 个，预置与生成口径复演不同 %d 个。" % [total, diff_rows])
	lines.insert(5, "")
	lines.append_array(["", "## 探索途中才造的敌人（种子 4 第一个搜索点，as_type = search）", "", "| 步数 | 搜索次数 | 步数加档 | 搜索加档 | 封顶 | 原始档 | 池内档 | 候选行 | 复演实抽 | 原 pick | 对账 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"])
	var ev := run4.events
	var sid := -1
	for id in run4.map.node_ids():
		if run4.map.get_node(id).type == &"search":
			sid = id
			break
	for cs in [[0, 0], [11, 3], [12, 4], [24, 8], [36, 12]]:
		ev.travel.clock.total = cs[0]
		ev.searches_closed = cs[1]
		var lv: Dictionary = Mod297Pick.node_view(ev, sid, &"search", "ambush:0")["live"]
		var st: Dictionary = lv["strength"]
		lines.append("| %d | %d | %d | %d | %s | %d | %d | %d | %s | %s | %s |" % [cs[0], cs[1], int(st["parts"]["steps"]), int(st["parts"]["searches"]),
			"步" if bool(st["steps_capped"]) else ("搜" if bool(st["searches_capped"]) else "—"), int(st["raw"]), int(lv["wanted"]), (lv["candidates"]["picked"] as Array).size(),
			String(lv.get("pick", "—")), String(lv.get("orig_pick", "—")), "无差" if bool(lv["ok"]) else str(lv["diff"])])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
