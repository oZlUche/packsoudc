## MOD-311：真实一局（free_mode，出生点旁事件点）挂起真实祭坛与临时交物选项，逐局列挑法、候选数、预告首件、逐轮实拿、items_lost、余量、下一随机值与核对。
##
##     godot --headless --path . --script res://tools/mod_311_event_item_loss.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_311_loss.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var lines: PackedStringArray = ["# MOD-311 事件交物的预告与实际失去的实例", "",
		"free_mode 开局（皮包 + 短剑 + 小刀），出生点旁的事件点挂起；临时选项的地上另放 salve / dried_herbs / salve。工具：`tools/mod_311_event_item_loss.gd`。", "",
		"| 事件 · 选项 | 起点种子段 | 挑法 | 处 | 件数 | 候选 | 预告 | 逐轮（uid:id@处） | items_lost | 差 | 下一随机值 | 核对 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var cases: Array = []
	if c.events.has(&"event_altar"):
		cases.append([c.events[&"event_altar"], 0, []])
		cases.append([c.events[&"event_altar"], 1, ["knife"]])
	cases.append([T._def(&"t311_rand", [T._lose(LoseItem.Pick.RANDOM, LoseItem.Where.BOTH, 2)]), 0, ["salve", "dried_herbs", "salve"]])
	cases.append([T._def(&"t311_mix", [T._lose(LoseItem.Pick.LEAST_VALUABLE, LoseItem.Where.BOTH, 3)]), 0, ["salve", "dried_herbs"]])
	cases.append([T._def(&"t311_bag", [T._lose(LoseItem.Pick.BY_ID, LoseItem.Where.BOARD, 1, &"bag_leather", true)]), 0, []])
	for cs in cases:
		for seed_from in [1, 9, 17]:
			var st := T._at(c, cs[0], cs[2], seed_from)
			if st.is_empty():
				continue
			var s: RunState = st["run"]
			var lk := Mod311Loss.look(s.events, int(cs[1]))
			if not bool(lk["ok"]) or String(lk["locked"]) != "":
				continue
			var p: Dictionary = lk["losses"][0]
			var rs: PackedStringArray = []
			for rd in p["rounds"]:
				rs.append("%d:%s@%s%s" % [int(rd["uid"]), String(rd.get("id", "—")), String(rd.get("where", "—")), "（拒）" if String(rd["why"]) == "refused" else ""])
			var r := Mod311Loss.choose(s.events, int(cs[1]), String(lk["stamp"]))
			lines.append("| %s · %d | %d | %s | %s | %d | %d | %d | %s | %s | %d | %d | %s |" % [String((cs[0] as EventDef).id), int(cs[1]), seed_from, String(p["pick"]), String(p["where"]),
				int(p["count"]), int(p["rounds"][0]["cands"]), int(lk["preview_uid"]), " ".join(rs), ",".join(r["items_lost"]), int(p["short"]), int(lk["next_rand"]),
				"无差" if (r["diff"] as Array).is_empty() else str(r["diff"])])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
