## MOD-131：腰带收取、容量预查与使用对照（真实 free_mode 开局；原入口 = 事件与商店共用的 belt_grant / belt_use）。
##
##     godot --headless --path . --script res://tools/mod_131_belt_capacity.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_131_belt.gd")
const SK := preload("res://tests/run/test_character_skills.gd")


func _belt(s: RunState) -> String:
	var p := Mod131Belt.probe(s)
	var parts: Array[String] = []
	for k in p["kinds"]:
		parts.append("%s×%d" % [k, int(p["counts"][k])])
	return "%s（%d 格）" % [" ".join(PackedStringArray(parts)) if not parts.is_empty() else "空", int(p["slots"])]


func _init() -> void:
	var c := SK._content()
	var out: Array[String] = ["# MOD-131 腰带收取、容量预查与使用（free_mode；本层预演 vs 原入口逐行收）", "", "## 调用点", ""]
	for k in Mod131Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod131Run.HOST_POINTS[k]])
	out.append_array(["", "## 整单预演与实收", "", "| 情形 | 收前 | 单 | 预演（收 / 退：原因） | 原入口逐行收 | 收后一致 |", "|---|---|---|---|---|---|"])
	var cases := [
		["满槽：同类 + 异类", ["smoke_bomb", "aid_pack", "earth_walk"], [{"id": "smoke_bomb", "count": 2}, "earth_camp", "aid_pack"], {}],
		["两件抢最后一槽", ["smoke_bomb", "aid_pack"], ["earth_walk", "earth_camp"], {}],
		["同一技能三份", ["smoke_bomb", "aid_pack"], ["earth_walk", {"id": "earth_walk", "count": 2}, "earth_camp"], {}],
		["认不出 / 个数 0", [], ["zz_nobody", {"id": "smoke_bomb", "count": 0}, "aid_pack"], {}],
		["开局就关腰带", [], ["smoke_bomb"], {"belt": false}],
	]
	for cs in cases:
		var a := T._start(c, cs[3])
		var b := T._start(c, cs[3])
		if BeltModule.of(a) != null:
			T._fill(a, cs[1])
			T._fill(b, cs[1])
		var before := _belt(a)
		var p := Mod131Belt.plan(a, cs[2])
		var rows: Array[String] = []
		for r in p["rows"]:
			rows.append("%s %s" % [String(r["id"]), "收" if bool(r["kept"]) else "退：" + String(r["why"])])
		Mod131Belt.grant(a, cs[2], p["ticket"])
		var orig := T._original(b, cs[2])
		out.append("| %s | %s | %s | %s | %s | %s |" % [cs[0], before, str(T._lines_of(cs[2])), "；".join(PackedStringArray(rows)), str(orig),
			"是" if T._state(a) == T._state(b) else "否"])
	out.append_array(["", "## 其余情形", "", "| 情形 | 结果 |", "|---|---|"])
	var s := T._start(c)
	T._fill(s, ["smoke_bomb", "aid_pack"])
	var p1 := Mod131Belt.plan(s, ["earth_walk"])
	s.hooks.belt_grant(&"earth_camp", 1)
	out.append("| 预演后别处塞了一种再收 | %s；新预演：%s |" % [String(Mod131Belt.grant(s, ["earth_walk"], p1["ticket"])["why"]),
		String(((Mod131Belt.plan(s, ["earth_walk"])["rows"] as Array)[0] as Dictionary)["why"])])
	var r := T._start(c)
	T._fill(r, ["aid_pack", "aid_pack"])
	r.set_module_enabled(&"belt", false)
	out.append("| 中途停腰带 | 探针 %s、空格 %d、预演 %s；腰带 %s |" % [String(Mod131Belt.probe(r)["why"]), int(Mod131Belt.room_probe(r).call()),
		String(((Mod131Belt.plan(r, ["smoke_bomb"])["rows"] as Array)[0] as Dictionary)["why"]), _belt(r)])
	r.set_module_enabled(&"belt", true)
	r.vitality.current = r.vitality.maximum - 3
	var m := Mod131Run.attach(r)
	var v0 := r.vitality.current
	var tk := Mod131Belt.ticket_of(r, &"aid_pack")
	var u1 := m.use("u", &"aid_pack", tk)
	var u2 := m.use("u", &"aid_pack", tk)
	out.append("| 恢复后同号用两次 | 第一次 %s（used %d 次），第二次%s；体力 %d → %d；剩 %d |" % ["用了" if bool(u1["ok"]) else String(u1["why"]), int(u1.get("events", 0)),
		"回放" if bool(u2.get("replay", false)) else "又用", v0, r.vitality.current, BeltModule.of(r).count_of(&"aid_pack")])
	var off := T._start(c, {"belt": false}, SK._assaulter(SK._character(c, &"marcus")))
	var sk: RunSkill = off.skills.active_skills()[0]
	out.append("| 开局就关腰带 | 探针 %s、空格 %d；固有技能 %s |" % [String(Mod131Belt.probe(off)["why"]), int(Mod131Belt.room_probe(off).call()),
		"照用" if off.use_skill(sk.id) == "" else "不能用"])
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)
