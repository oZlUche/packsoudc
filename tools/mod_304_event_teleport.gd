## MOD-304：真实一局（free_mode，出生点旁事件点）挂起真实裂隙与演示传送事件，逐局列模式、候选数、并列集、预览点、实落点、原 choose 落点、行动点与核对。
##
##     godot --headless --path . --script res://tools/mod_304_event_teleport.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_304_teleport.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var lines: PackedStringArray = ["# MOD-304 事件传送选点到落地触发", "",
		"free_mode 开局，出生点旁的事件点挂起事件、选第 0 项。预览 = 原 option_state 那份新上下文抽一次；实落点 = 原 choose 同一份上下文（locked_reason 后）再抽。工具：`tools/mod_304_event_teleport.gd`。", "",
		"| 事件 | 起点种子段 | 模式 | 候选 | 并列 | 预览 | 实落点 | 原 choose 落点 | 预览 = 实落 | 明细行动点 | 实花 | 核对 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var defs: Array = []
	if c.events.has(&"event_rift"):
		defs.append(c.events[&"event_rift"])
	defs.append(T._def(&"t304_rand", [T._tp(Teleport.Target.RANDOM, 1, -1, 1)]))
	defs.append(T._def(&"t304_nearest", [T._tp(Teleport.Target.NEAREST, 1, -1, 0)]))
	defs.append(T._def(&"t304_farthest", [T._tp(Teleport.Target.FARTHEST, 1, -1, 0)]))
	for def in defs:
		for seed_from in [1, 9, 17, 25, 33]:
			var st := T._at(c, def, seed_from)
			if st.is_empty():
				continue
			var s: RunState = st["run"]
			var lk := Mod304Teleport.look(s.events, 0)
			if not bool(lk["ok"]):
				continue
			var tp: Dictionary = lk["teleports"][0]
			var r := Mod304Teleport.choose(s.events, 0, String(lk["stamp"]))
			lines.append("| %s | %d | %s | %d | %d | %d | %d | %d | %s | %d | %d | %s |" % [String(def.id), seed_from, String(tp["mode"]), (tp["candidates"] as Array).size(),
				(tp["tie"] as Array).size(), int(lk["preview"]), int(lk["landing"]), s.travel.current_id, "是" if bool(lk["same"]) else "否",
				int(lk["clock"]), int(r["clock"]), "无差" if (r["diff"] as Array).is_empty() else str(r["diff"])])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
