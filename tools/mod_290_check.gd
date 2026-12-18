extends SceneTree
## MOD-290 核对表：六类场景 + 四位主神金样局，各自编解逐项比、原来和还原各打一场逐事件比、诊断包核对；
## 再列几种坏包和 calls 缺口的第一处报告。只读，不写诊断包目录。
##     godot --headless --path . --script res://tools/mod_290_check.gd -- <out.md>
const C := preload("res://core/run/mod_290/mod290_input_check.gd")
const T := preload("res://tests/battle/test_mod_290_input_check.gd")
const Diag := preload("res://tests/battle/test_diag_pack.gd")
const Gold := preload("res://tests/battle/test_compile_golden.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else ""
	var lines: Array[String] = ["# MOD-290 核对表", "", "构建 `%s`" % BuildInfo.id(), "",
		"| 场景 | 件数（我方/对方） | 规则表 | 套装 | 装载件 | 免疫 | 编解逐项 | 各打一场（事件条数） | 诊断包 | 包解出来再打 |", "|---|---|---|---|---|---|---|---|---|---|"]
	var db := Diag._items()
	var cases: Array = Diag._scenarios(db)
	var c := TestSupport.content()
	for faith in [&"brute", &"sun", &"nature", &"earth"]:
		var run := Gold._run_for(c, faith as StringName)
		if run != null:
			cases.append(["金样 %s" % faith, run.compile_player(), Diag._foe(db)])
	var bad := 0
	var k := 0
	for sc in cases:
		k += 1
		var a: CombatantSpec = sc[1]
		var b: CombatantSpec = sc[2]
		var loaded := 0
		for it in a.items:
			loaded += 1 if not it.loaded.is_empty() else 0
		var r := C.check_specs(a, b)
		var rng := Diag._rng(700 + k)
		var d := C.duel(a, b, rng.seed, rng.state, 30.0)
		var pack := T._pack(a, b, 800 + k)
		var p := C.check_pack(pack, [a, b])
		var dp := C.duel(a, b, pack.rng_seed, pack.rng_state, pack.time_limit, null, pack.specs())
		var row_ok: bool = r["ok"] and d["ok"] and p["ok"] and dp["ok"]
		bad += 0 if row_ok else 1
		lines.append("| %s | %d/%d | %d | %d | %d | %s | %s | %s（%d） | %s | %s |" % [sc[0], a.items.size(), b.items.size(), r["rules"], a.set_rules.size(),
			loaded, ",".join(a.immune_buffs), _mark(r), _mark(d), int(d["origin"]["events"]), _mark(p), _mark(dp)])
	lines.append_array(["", "## 坏包与缺口（第一处报告）", "", "| 情形 | 报告 |", "|---|---|"])
	var a2 := BattleCompiler.compile_board(Diag._board(["longsword", "poisoned_knife"], Vector2i(5, 5), db), CombatantBaseline.with_hp(100.0))
	var foe := Diag._foe(db)
	var p1 := T._pack(a2, foe, 1)
	p1.rules[int(p1.sides[0]["items"][0]["rules"][0])] = null
	lines.append("| 漏规则 | `%s` |" % JSON.stringify(C.check_pack(p1, [a2, foe])["first"]))
	var p2 := T._pack(a2, foe, 3)
	var ids: Array = p2.sides[0]["items"][0]["rules"]
	ids[0] = 1 if int(ids[0]) == 0 else 0
	lines.append("| 错索引 | `%s` |" % JSON.stringify(C.check_pack(p2, [a2, foe])["first"]))
	var p3 := T._pack(a2, foe, 4)
	p3.sides = [p3.sides[1], p3.sides[0]] as Array[Dictionary]
	lines.append("| 错侧 | `%s` |" % JSON.stringify(C.check_pack(p3, [a2, foe])["first"]))
	var p4 := T._pack(a2, foe, 5)
	p4.meta[ExperimentManifest.K_BUILD] = "other-build"
	lines.append("| 外来构建 | `%s` |" % JSON.stringify(C.check_pack(p4, [a2, foe])["first"]))
	var a3 := BattleCompiler.compile_board(Diag._board(["longsword", "shortsword"], Vector2i(5, 5), db), CombatantBaseline.with_hp(100.0))
	a3.items[0].calls = a3.items[1].source_uid
	a3.items[1].stopped = true
	lines.append("| calls 缺口：编解 | `%s` |" % JSON.stringify(C.check_specs(a3, foe)["first"]))
	var rng3 := Diag._rng(41)
	var d3 := C.duel(a3, foe, rng3.seed, rng3.state, 30.0)
	lines.append("| calls 缺口：各打一场 | `%s` |" % JSON.stringify(d3["first"]).replace("|", "/"))
	var text := "\n".join(lines) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(1 if bad > 0 else 0)


static func _mark(r: Dictionary) -> String:
	return "一样" if bool(r.get("ok", false)) else "不同：%s" % String(r.get("why", ""))
