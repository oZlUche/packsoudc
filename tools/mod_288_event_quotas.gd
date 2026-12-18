## MOD-288：真实生成图（free_mode 开局，清掉事件后重铺）逐图明细：事件点数、组内布点（加两组演示组：ga 要 2 个偏前期、gb 要 1 个）、
## 普通布点、全满转场、预设、各限额用量，与原 EventPlacer.fill 在副本上的结果对账。
##
##     godot --headless --path . --script res://tools/mod_288_event_quotas.gd -- --out [out.md]
extends SceneTree


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var lines: PackedStringArray = ["# MOD-288 成组事件布点与全图限额", "",
		"free_mode 开局图，清掉 event / event_group 后在副本上重铺；演示组 ga（2 个、偏前期）、gb（1 个）加在规则副本上（真实规则没配组）。工具：`tools/mod_288_event_quotas.gd`。", "",
		"| 种子 | 事件点 | 组 ga 放（点:深度） | 组 gb 放 | 普通配上 | 全满转场 | 随机点 | 限额用满 | 超额 | 返回数 | 原返回数 | 事件键同原 | 对账 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	for s in range(1, 7):
		var run := RunState.start(c.chapter, s, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
		var rules := run.node_rules.duplicate(true) as NodeRules
		var tab: Dictionary = rules.events_by_type.get("event", {})
		var some: Array = tab.keys()
		Ids.sort(some)
		rules.event_groups = {"ga": {"max_per_map": 2, "early": true, "events": {String(some[0]): 1.0}}, "gb": {"max_per_map": 1, "events": {String(some[1]): 1.0}}}
		var bare := MapGraph.from_dict(run.map.to_dict())
		var evn := 0
		for id in bare.node_ids():
			bare.get_node(id).content.erase("event")
			bare.get_node(id).content.erase("event_group")
			if bare.get_node(id).type == &"event":
				evn += 1
		var ref := MapGraph.from_dict(bare.to_dict())
		var ref_n := EventPlacer.fill(ref, rules)
		var rep := Mod288Quota.report(bare, rules)
		var cols := {}
		for g in rep["groups"]:
			var bits: PackedStringArray = []
			for p in g["placed"]:
				bits.append("%d:%.2f" % [int(p["node"]), float(p["depth"])])
			cols[String(g["group"])] = ",".join(bits) + ("（差 %d）" % int(g["short"]) if int(g["short"]) > 0 else "")
		var whys := {}
		for r in rep["normal"]:
			whys[String(r["why"])] = int(whys.get(String(r["why"]), 0)) + 1
		var full := 0
		var over := 0
		for r in rep["caps"]:
			if int(r["left"]) == 0:
				full += 1
			if bool(r["over"]):
				over += 1
		lines.append("| %d | %d | %s | %s | %d | %d | %d | %d / %d | %d | %d | %d | %s | %s |" % [s, evn, cols.get("ga", "—"), cols.get("gb", "—"),
			int(whys.get("filled", 0)), int(whys.get("capped_all", 0)), int(whys.get("random", 0)), full, (rep["caps"] as Array).size(), over,
			int(rep["count"]), ref_n, "是" if rep["events"] == Mod288Quota._events(ref) else "否", "无差" if bool(rep["ok"]) else str(rep["diff"])])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
