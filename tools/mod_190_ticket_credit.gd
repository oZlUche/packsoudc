## MOD-190：首领制式券与实物战利品分账对照（真实 free_mode 开局 + 真实 MetaState.absorb）。
##
##     godot --headless --path . --script res://tools/mod_190_ticket_credit.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_190_ticket.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const K := preload("res://core/run/mod_190/mod190_ticket.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T.Grid._content()
	var out: Array[String] = ["# MOD-190 首领制式券与实物战利品分账（原入口 NodeEvents._settle_won → tally → RunResult.tickets → MetaState.absorb）", "", "## 调用点", ""]
	for k in Mod190Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod190Run.HOST_POINTS[k]])
	out.append_array(["", "## 授券（局内）", "", "| 场景 | 原因 | 授 | 通知 | 局内计数 | 尸体件数 | 金币 | 核对 |", "|---|---|---|---|---|---|---|---|"])
	for case in [["核心首领", {}, "core", ""], ["关项", {"loot.boss_ticket": false}, "core", ""], ["坏值", {"loot.boss_ticket": "x"}, "core", ""],
			["缺定义", {}, "core", "no_such_ticket"], ["普通战", {}, "battle", ""], ["关战利品（无掉落规则）", {}, "core", "nodrop"]]:
		var s := CS._start(c, null)
		if String(case[3]) == "nodrop":
			s.events.drop_rule = null
		elif String(case[3]) != "":
			s.events.boss_ticket = StringName(String(case[3]))
		var r := T._win(s, case[1], StringName(case[2]))
		out.append("| %s | %s | %d | %d | %d | %d | %d | %s |" % [case[0], String(r["skip"]) if String(r["skip"]) != "" else "—", int(r["granted"]), int(r["notice"]),
			T._tally(s), (r["corpse"] as Array).size(), int(r["coins"]), "通过" if bool(r["ok"]) else str(r.get("check", ""))])
		s.dispose()
	out.append_array(["", "## 入券夹（局外，券夹原有 2 张；随身一张实物券）", "", "| 结局 | 分列 | 预期增量 | 实收后张数 | 仓库里的券 | 重复结算 | 核对 |", "|---|---|---|---|---|---|---|"])
	var def := c.items.get_def(StringName(T.TID))
	for extracted in [false, true]:
		var s := T.Grid._extracted(c, 31, T.Grid._kit(c))
		if not extracted:
			s.phase = RunState.Phase.DEFEATED
			s.end_reason = &"vitality_depleted"
		T._win(s, {})
		var inst := ItemInstance.create(def, 0)
		s.board.try_add(inst)
		var res := RunResult.estimate(s, extracted)
		var meta := T._meta(c)
		var p := K.preview(res, meta)
		var parts: Array[String] = []
		for row in p["rows"]:
			parts.append("%s %s×%d%s" % [row["from"], row["id"], int(row["n"]), " uid %d" % int(row["uid"]) if row.has("uid") else ""])
		meta.absorb(res)
		var ck := K.check(meta, p)
		var p2 := K.preview(res, meta)
		meta.absorb(res)
		var ck2 := K.check(meta, p2)
		out.append("| %s | %s | %d | %d | 0 | %s | %s |" % ["撤离" if extracted else "战败", "；".join(parts), int((p["want"] as Dictionary).get(T.TID, 0)),
			meta.ticket_count(StringName(T.TID)), "不再加" if bool(ck2["ok"]) and bool(p2["dup"]) else "核", "通过" if bool(ck["ok"]) else str(ck["check"])])
		s.dispose()
	var text := "\n".join(out) + "\n"
	if path != "":
		var fh := FileAccess.open(path, FileAccess.WRITE)
		fh.store_string(text)
		fh.close()
	else:
		print(text)
	quit(0)
