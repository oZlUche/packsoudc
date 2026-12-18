## MOD-189：精英与首领额外掉落的去向对照（真实 free_mode 开局，同种子两局：开着 / 关项）。
##
##     godot --headless --path . --script res://tools/mod_189_bounty_route.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_189_bounty.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := TestSupport.load_content("free_mode")
	var out: Array[String] = ["# MOD-189 精英与首领额外掉落的去向（原入口 NodeEvents._settle_won / bounty_drop / _gets_elite_chest / _leave_elite_chest）", "", "## 调用点", ""]
	for k in Mod189Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod189Run.HOST_POINTS[k]])
	out.append_array(["", "## 同种子两局对照（左 = 开着本层，右 = loot.bounty 关）", "",
		"| 场景 | 额外一件 | 去向 | 宝箱里 | 尸体多出 | 尸体少了 | 保底同 | 金币同 | 核对 |", "|---|---|---|---|---|---|---|---|---|"])
	for case in [["精英留箱", "elite", 2, false, false], ["精英已有箱", "elite", 2, true, false], ["精英不留箱", "elite", -1, false, false],
			["地图关精英箱", "elite", 2, false, true], ["首领", "core", -1, false, false], ["普通敌人", "battle", -1, false, false]]:
		var p := T._pair(c)
		for s in p:
			if bool(case[3]):
				ChestPlacer.place_elite(T._node(s), 1, &"ruins", &"", &"")
			if bool(case[4]):
				(s as RunState).events.no_elite_chest = true
		var on := T._settle(p[0], {}, StringName(case[1]), int(case[2]))
		var off := T._settle(p[1], {"loot.bounty": false}, StringName(case[1]), int(case[2]))
		var more := T._extra(on["corpse"], off["corpse"])
		var less := T._extra(off["corpse"], on["corpse"])
		out.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [case[0], String(on["pick"]) if String(on["pick"]) != "" else "—（%s）" % String(on["skip"]),
			on["route"], String(on["chest"]) if String(on["chest"]) != "" else "—", ", ".join(more) if not more.is_empty() else "—", ", ".join(less) if not less.is_empty() else "—",
			"是" if on["prize"] == off["prize"] else "否", "是" if on["coins"] == off["coins"] else "否", "通过" if bool(on["ok"]) and bool(off["ok"]) else "核"])
		for s in p:
			(s as RunState).dispose()
	var text := "\n".join(out) + "\n"
	if path != "":
		var fh := FileAccess.open(path, FileAccess.WRITE)
		fh.store_string(text)
		fh.close()
	else:
		print(text)
	quit(0)
