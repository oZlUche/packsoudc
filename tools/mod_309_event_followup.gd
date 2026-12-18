## MOD-309：真实一局（free_mode，出生点旁事件点）挂起真实连锁事件与演示随机接续，逐局列权重表、抽数、明细目标、原 choose 挂起、下一随机值与核对。
##
##     godot --headless --path . --script res://tools/mod_309_event_followup.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_309_followup.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var lines: PackedStringArray = ["# MOD-309 连续事件分支选择和待选状态", "",
		"free_mode 开局，出生点旁的事件点挂起事件、选第 0 项。演示：t309_a = 给 10 钱 + 随机接续 {b:1, c:2, d:0}；t309_rev 同表、字典插入顺序相反。工具：`tools/mod_309_event_followup.gd`。", "",
		"| 事件 | 起点种子段 | 排序 | u | 明细目标 | 原 choose 挂起 | 下一随机值 | 前项钱 | 核对 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var defs: Array = []
	if c.events.has(&"pantheon_envoy"):
		defs.append(c.events[&"pantheon_envoy"])
	defs.append(T._ev(&"t309_a", [["抽", [T._money(10), T._rand({"t309_b": 1, "t309_c": 2, "t309_d": 0})]]]))
	defs.append(T._ev(&"t309_rev", [["抽", [T._money(10), T._rand({"t309_d": 0, "t309_c": 2, "t309_b": 1})]]]))
	for def in defs:
		for seed_from in [1, 9, 17, 25, 33]:
			var st := T._at(c, def, T._leaves(), seed_from)
			if st.is_empty():
				continue
			var s: RunState = st["run"]
			var lk := Mod309Chain.look(s.events, 0)
			var order := "—"
			var u := "—"
			for step in lk["steps"]:
				if (step as Dictionary).has("table"):
					order = ",".join(step["table"]["order"])
					u = "%.4f" % float(step["draw"]["u"])
			var m0 := s.wallet.balance
			var r := Mod309Chain.choose(s.events, 0, String(lk["stamp"]))
			lines.append("| %s | %d | %s | %s | %s | %s | %d | %d | %s |" % [String(def.id), seed_from, order, u, String(lk["target"]),
				String(s.events.pending.get("event", "")), int(lk["next_rand"]), s.wallet.balance - m0, "无差" if (r["diff"] as Array).is_empty() else str(r["diff"])])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
