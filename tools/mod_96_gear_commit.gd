## MOD-96 战后一致提交前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_96_gear_commit.gd > table.md
## 开关清单与调用点；两件同破的逐件实值、占位与通知；同名换件 / 末件校验失败 / 军功被动过：本层与原 MOD-08 逐件写对照；
## 分别关耐久、军功与同关；通知失败重发。退出码 0。
extends SceneTree

const T := preload("res://tests/run/test_mod_96_gear_commit.gd")
const H := preload("res://core/inventory/mod_08/mod08_item_host.gd")


func _show(board: GridInventory, uids: Array) -> String:
	var out: Array[String] = []
	for u in uids:
		var inst := board.get_item(int(u))
		out.append("%d:%s" % [int(u), ("耐久 %d 军功 %d" % [inst.charges(), GrowthProfile.honor_of(inst)]) if inst != null else "不在"])
	return "；".join(out)


func _init() -> void:
	var db := T._db()
	var out: Array[String] = ["# MOD-96 战后耐久、破损和军功一致提交（MOD-08 真实棋盘与破碎之上）", "",
		"## 开关", "", "| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|"]
	for e in Mod96Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append("| items.* 十项 | MOD-08 | true | — | 交 MOD-08 快照 | — |")
	out.append_array(["", "## 调用点", ""])
	for hp in Mod96Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in Mod96Commit.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	var ids := [T.CRYS_A, T.CRYS_B, T.PLATE]
	out.append_array(["", "## 两件同破（精英战胜，两颗晶石各剩 1）", "", "| 件 | 写前 → 写后 | 破碎 | 占位 | 通知 |", "|---|---|---|---|---|"])
	var board := T._board(db, 1, 0)
	var cfg := Mod96Config.from({})
	var book := Mod96Commit.new_book()
	var box := {}
	var r := Mod96Commit.commit(board, db, cfg, book, T._open(board, cfg, "b1"), T._f("b1"), [], T._sender(box))
	var rec: Dictionary = r["receipt"]
	for u in ids:
		var w: Array = rec["wear"].get(str(u), [])
		var h := int(rec["honor"].get(str(u), 0))
		var br := ""
		var at := ""
		for x in rec["broken"]:
			if int(x["uid"]) == u:
				br = String(x["result"]) + ((" → %s#%d" % [x["into"], int(x["into_uid"])]) if String(x["into"]) != "" else "")
				at = "(%d,%d)" % [int(x["at"][0]), int(x["at"][1])]
		out.append("| %d | %s | %s | %s | %s |" % [u, ("耐久 %d → %d" % [w[0], w[1]]) if not w.is_empty() else ("军功 +%d" % h), br if br != "" else "—", at if at != "" else "—",
			str((box["got"] as Array).count("b1@%d" % u))])
	var again := Mod96Commit.commit(board, db, cfg, book, T._open(board, cfg, "b1"), T._f("b1"), [], T._sender(box))
	out.append("", )
	out.append("重发同一场：%s，通知调用 %d 次。" % [again["why"], int(box["calls"])])
	out.append_array(["", "## 校验失败：本层整批拒 vs 原逐件写", "", "| 情形 | 本层结果 | 本层写后 | 原 MOD-08 写后 |", "|---|---|---|---|"])
	for c in ["同名换件（A 换成新 UID 同名件）", "末件（B）开战后耐久被改", "军功牌开战后被加 1"]:
		var bs := [T._board(db, 2, 1), T._board(db, 2, 1)]
		var ops := [T._open(bs[0], cfg, "x"), T._open(bs[1], cfg, "x")]
		for b in bs:
			match c[0]:
				"同":
					b.remove(T.CRYS_A)
					var n := T._inst(db.get_def(&"mod96_crystal"), T.SWAP)
					n.state[WearProfile.CHARGES_KEY] = 2
					b.place(n, Vector2i(1, 0), 0)
				"末":
					b.get_item(T.CRYS_B).state[WearProfile.CHARGES_KEY] = 5
				_:
					GrowthProfile.add_honor(b.get_item(T.PLATE), 1)
		var mine := Mod96Commit.commit(bs[0], db, cfg, Mod96Commit.new_book(), ops[0], T._f("x"), [])
		H.apply_battle(bs[1], cfg.s08, T._f("x"), ops[1]["spec"], [], func(b: GridInventory, i: ItemInstance) -> void: WearModule.shatter(b, i, db))
		out.append("| %s | %s（%d） | %s | %s |" % [c, mine["why"], int(mine.get("uid", -1)), _show(bs[0], ids), _show(bs[1], ids)])
	out.append_array(["", "## 分别关", "", "| 开关 | 耐久写 | 军功写 | 破碎 | 通知 |", "|---|---|---|---|---|"])
	for raw in [{}, {"items.wear": false}, {"items.honor": false}, {"items.wear": false, "items.honor": false}]:
		var b := T._board(db, 1, 0)
		var c2 := Mod96Config.from(raw)
		var bx := {}
		var rr := Mod96Commit.commit(b, db, c2, Mod96Commit.new_book(), T._open(b, c2, "s"), T._f("s"), [], T._sender(bx))
		out.append("| %s | %d | %d | %d | %d |" % [str(raw) if not raw.is_empty() else "全开", (rr["receipt"]["wear"] as Dictionary).size(), (rr["receipt"]["honor"] as Dictionary).size(),
			(rr["receipt"]["broken"] as Array).size(), int(rr["sent"])])
	out.append_array(["", "## 通知失败重发", ""])
	var b3 := T._board(db, 1, 0)
	var bk3 := Mod96Commit.new_book()
	var f1 := {}
	var r3 := Mod96Commit.commit(b3, db, cfg, bk3, T._open(b3, cfg, "n"), T._f("n"), [], T._sender(f1, 99))
	var v0 := T._vals(b3)
	var f2 := {}
	var n2 := Mod96Commit.notify(bk3, T._sender(f2))
	var n3 := Mod96Commit.notify(bk3, T._sender(f2))
	out.append("- 写完发通知全失败：发出 %d，待发 %d；重发：发出 %d（实物不变 %s），再发 %d" % [int(r3["sent"]), 2, int(n2["sent"]), str(T._vals(b3) == v0), int(n3["sent"])])
	print("\n".join(out))
	quit(0)
