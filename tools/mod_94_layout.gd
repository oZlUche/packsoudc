## MOD-94 借包准备页开页与自有装备直接摆放前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_94_layout.gd > table.md
## 开关清单与调用点；三角色 × 四种开关的开页（借件构造、板上包、卸下栏、固定物 UID、下一个号）；布鲁图斯新借关的逐步摆放
## （每步：结果、原因、板上包 / 自有物、货架、仓库、号码）与出发、撤离；推荐初摆关的放回与出发。退出码 0。
extends SceneTree

const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")


func _init() -> void:
	var db := ItemDatabase.new()
	db.load_dir()
	var out: Array[String] = ["# MOD-94 关借包后直接摆放自有装备（L2-18 布局副本与账户模拟，MOD-32 之上）", "",
		"## 开关", "", "| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|"]
	for e in Mod94Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append("| loan.new / loan.restore | MOD-32 | true | — | 交 Mod32Config | — |")
	out.append_array(["", "## 调用点", ""])
	for hp in Mod94Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in Mod94Layout.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append_array(["", "## 开页（老档）", "", "| 角色 | 开关 | 借件构造 | 板上包 | 卸下栏 | 固定物 UID = 原 | 下一个号 = 原 | 可摆自有包 |", "|---|---|---|---|---|---|---|---|"])
	var cfgs := {"全开": {}, "推荐初摆关": {"loan.plan": false}, "新借关": {"loan.new": false}, "都关": {"loan.new": false, "loan.plan": false}}
	for id in L.ORDER:
		var ch := load("res://data/characters/%s.tres" % id) as CharacterDef
		var orig: Dictionary = T.open(T.account(ch, true))["acc"]["trip"]["lay"]
		for name in cfgs:
			var bk := Mod94Layout.new_book()
			var s: Dictionary = Mod94Layout.open(T.account(ch, true), Mod94Config.from(cfgs[name]), bk)["acc"]["trip"]["lay"]
			var pins := func(x: Dictionary) -> Array: return (x["items"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"]))
			out.append("| %s | %s | %d | %s | %s | %s | %s | %d |" % [id, name, int(bk["loan_builds"]),
				" ".join((s["bags"] as Array).map(func(e: Dictionary) -> String: return "%s:%s" % [e["slot"], e["id"]])) if not (s["bags"] as Array).is_empty() else "—",
				" ".join((s["off"] as Array).map(func(e: Dictionary) -> String: return String(e["slot"]))) if not (s["off"] as Array).is_empty() else "—",
				"是" if pins.call(s) == pins.call(orig) else "否", "是" if int(s["next"]) == int(orig["next"]) else "否", (s["own"] as Array).size()])
	out.append_array(["", "## 布鲁图斯老档 + 买一只皮包，新借关，逐步直接摆", "",
		"| 步 | 摆 | 结果 | 原因 | 板上包 | 自有物 | 货架 | 仓库 | 账户号 / 副本号 |", "|---|---|---|---|---|---|---|---|---|"])
	var cfg := Mod94Config.from({"loan.new": false})
	var book := Mod94Layout.new_book()
	var acc: Dictionary = Mod94Layout.open(T.account(load("res://data/characters/brutus.tres") as CharacterDef, true, [&"bag_leather"]), cfg, book)["acc"]
	var bags: Array = (acc["rack"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"]))
	var items: Array = (acc["store"] as Array).map(func(e: Dictionary) -> int: return int(e["uid"]))
	var steps := [[bags[0], Vector2i(0, 1), ""], [bags[1], Vector2i(1, 1), ""], [bags[1], Vector2i(3, 1), "r2"], [bags[1], Vector2i(3, 1), "r2"],
		[bags[1], Vector2i(6, 1), ""], [bags[2], Vector2i(7, 1), ""], [bags[2], Vector2i(6, 1), ""], [items[1], Vector2i(0, 1), ""],
		[items[2], Vector2i(0, 1), ""], [items[2], Vector2i(1, 1), ""], [items[3], Vector2i(2, 1), ""], [items[0], Vector2i(3, 1), ""], [123, Vector2i(4, 1), ""]]
	var i := 0
	for st in steps:
		i += 1
		var r := Mod94Layout.place(acc, db, book, int(st[0]), st[1], 0, {"rid": st[2]} if String(st[2]) != "" else {})
		acc = r["acc"]
		var m := Mod94Layout.manifest(acc)
		out.append("| %d | %d → %s%s | %s | %s | %d | %d | %d | %d | %d / %d |" % [i, int(st[0]), str(st[1]), "（rid %s）" % st[2] if String(st[2]) != "" else "",
			"重发" if r.get("replay", false) else ("成" if bool(r["ok"]) else "拒"), String(r["why"]) if String(r["why"]) != "" else "—",
			(m["bags"] as Array).size(), (m["own_items"] as Array).size(), (m["rack"] as Array).size(), (m["store"] as Array).size(), int(acc["next"]), int(acc["trip"]["lay"]["next"])])
	out.append("")
	out.append("```")
	for line in L.diagram(acc["trip"]["lay"], db):
		out.append(line)
	out.append("```")
	var d := Mod94Layout.depart(acc, cfg, db)
	acc = d["acc"]
	var rec: Dictionary = acc["issues"].back()
	out.append("- 出发：%s；借出记录 loans %s、left %s；货架 %d、仓库 %d；借件构造 %d 次" % ["成" if bool(d["ok"]) else String(d["why"]), str(rec["loans"]), str(rec["left"]),
		(acc["rack"] as Array).size(), (acc["store"] as Array).size(), int(book["loan_builds"])])
	acc = T.settle(acc, db, T.EXTRACT)["acc"]
	out.append("- 撤离：货架 %d、仓库 %d、借件收回 %d" % [(acc["rack"] as Array).size(), (acc["store"] as Array).size(), (acc["back"] as Array).size()])
	var pc := Mod94Config.from({"loan.plan": false})
	var pb := Mod94Layout.new_book()
	var pa: Dictionary = Mod94Layout.open(T.account(load("res://data/characters/brutus.tres") as CharacterDef, true), pc, pb)["acc"]
	pa = Mod94Layout.lay_step(pa, pc, db, "put_back", ["A"])["acc"]
	var pd: Dictionary = Mod94Layout.depart(pa, pc, db)["acc"]
	out.append("- 推荐初摆关：放回 A 后出发，借出 %d、当场归还 %d" % [(pd["issues"].back()["loans"] as Array).size(), (pd["back"] as Array).size()])
	print("\n".join(out))
	quit(0)
