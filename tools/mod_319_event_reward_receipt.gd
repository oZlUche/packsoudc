## MOD-319：真实一局（free_mode，出生点旁事件点）挂起真实祭坛 / 上锁的箱子与临时赠物选项，逐条列这一批（抽了几件、取几件、截掉几件）、
## 原清单、被过滤（缺定义 / 独一已持 / 拒收）与实际入地 UID，及正式选后的核对。
##
##     godot --headless --path . --script res://tools/mod_319_event_reward_receipt.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_319_gift.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var uq := T._unique_id(c)
	var lines: PackedStringArray = ["# MOD-319 事件赠物清单与地面实收", "",
		"free_mode 开局，出生点旁的事件点挂起。工具：`tools/mod_319_event_reward_receipt.gd`。独一物替身：`%s`。" % String(uq), "",
		"| 事件 · 选项 | 后果（条：种类 要 / 抽 / 取 / 截 / 原因） | 原清单 | 预演（入地 / 缺定义 / 独一 / 拒收） | detail.items | item_uids → 入地 id | 核对 |",
		"| --- | --- | --- | --- | --- | --- | --- |"]
	var cases: Array = []
	for pair in [[&"event_altar", 1], [&"event_cache", 0]]:
		if c.events.has(pair[0]):
			cases.append([c.events[pair[0]], pair[1], ""])
	cases.append([T._def(&"t319_mix", [T._gi(&"salve", 2), T._gr(2), T._gi(&"t319_nope", 1), T._gi(&"salve", 0), T._gr(0), T._gr(99)]), 0, ""])
	cases.append([T._def(&"t319_uni", [T._gi(uq, 2), T._gi(&"salve", 1)]), 0, ""])
	cases.append([T._def(&"t319_held", [T._gi(uq, 1)]), 0, "held"])
	cases.append([T._def(&"t319_full", [T._gi(&"salve", 3)]), 0, "full"])
	for cs in cases:
		var st := T._at(c, cs[0])
		if st.is_empty():
			continue
		var s: RunState = st["run"]
		var old := s.storage
		if cs[2] == "held":
			s.storage.admit(ItemInstance.create(c.items.get_def(uq), 0))
		elif cs[2] == "full":
			s.storage = ItemStash.new(RunState.STORAGE_ID, 1)
		var lk := Mod319Gift.look(s, int(cs[1]))
		var srcs: PackedStringArray = []
		for sr in lk["plan"]["sources"]:
			if String(sr["kind"]) == "random":
				srcs.append("%d：随机 要%d / 抽%d / 取%d / 截%d%s" % [int(sr["at"]), int(sr["count"]), (sr["drawn"] as Array).size(), int(sr["take"]), int(sr["cut"]),
					" / " + String(sr["why"]) if String(sr["why"]) != "" else ""])
			else:
				srcs.append("%d：%s %s ×%d%s" % [int(sr["at"]), String(sr["kind"]), String(sr.get("id", sr.get("pool", ""))), int(sr.get("count", (sr["given"] as Array).size())),
					" / " + String(sr["why"]) if String(sr["why"]) != "" else ""])
		var r := Mod319Gift.choose(s, int(cs[1]), String(lk["stamp"]))
		var k: Dictionary = lk["counts"]
		lines.append("| %s · %d | %s | %s | %d / %d / %d / %d | %s | %s → %s | %s |" % [String((cs[0] as EventDef).id), int(cs[1]), "<br>".join(srcs),
			", ".join(lk["plan"]["list"]), int(k["land"]), int(k["missing_def"]), int(k["unique_owned"]), int(k["refused"]),
			", ".join(r["listed"]), str(r["uids"]), ", ".join(r.get("landed_ids", [])), "无差" if (r["diff"] as Array).is_empty() else str(r["diff"])])
		s.storage = old
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
	print(text)
	quit()
