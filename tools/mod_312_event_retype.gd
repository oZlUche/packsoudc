## MOD-312：真实一局（free_mode，出生点旁事件点）挂起真实祭坛「砸了它」与临时改型选项，列旧类型、新类型、写不写、后续行动、敌人来源、信号次序与核对；
## 再对图上带敌人的点做直接改造（原 retype）预演与实改对照。
##
##     godot --headless --path . --script res://tools/mod_312_event_retype.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_312_retype.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var lines: PackedStringArray = ["# MOD-312 事件改点后续行动与原节点内容", "",
		"free_mode 开局，出生点旁的事件点挂起，战前停。工具：`tools/mod_312_event_retype.gd`。", "",
		"## 事件内改型（原 choose）", "",
		"| 事件 · 选项 | 旧类型 | 要改 | 写 | 采用 | 后续 | 打的类型 | 敌人来源 | 信号 | resolved_type | 核对 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var cases: Array = []
	if c.events.has(&"event_altar"):
		cases.append([c.events[&"event_altar"], 2])
	cases.append([T._def(&"t312_invalid", [T._ct(&"nope"), Proceed.new()]), 0])
	cases.append([T._def(&"t312_same", [T._ct(&"event")]), 0])
	cases.append([T._def(&"t312_repeat", [T._ct(&"rest"), T._ct(&"search"), Proceed.new()]), 0])
	cases.append([T._def(&"t312_pb", [T._ct(&"battle"), Proceed.new()]), 0])
	cases.append([T._def(&"t312_elite", [T._ct(&"elite"), StartBattle.new()]), 0])
	for cs in cases:
		var st := T._at(c, cs[0])
		if st.is_empty():
			continue
		var s: RunState = st["run"]
		var lk := Mod312Retype.look(s.events, int(cs[1]))
		var r := Mod312Retype.choose(s.events, int(cs[1]), String(lk["stamp"]))
		var asked: PackedStringArray = []
		for a in lk["asked"]:
			asked.append(String(a["type"]) + ("" if bool(a["valid"]) else "（无效）"))
		lines.append("| %s · %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [String((cs[0] as EventDef).id), int(cs[1]), String(lk["old_type"]), ",".join(asked),
			"是" if bool(lk["writes"]) else "否", String(lk["used"]), String(lk["action"]), String(lk["fight"]), String(lk["source"]), " → ".join(r["signals"]),
			String(r["resolved"]), "无差" if (r["diff"] as Array).is_empty() else str(r["diff"])])
	lines.append_array(["", "## 直接改造（原 retype）", "", "| 点 | 原类型 | 改成 | 同型 | 清掉 | 现造敌人 | 配事件 | 信号 | 核对 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- |"])
	var st2 := T._at(c, T._def(&"t312_x", [T._ct(&"rest")]))
	if not st2.is_empty():
		var s2: RunState = st2["run"]
		for ty in [&"elite", &"battle", &"rest", &"search", &"nope"]:
			var n := T._enemy_node(s2)
			if n == null:
				break
			var t0 := String(NodeEvents.effective_type(n))
			var r2 := Mod312Retype.retype(s2.events, n, ty)
			var pv: Dictionary = r2["preview"]
			lines.append("| %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [n.id, t0, String(ty), "是" if bool(pv.get("same", false)) else "否", ",".join(pv.get("cleared", [])),
				"是" if bool(pv.get("built", false)) else "否", String(pv.get("event", "")), ",".join(r2["signals"]), "无差" if (r2["diff"] as Array).is_empty() else str(r2["diff"])])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
