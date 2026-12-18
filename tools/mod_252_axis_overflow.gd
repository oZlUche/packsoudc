## MOD-252：锐目满值转致命的对照（真实匕首 + 骨阔剑 / 无武器，真实反应【激荡】的改轴效果，原 ShiftAxis.apply）。
##
##     godot --headless --path . --script res://tools/mod_252_axis_overflow.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/battle/test_mod_252_axis.gd")


func _p(v: int) -> String:
	return "%d%%" % roundi(StatMath.to_float(v) * 100.0)


func _line(name: String, _c: Dictionary, res: Dictionary) -> String:
	var r: Dictionary = res["rows"][0]
	var items: PackedStringArray = []
	for uid in r["stat_after"]["items"]:
		items.append("%d：%s→%s" % [int(uid), _p(int(r["stat_before"]["items"][uid])), _p(int(r["stat_after"]["items"][uid]))])
	var cd := "—"
	if int(r["spill_added"]) > 0:
		var bits: PackedStringArray = []
		for uid in r["spill_stat_after"]["items"]:
			bits.append("%d：%s→%s" % [int(uid), _p(int(r["spill_stat_before"]["items"][uid])), _p(int(r["spill_stat_after"]["items"][uid]))])
		cd = "、".join(bits) if not bits.is_empty() else "单位 %s→%s" % [_p(int(r["spill_stat_before"]["unit"])), _p(int(r["spill_stat_after"]["unit"]))]
	var b: Dictionary = r["before"]
	var a: Dictionary = r["after"]
	return "| %s | %d/%d/%d → %d/%d/%d | %s | %d | %d | %d | %d | %s | %s | %s |" % [name, int(b["stacks"]), int(b["system"]), int(b["carried"]), int(a["stacks"]), int(a["system"]), int(a["carried"]),
		"%d（%s）" % [int(r["best"]["uid"]), _p(int(r["best"]["value"]))] if int(r["best"]["uid"]) != 0 else "单位 %s" % _p(int(r["best"]["value"])),
		int(r["room"]), int(r["requested"]), int(r["main_added"]), int(r["spill_added"]),
		"、".join(items) if not items.is_empty() else "单位 %s→%s" % [_p(int(r["stat_before"]["unit"])), _p(int(r["stat_after"]["unit"]))], cd,
		"无差" if Mod252Axis.check(res).is_empty() else ", ".join(Mod252Axis.check(res))]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var db := T._db()
	var two := [&"knife", &"bone_broadsword"]
	var out: Array[String] = ["# MOD-252 增减层数相抵与满值转移", "",
		"装备：1 = 匕首（暴击率缺省 10%），2 = 骨阔剑（18%）。效果 = 真实反应【激荡】的改轴（锐目，满了转致命；锐目每层 +1% 暴击率，致命每层 +5% 暴击伤害）。层数写「当场 / 系统 / 携带」。", "",
		"| 情形 | 锐目层 前 → 后 | 算空间那把 | 空间 | 请求 | 实加 | 转致命 | 暴击率 | 暴击伤害 | 对账 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for case_ in [["差一层到顶", 81, 1], ["正好到顶", 79, 3], ["超过上限", 80, 5], ["已满", 82, 2], ["先失准 5 再 +8", -5, 8]]:
		var c := T._ctx(db, two)
		T._pre(c["rc"], int(case_[1]))
		out.append(_line("%s（先 %d、再 +%d）" % case_, c, Mod252Axis.run(c["rc"], T._surge(int(case_[2])))))
	var c2 := T._ctx(db, two)
	T._pre(c2["rc"], 78)
	var e := ShiftAxis.new()
	e.axis = T.CC
	e.delta = 2
	e.per_stack = true
	e.overflow_to = T.CD
	(c2["rc"] as RuleContext).reaction_stacks = 3
	out.append(_line("每层 2 × 反应 3 层（先 78）", c2, Mod252Axis.run(c2["rc"], e)))
	var c3 := T._ctx(db, two)
	T._pre(c3["rc"], 10, true)
	out.append(_line("系统 10 + 再 +75", c3, Mod252Axis.run(c3["rc"], T._surge(75))))
	var c4 := T._ctx(db, [])
	out.append(_line("无武器 +95", c4, Mod252Axis.run(c4["rc"], T._surge(95))))
	out.append("")
	out.append("空间按最高那把（骨阔剑）到 100% 算；匕首同加同样层数但停在 92%，不单独转致命。溢出只发一条致命事件；负层不溢出，和正层直接相抵。系统层（加时）与 buff 携带层都算进空间，这一下只动当场层。新开一场层数清零。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
