## MOD-144：负重分项与生效值对照（真实 free_mode 开局；原入口 = RunState.carry_weight / carry_capacity / refresh_encumbrance / compile_player）。
##
##     godot --headless --path . --script res://tools/mod_144_load_effects.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_144_load.gd")


func _init() -> void:
	var c := T._content()
	var out: Array[String] = ["# MOD-144 负重对走图与开场（free_mode；本层分项 / 落地 vs 原入口）", "", "## 调用点", ""]
	for k in Mod144Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod144Run.HOST_POINTS[k]])
	out.append_array(["", "## 装卸跨档（安德烈乌斯副本，上限 9）", "",
		"| 战锤 | 开关 | 通用 / 其他 / 总重 | 上限 | 级别（分项 / 生效 / 原入口） | 走路倍数（生效 / 旅程） | 开场减益（道具 / 基线） | 出发通知 | 开场耐力上限 |",
		"|---|---|---|---|---|---|---|---|---|"])
	for n in [0, 1, 2]:
		for on in [true, false]:
			var s := T._run(c, T._char(c, &"andreus", 9))
			for i in n:
				T._put(s, &"warhammer")
			var m := Mod144Run.attach(s, {} if on else {"load.effects": false})
			var v := m.view()
			var r := m.depart("d", v["ticket"])
			var lk := m.lock("b")
			var w: Dictionary = v["weight"]
			var eff: Dictionary = v["effective"]
			out.append("| %d | %s | %d / %d / %d | %d | %d / %d / %d | %d / %d | %d / %d | %d | %s |" % [n, "开" if on else "关",
				int(w["generic"]), int(w["pct_rules"]) + int(w["earth"]), int(w["total"]), int((v["capacity"] as Dictionary)["total"]),
				int(v["level"]), int(eff["level"]), s.encumbrance_level(), int(eff["mult"]), s.travel.action_cost_mult,
				((eff["combat"] as Dictionary)["items"] as Array).size(), ((eff["combat"] as Dictionary)["baseline"] as Array).size(),
				int(r.get("notices", -1)), str(lk["max_stamina"])])
			s.dispose()
	out.append_array(["", "## 其余情形", "", "| 情形 | 结果 |", "|---|---|"])
	var z := T._run(c, T._char(c, &"andreus", 0))
	T._put(z, &"warhammer")
	var vz := Mod144Load.view(z)
	out.append("| 容量为零 + 一把战锤 | 上限 %d，级别 %d，倍数 %d |" % [int((vz["capacity"] as Dictionary)["total"]), int(vz["level"]), int(vz["mult"])])
	z.dispose()
	var mc := T._run(c, T._char(c, &"marcus", 48))
	T._put(mc, &"warhammer")
	var vm := Mod144Load.view(mc)
	out.append("| 马库斯操练 + 一把战锤 | 分项 %s；原 carry_weight %d |" % [str(vm["weight"]), mc.carry_weight()])
	mc.dispose()
	var s2 := T._run(c, T._char(c, &"andreus", 9))
	var h := T._put(s2, &"warhammer")
	var m2 := Mod144Run.attach(s2)
	var v2 := m2.view()
	s2.board.remove(h.uid)
	T._put(s2, &"warhammer")
	out.append("| 出发前换同名件 | %s |" % String(m2.depart("x", v2["ticket"])["why"]))
	T._put(s2, &"warhammer")
	var a := m2.lock("b1")
	m2.set_config({"load.effects": false})
	var a2 := m2.lock("b1")
	var b2 := m2.lock("b2")
	out.append("| 锁定后关开关 | b1 级别 %d → 回放 %d（耐力上限 %s → %s）；b2 级别 %d（耐力上限 %s） |" % [int(a["level"]), int(a2["level"]),
		str(a["max_stamina"]), str(a2["max_stamina"]), int(b2["level"]), str(b2["max_stamina"])])
	s2.dispose()
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)
