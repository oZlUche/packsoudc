## MOD-59 证据表：共享账本败局 → 求饶 → 成交，原价 100、钱包 40、只交 A（40）。
## 用法：godot --headless --path . --script res://tools/mod_59_ransom_ledger.gd [-- --out 路径]
## 账本（MOD-31 配套，core/run/faith/p07_action_ledger.gd）不在时只打印 mod59:ledger_absent。
extends SceneTree

const A := {"key": "A", "value": 40, "ordinary": true}
const BOTH := {"neg": true, "haggle": true}


func _lost(left: int) -> Dictionary:
	var L: Variant = Mod59Keys.ledger()
	var s: Dictionary = L.fresh("run1")
	var n := maxi(1, 3 - left)
	for i in n:
		s = L.enter(s, "foe%d" % i)["state"]
		s = L.request(s, {"req": "amb%d" % i, "enc": int(s["enc"]["no"]), "ver": int(s["ver"]), "act": "ambush"})["state"]
		if i < n - 1:
			s = L.battle_over(s, true)["state"]
	return s


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path := ""
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		out_path = args[i + 1]
	var lines: Array[String] = []
	if not Mod59Keys.present():
		lines.append(Mod59Keys.WHY_ABSENT)
	else:
		lines.append("| 余次 | 关的项 | 讨价开 | 成交 | 原因 | 实付 | 账本余 | 托盘余 | 讨价记账 | ransom_done | 物品 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|")
		for left in [1, 0]:
			for off in [[], [Mod37Keys.HAGGLE], [Mod37Keys.NEG], [Mod37Keys.NEG, Mod37Keys.HAGGLE]]:
				for hon in [true, false]:
					var st: Dictionary = Mod59Ransom.lose(_lost(left), 40)["state"]
					var cfg := Mod37Config.without(off)
					var q := {"req": "r1", "enc": int(st["bind"]["enc"]), "price": 100, "tray": [A], "cards": BOTH, "haggle_on": hon}
					var r := Mod59Ransom.deal(st, cfg, q, Mod59Ransom.look(st, cfg, q))
					var f := Mod59Ransom.facts(r["state"])
					lines.append("| %d | %s | %s | %s | %s | %d | %d | %d | %d | %d | %s |" % [left, ",".join(off.map(func(k): return String(k))) if not off.is_empty() else "—",
						"是" if hon else "否", "是" if r["ok"] else "否", String(r["why"]) if r["why"] != "" else "—", int((r["res"] as Dictionary).get("paid", 0)),
						int(f["ledger_left"]), int(f["ransom_left"]), int(f["haggles"]), int(f["ransom_done"]), "A 交出" if r["ok"] else "A 留着"])
	var text := "\n".join(lines)
	print(text)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		if fa != null:
			fa.store_string(text + "\n")
	quit(0)
