## MOD-139：主动技能发动 / 代扣与开战标记对照（真实 free_mode 开局；通用替身 + 已定稿安德烈乌斯「偷袭」；原入口 = RunSkills.use / consume / prepare_battle）。
##
##     godot --headless --path . --script res://tools/mod_139_skill_charge.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_139_charge.gd")
const SK := preload("res://tests/run/test_character_skills.gd")


func _acct(s: RunState, id: StringName) -> String:
	return "次数 %d / 冷却 %d / 立旗 %s" % [s.skills.uses_of(id), s.skills.cooldown_of(id), "是" if s.skills.is_armed(id) else "否"]


func _init() -> void:
	var c := SK._content()
	var out: Array[String] = ["# MOD-139 主动技能发动 / 代扣与开战标记（free_mode；本层预览 → 请求 vs 原入口直接调）", "", "## 调用点", ""]
	for k in Mod139Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod139Run.HOST_POINTS[k]])
	out.append_array(["", "## 请求与原入口", "", "| 情形 | 预览 | 本层结果 | 本层后的账 | 原入口后的账 | 一致 |", "|---|---|---|---|---|---|"])
	var cases := [["替身发动", &"probe", Mod139Charge.MODE_ACTIVATE, false], ["替身代扣", &"probe", Mod139Charge.MODE_CONSUME, false],
		["替身发动失败", &"probe", Mod139Charge.MODE_ACTIVATE, true], ["突击发动（立旗）", &"assault", Mod139Charge.MODE_ACTIVATE, false],
		["躲避代扣", &"evade", Mod139Charge.MODE_CONSUME, false]]
	for cs in cases:
		var a := SK._start(c, T._probe_char(c))
		var b := SK._start(c, T._probe_char(c))
		(a.skills.skill(&"probe") as T.Probe).fail = cs[3]
		(b.skills.skill(&"probe") as T.Probe).fail = cs[3]
		var lk := Mod139Charge.look(a, cs[1], cs[2])
		var res := Mod139Charge.charge(a, lk["ticket"])
		if String(cs[2]) == Mod139Charge.MODE_ACTIVATE:
			b.skills.use(cs[1])
		else:
			b.skills.consume(cs[1])
		var hits := "（替身被发动 %d 次）" % (a.skills.skill(&"probe") as T.Probe).hits if StringName(cs[1]) == &"probe" else "（躲避 %d 步）" % a.skills.evade_left
		out.append("| %s | %s | %s%s | %s | %s | %s |" % [cs[0], String(lk["why"]) if String(lk["why"]) != "" else "能用", "成" if bool(res["ok"]) else String(res["why"]),
			hits, _acct(a, cs[1]), _acct(b, cs[1]), "是" if JSON.stringify(a.skills.to_dict()) == JSON.stringify(b.skills.to_dict()) else "否"])
		a.dispose()
		b.dispose()
	out.append_array(["", "## 其余情形", "", "| 情形 | 结果 |", "|---|---|"])
	var s := SK._start(c, T._probe_char(c))
	var m := Mod139Run.attach(s)
	var lk1 := m.look(&"probe")
	m.charge("r", lk1["ticket"])
	var again := m.charge("r", lk1["ticket"])
	out.append("| 同号请求两次 | 第二次 %s；替身被发动 %d 次；%s |" % ["回放" if bool(again.get("replay", false)) else "又发动", (s.skills.skill(&"probe") as T.Probe).hits, _acct(s, &"probe")])
	s.skills.on_step()
	out.append("| 走一步后拿旧凭据 | %s；%s |" % [String(m.charge("r2", lk1["ticket"])["why"]), _acct(s, &"probe")])
	var plain := T._plain_hp(s, c)
	m.charge("k", m.look(&"assault")["ticket"])
	s.mod07 = Mod07Config.from({"run.skills": false})
	var f1 := T._fight(s)
	var f2 := T._fight(s)
	out.append("| 立旗后关主动，连打两场 | 新请求 %s；对方生命上限 %d → %d、%d（原 %d）；标记 %s |" % [String(m.look(&"probe")["why"]), plain, f1, f2, plain,
		"已兑现" if bool((m.marks()[0] as Dictionary)["redeemed"]) else "未兑现"])
	m.set_fighting(true)
	s.mod07 = Mod07Config.from({})
	out.append("| 战斗屏开着 | %s |" % String(m.look(&"assault")["why"]))
	s.dispose()
	var an := SK._start(c, SK._character(c, &"andreus"))
	var ma := Mod139Run.attach(an)
	var u0 := an.skills.uses_of(&"ambush")
	ma.charge("a", ma.look(&"ambush")["ticket"])
	var u1 := an.skills.uses_of(&"ambush")
	an.skills.on_rest()
	out.append("| 定稿样例偷袭：发动后到休息点 | 次数 %d → %d → %d；求饶 %s |" % [u0, u1, an.skills.uses_of(&"ambush"), String(ma.look(&"ransom")["why"])])
	an.dispose()
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)
