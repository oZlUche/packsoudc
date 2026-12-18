## MOD-89 待领升级对照表（只读，不存档、不碰真实一局）：
##     godot --headless --path . --script res://tools/mod_89_upgrade_inbox.gd -- --out table.md
## 一趟真实账本走过选物、整理、强制应战、开战、求饶、结清；每段到一笔升级机会（第三段那笔在开战时重复到达），
## 列每步账本行动次数、已开升级数与待领队；结清后在背包按顺序逐笔领。退出码 0。
extends SceneTree

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const P := preload("res://core/run/faith/p07_action_ledger_practice.gd")
const I := preload("res://core/run/mod_89/mod89_inbox.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var lines: Array[String] = ["# MOD-89 战中升级机会延后到背包领取", "", "| 步 | 账本段 | 到达 / 领取 | 结果 | 行动 | 已开升级 | 待领 |", "|---|---|---|---|---|---|---|"]
	var p := P.open()
	var cfg := Mod89Config.from({})
	var c31 := Mod31Config.from({})
	var ib := I.fresh()
	var n := 0
	var steps := [["enter", "E1"], ["steal", I.P_PICK, "o1"], ["take", I.P_TIDY, "o2"], ["tidy", ""], ["slip", ""], ["enter", "E2"],
		["steal", I.P_FORCED, "o3"], ["fight", I.P_BATTLE, "o3"], ["lost", I.P_BEG, "o4"], ["ransom", I.P_BAG, ""]]
	for st in steps:
		match String(st[0]):
			"enter":
				p.enter(String(st[1]))
			"steal":
				p.confirm(L.A_STEAL)
			"take":
				p.take()
			"tidy":
				p.tidy()
			"slip":
				p.confirm(L.A_SLIP)
			"fight":
				p.confirm(L.A_FIGHT)
			"lost":
				p.lost()
			"ransom":
				p.ransom_done()
		var what := "—"
		var res := "—"
		if st.size() > 2 and String(st[2]) != "":
			var a := I.arrive(ib, cfg, {"save": "S1", "trip": "R1", "source": "lv", "opp": String(st[2]), "phase": String(st[1])})
			ib = a["inbox"]
			what = "到达 %s（%s）" % [String(st[2]), String(st[1])]
			res = "记" if bool(a["ok"]) else String(a["why"])
			var o := I.open_up(p.s, c31, ib, cfg, String(st[1]), p.ctx())
			res += " / 领取 %s" % (String(o["why"]) if not bool(o["ok"]) else "开")
		n += 1
		lines.append("| %d %s | %s | %s | %s | %d/%d | %d | %d |" % [n, String(st[0]), L.stage(p.s), what, res, int(p.s["left"]), int(p.s["cap"]),
			int(p.s["ups_opened"]), I.waiting(ib)])
	var s := p.s
	var picks := [C.C_SEE, "", C.C_KEEP, C.C_MOMENTUM]
	for k in picks.size():
		var o := I.open_up(s, c31, ib, cfg, I.P_BAG, p.ctx())
		var id := String(o["row"]["id"])
		var offer: Array = o["res"]["offer"]
		var done: Dictionary
		if String(picks[k]) == "":
			done = I.skip(o["state"], o["inbox"], cfg, I.P_BAG, id)
		else:
			done = I.pick(o["state"], c31, o["inbox"], cfg, I.P_BAG, id, String(picks[k]), "r%d" % k, p.ctx())
		s = done["state"]
		ib = done["inbox"]
		n += 1
		lines.append("| %d 背包 | %s | 领 %s：供选 %s | %s | %d/%d | %d | %d |" % [n, L.stage(s), String(o["row"]["opp"]), ",".join(offer),
			String(done["row"]["end"]) + (" " + String(picks[k]) if String(picks[k]) != "" else ""), int(s["left"]), int(s["cap"]), int(s["ups_opened"]), I.waiting(ib)])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
