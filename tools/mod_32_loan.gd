## MOD-32 借包开关前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_32_loan.gd > table.md
## 一、三角色 × 四种开关：开页后板上借包、卸下借包、容量、恢复 / 放回按钮、出发后的借出记录、撤离后归还与差集。
## 二、开关路线（布鲁图斯，买了同款自有小包）：每步借标、UID、格数、物品去向。退出码 0。
extends SceneTree

const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")


func _init() -> void:
	var db := ItemDatabase.new()
	db.load_dir()
	var cfgs: Array = [["全开", []], ["关新借", [Mod32Keys.NEW]], ["关恢复", [Mod32Keys.RESTORE]], ["全关", Mod32Keys.ORDER]]
	var out: Array[String] = ["# MOD-32 借包开关前后表（L2-18 原布局副本与账户模拟）", "",
		"## 三角色 × 开关（新存档，无首赠）", "", "| 角色 | 开关 | 板上借包（借标 UID） | 卸下 | 格数 | 恢复 / 放回 | 借出记录 | 撤离归还 | 差集 |", "|---|---|---|---|---|---|---|---|---|"]
	for id in L.ORDER:
		for c in cfgs:
			var cfg := Mod32Config.without(c[1])
			var a0 := T.account(load("res://data/characters/%s.tres" % id) as CharacterDef, false)
			a0 = Mod32Loan.open(a0, cfg, db)["acc"]
			var lay: Dictionary = a0["trip"]["lay"]
			var on_board: Array[String] = []
			for e in lay["bags"]:
				on_board.append("%s %s %d" % [e["slot"], e["loan"], int(e["uid"])])
			var pg := Mod32Loan.page(a0, cfg)
			var room := int(L.room(lay, db)["raw"])
			var d := Mod32Loan.depart(a0, cfg, db)
			var dep: Dictionary = d["acc"]
			var rec: Dictionary = dep["issues"][0]
			var s := T.settle(dep, db, T.EXTRACT)
			var back: Array[String] = []
			for e in s["acc"]["back"]:
				back.append("%d→%s" % [int(e["uid"]), e["to"]])
			var dif := T.diff(s["acc"], 1, s["note"]["rows"], s["note"]["want"])
			out.append("| %s | %s | %s | %s | %d | %s / %s | 借 %d 留 %d | %s | %s |" % [id, c[0], "<br>".join(on_board) if not on_board.is_empty() else "—",
				", ".join(pg["off_loans"]) if not (pg["off_loans"] as Array).is_empty() else "—", room,
				_w(String(pg["restore"])), _w(String(pg["put_back"])), (rec["loans"] as Array).size(), (rec["left"] as Array).size(),
				", ".join(back) if not back.is_empty() else "—", "空" if T.diff_empty(dif) else JSON.stringify(dif)])
	out.append_array(["", "## 开关路线（布鲁图斯，买了一只自有小包）", "", "| 步 | 开关 | 动作 | 结果 | 板上包（槽 种类 UID） | 格数 |", "|---|---|---|---|---|---|"])
	var on := Mod32Config.from({})
	var off_new := Mod32Config.without([Mod32Keys.NEW])
	var acc := T.account(load("res://data/characters/brutus.tres") as CharacterDef, false, [&"bag_small"])
	var own := int(acc["rack"][0]["uid"])
	var steps: Array = [["关新借", "开页", func(a: Dictionary) -> Dictionary: return Mod32Loan.open(a, off_new, db)],
		["关新借", "放回 A", func(a: Dictionary) -> Dictionary: return Mod32Loan.lay_step(a, off_new, db, "put_back", ["A"])],
		["关新借", "恢复推荐", func(a: Dictionary) -> Dictionary: return Mod32Loan.lay_step(a, off_new, db, "restore")],
		["关新借", "自有小包进 C", func(a: Dictionary) -> Dictionary: return Mod32Loan.own_in(a, db, own, "C")],
		["关新借", "撤销", func(a: Dictionary) -> Dictionary: return Mod32Loan.lay_step(a, off_new, db, "undo")],
		["关新借", "自有小包进 C", func(a: Dictionary) -> Dictionary: return Mod32Loan.own_in(a, db, own, "C")],
		["关新借", "关页重开", func(a: Dictionary) -> Dictionary: return Mod32Loan.open(T.close(a)["acc"], off_new, db)],
		["全开", "开页（同一趟重开）", func(a: Dictionary) -> Dictionary: return Mod32Loan.open(a, on, db)],
		["关新借", "出发", func(a: Dictionary) -> Dictionary: return Mod32Loan.depart(a, off_new, db)],
		["全开", "撤离", func(a: Dictionary) -> Dictionary: return T.settle(a, db, T.EXTRACT)],
		["全开", "下一趟开页", func(a: Dictionary) -> Dictionary: return Mod32Loan.open(a, on, db)]]
	for i in steps.size():
		var st: Array = steps[i]
		var r: Dictionary = (st[2] as Callable).call(acc)
		if bool(r["ok"]):
			acc = r["acc"]
		var bags: Array[String] = []
		var cells := "—"
		if not (acc["trip"] as Dictionary).is_empty():
			for e in acc["trip"]["lay"]["bags"]:
				bags.append("%s %s %d" % [e["slot"], e["kind"], int(e["uid"])])
			cells = str(int(L.room(acc["trip"]["lay"], db)["raw"]))
		else:
			bags.append("货架 " + ", ".join((acc["rack"] as Array).map(func(e: Dictionary) -> String: return "%s %d" % [e["id"], int(e["uid"])])))
		out.append("| %d | %s | %s | %s | %s | %s |" % [i + 1, st[0], st[1], "成" if bool(r["ok"]) else "拒 " + String(r["why"]), ", ".join(bags) if not bags.is_empty() else "—", cells])
	print("\n".join(out))
	quit(0)


static func _w(w: String) -> String:
	return "可" if w == "" else w
