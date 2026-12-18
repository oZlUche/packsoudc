## MOD-283：真实一局（自由模式、奉蛮神）同一座神坛连献几次 + 换一座：逐次给有效件数、原始点数、剩余额度、进得了、超出、系数、实际经验、信仰记录、对账。
##
##     godot --headless --path . --script res://tools/mod_283_offering_cap.gd -- --out [out.md]
extends SceneTree

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c = NodeScreens._content()
	var f := Support.flow(c, "mod283tool")
	f.faith_defs = FaithDef.load_all()
	var run := f.begin(c.chapter, NodeScreens._kit(c), 4)
	f.pick_spawn(run.map.entry_ids[0])
	Support.follow(run, &"brute")
	var def := run.active_faith()
	var ids: Array = []
	for id in run.items.ids():
		if def.offering_value(run.items.get_def(id)) > 0:
			ids.append(id)
	ids.sort_custom(func(a, b): return def.offering_value(run.items.get_def(a)) < def.offering_value(run.items.get_def(b)) if def.offering_value(run.items.get_def(a)) != def.offering_value(run.items.get_def(b)) else String(a) < String(b))
	var small: StringName = ids[0]
	var mid: StringName = ids[int(ids.size() * 0.5)]
	var big: StringName = ids[-1]
	var cap := LevelModule.of(run).rules().offering_cap
	var here := run.travel.current_id
	var other := -1
	for id in run.map.node_ids():
		if id != here:
			other = id
			break
	var lines: PackedStringArray = ["# MOD-283 单座神坛献祭点数与实际经验", "", "每座上限 %d 点（未乘系数）。件：小 %s（%d）、中 %s（%d）、大 %s（%d）。工具：`tools/mod_283_offering_cap.gd`。" % [cap,
		String(small), def.offering_value(run.items.get_def(small)), String(mid), def.offering_value(run.items.get_def(mid)), String(big), def.offering_value(run.items.get_def(big))], "",
		"| 次 | 座 | 献 | 有效 | 原始点数 | 已献 | 剩余 | 进得了 | 超出 | 系数 | 实际经验 | 经验池增量 | 信仰记 | 对账 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var steps := [[here, [small]], [here, [small, mid]], [here, [big]], [here, [small]], [other, [mid]]]
	var k := 0
	for st in steps:
		k += 1
		var altar := AltarModule.of(run)
		altar.used.clear()
		altar.node = int(st[0])
		var insts: Array = []
		for id in st[1]:
			insts.append(ItemInstance.create(run.items.get_def(id)))
		insts.append(null)
		var res := Mod283Offer.offer(run, insts, run.map.get_node(int(st[0])))
		var pv: Dictionary = res["preview"]
		lines.append("| %d | %s | %s | %d | %d | %d | %d | %d | %d | %.2f | %d | %.2f | %d | %s |" % [k, "这座" if int(st[0]) == here else "另一座", ",".join(st[1]), int(pv["count"]), int(pv["raw"]),
			int(pv["offered"]), int(pv["room"]), int(pv["got"]), int(pv["over"]), float(pv["mult"]), int(res["out"]["xp"]), float(res["xp_delta"]),
			int(run.faith_power.history[-1]["gained"]) if int(res["faith_rows"]) > 0 else 0, "无差" if bool(res["ok"]) else str(res["diff"])])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var fa := FileAccess.open(path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
		print("写入 ", path)
	quit(0)
