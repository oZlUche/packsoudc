## MOD-217：局内换包对照（真实 GridInventory / ItemStash；原 replace_bag + 落地，与原 DragLayer 一样）。
##
##     godot --headless --path . --script res://tools/mod_217_bag_replace.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_217_swap.gd")
const S := preload("res://core/run/mod_217/mod217_swap.gd")


func _ids(a: Array) -> String:
	return "—" if a.is_empty() else ", ".join(a.map(func(x: Variant) -> String: return str(x)))


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var d := T._defs()
	var out: Array[String] = ["# MOD-217 局内换包（本层 look / confirm vs 原 replace_bag + 落地，同样两份棋盘）", "",
		"旧包 tall（2×3，UID 1）在 (0,0)：dot 11 (0,0)、12 (1,0)、13 (0,2)、14 (1,2)；旁边 side 包（UID 3）在 (2,0)；bar 15 横跨两包 (1,1)-(2,1)。手上 square（2×2，UID 2），带货时为 wide（3×2）装 stick 21 与 dot 22。", "",
		"| 情形 | 本层结果 | 预测掉 | 原入口真实掉 | 棋盘与原 | 地面与原 |", "|---|---|---|---|---|---|"]
	var cases := [["大换小", "plain", 0, 0, {}], ["带货旋转 90 度", "carry", 1, 0, {}], ["13 玩家锁着", "lock13", 0, 0, {}],
		["14 是基石（留不下）", "stone14", 0, 0, {}], ["地上只收 1 件", "plain", 0, 1, {}], ["确认后存档失败（退回）", "plain", 0, 0, {"save": func() -> bool: return false}]]
	for cs in cases:
		var a := T._scene(d, int(cs[3]))
		var b := T._scene(d, int(cs[3]))
		for s in [a, b]:
			match String(cs[1]):
				"carry":
					T._with_payload(d, s, "wide", [[21, "stick", Vector2i(0, 0)], [22, "dot", Vector2i(2, 1)]])
				"lock13":
					((s["board"] as GridInventory).get_item(13) as ItemInstance).set_locked(true)
				"stone14":
					((s["board"] as GridInventory).get_item(14) as ItemInstance).set_stone(true)
		var r := T._go(a, Vector2i(0, 0), int(cs[2]), S.new_book(), "r1", null, cs[4])
		var o: Dictionary = (b["board"] as GridInventory).replace_bag(1, b["hand"], b["payload"], Vector2i(0, 0), int(cs[2]))
		var real: Array = []
		if bool(o["ok"]):
			real = (o["shed"] as Array).map(func(it: ItemInstance) -> int: return it.uid)
			real.sort()
			for it: ItemInstance in o["shed"]:
				(b["stash"] as ItemStash).insert(it)
		var tk: Dictionary = r["ticket"]
		var why := "成" if String(r["why"]) == "" else String(r["why"])
		out.append("| %s | %s | %s | %s | %s | %s |" % [cs[0], why, _ids(tk.get("falling", [])), _ids(real) if bool(o["ok"]) else "原拒",
			"一样" if S.layout_of(a["board"]) == S.layout_of(b["board"]) else "不同",
			"一样" if T._ground(a) == T._ground(b) else "不同（原 %s / 本层 %s）" % [_ids(T._ground(b)), _ids(T._ground(a))]])
	out.append("")
	out.append("「不同」只出现在两格：地上只收 1 件时原入口照换、第二件落不了地（原 DragLayer 预览先拒，直接调 replace_bag 才会这样），本层报价就拒；存档失败本层退回原样，原入口不看存档。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
