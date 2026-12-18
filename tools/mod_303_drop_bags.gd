## MOD-303：真实道具库 + 标准包池 + standard_ruins 敌人，几组固定掉落清单在普通 / 首领下的装袋缺口与逐抽明细，与原 bags_for 对账。
##
##     godot --headless --path . --script res://tools/mod_303_drop_bags.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_303_bags.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var en := T._enemies(c)
	var std := BagPool.standard()
	var lines: PackedStringArray = ["# MOD-303 战利品装袋需求与实际抽包", "",
		"标准包池（fill_target %.2f、max_bags %d、补抽 %.2f、自带 ×%.1f），敌人 %s（档位见行内上限，首领不限），每行换一个随机数种子。工具：`tools/mod_303_drop_bags.gd`。" % [std.fill_target, std.max_bags, std.extra_bag_chance, std.own_bag_weight_mult, en["plain"]], "",
		"| 清单（格） | 首领 | 上限 | 物品格 | 已有包格 | 要格 | 缺口 | 候选 | 逐抽（掷数→包→容量 / 停因） | 抽到 | 原 bags_for | 下一随机值同 | 对账 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var bag: StringName = T._bags(c.items)[0]
	var pool: EnemyPool = en["pool"]
	var sl := 2
	for t in pool.tiers:
		if t.rarity_cap >= 0:
			sl = t.strength
			break
	var seed_ := 40
	var sets := [["空", []], ["1", [1]], ["包+恰好", ["bag", int(floor(c.items.get_def(bag).cell_count() * std.fill_target))]], ["6+6", [6, 6]], ["4+4+4+6", [4, 4, 4, 6]], ["6×5", [6, 6, 6, 6, 6]]]
	for st in sets:
		var ids: Array = []
		for k in st[1]:
			ids.append(String(bag) if typeof(k) == TYPE_STRING else String(T._item(c.items, int(k))))
		for boss in [false, true]:
			seed_ += 1
			var e := Mod303Bags.explain({"dropped": ids, "treasure": []}, {"enemy": String(en["plain"]), "strength": sl, "items": []}, c.enemies, en["pool"], std, c.items, T._rng(seed_), boss)
			var steps: PackedStringArray = []
			for d in e.get("draws", []):
				steps.append("%.3f→%s→%d/%s" % [float(d["roll"]), String(d["bag"]), int(d["room"]), String(d["stop"]) if String(d["stop"]) != "" else ("续 %.3f" % float(d.get("extra_roll", 0.0)))])
			var nd: Dictionary = e.get("need", {})
			lines.append("| %s | %s | %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [st[0], "是" if boss else "否", int(e["cap"]), str(nd.get("item_cells", "—")), str(nd.get("room", "—")),
				str(nd.get("need", "—")), str(nd.get("gap", "—")), str((e.get("candidates", []) as Array).size()) if e.has("candidates") else "—",
				"；".join(steps) if not steps.is_empty() else String(e["why"]), ",".join(e["bags"]) if not (e["bags"] as Array).is_empty() else "—",
				",".join(e["orig"]) if not (e["orig"] as Array).is_empty() else "—", "是" if bool(e["next_same"]) else "否", "无差" if bool(e["ok"]) else str(e["diff"])])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
