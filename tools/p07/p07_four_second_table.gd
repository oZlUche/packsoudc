## P07-L1-22 A1：卡内样本的输入、估算四行和同条件确定性战斗逐行对照，写成 Markdown 表（简报用）。
## godot --headless --path . --script res://tools/p07/p07_four_second_table.gd -- <输出文件> [zh|en]
extends SceneTree

const S := preload("res://tests/run/test_p07_four_second.gd")
const F := preload("res://core/run/p07/p07_four_second.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if args.size() > 0 else "user://p07_four_second_table.md"
	UiText.lang = args[1] if args.size() > 1 else "zh"
	var spear := S._side([["foe_spear", 10, 1.2]])
	var axe := S._side([["my_axe", 10, 2.0]])
	var club := S._side([["foe_club", 5, 3.0]])
	var pair := S._side([["my_knife", 5, 1.0], ["my_sword", 5, 1.8]])
	var tie := S._side([["my_a", 5, 1.0], ["my_b", 5, 1.0]])
	var club2 := S._side([["foe_club", 5, 3.5]])
	var thin := S._side([["my_a", 5, 1.0, 5.0], ["my_b", 5, 1.0, 5.0]], 6.0)
	var swap := S._side([["my_b", 5, 1.0, 5.0], ["my_a", 5, 1.0, 5.0]], 6.0)
	var fed := S._side([["my_a", 5, 1.0, 5.0], ["my_b", 5, 1.0, 5.0]], 10.0, 10.0)
	var guard := S._side([["my_axe", 10, 2.5]], 100.0, 0.0, 6.0)
	var two := S._side([["foe_jab", 5, 1.0], ["foe_hammer", 20, 1.5]])
	var at4 := S._side([["foe_jab", 5, 1.0], ["foe_hammer", 20, 4.0]])
	var late := S._side([["foe_jab", 5, 1.0], ["foe_hammer", 20, 4.0001]])
	var cases := [
		["敌 1.2 / 我 2.0，洞察 0", axe, spear, {"insight": 0}],
		["洞察 1", axe, spear, {"insight": 1}],
		["洞察 2（同拍）", axe, spear, {"insight": 2}],
		["洞察 3", axe, spear, {"insight": 3}],
		["我 1.0、1.8，抢先", pair, club, {"rush": true}],
		["我 1.0、1.0 同拍，抢先", tie, club, {"rush": true}],
		["无合格武器，抢先", S._side([]), club, {"rush": true}],
		["两件同拍，耐力 6 只够一件", thin, club2, {}],
		["换序重算", swap, club2, {}],
		["耐力 10、每秒回 10", fed, club2, {}],
		["格挡 6：第一下全挡，第二下扣血", guard, two, {}],
		["掉血恰在 4.0 秒", guard, at4, {}],
		["晚一个时间单位 4.0001 秒", guard, late, {}],
		["缺伤害信息（锤子伤害未公开）", guard, two, {"hide": {S._uid(two, "foe_hammer"): [F.H_DAMAGE]}}],
	]
	var out: Array[String] = ["| 样本 | 输入 | 估算四行 | 同条件确定性战斗 | 一致 |", "|---|---|---|---|---|"]
	for c in cases:
		var me := c[1] as CombatantSpec
		var foe := c[2] as CombatantSpec
		var o: Dictionary = (c[3] as Dictionary).duplicate()
		o["keep_log"] = true
		var est := S._est(me, foe, o)
		var plain := S._plain(me, foe, int(o.get("insight", 0)), bool(o.get("rush", false)))
		var mine: Array[String] = []
		var theirs: Array[String] = []
		var same := true
		for k in F.ROWS:
			var r: Dictionary = (est["rows"] as Dictionary)[k]
			mine.append(F.row_text(r))
			var p: Array = plain[k]
			theirs.append("%s %s" % [F.tx(k), F.secs(int(p[0])) if int(p[0]) >= 0 else "—"])
			if String(r["state"]) != F.UNKNOWN:
				same = same and ([int(r["t"]), int(r["uid"])] if String(r["state"]) == F.SEEN else [-1, 0]) == p
		same = same and est.get("log", []) == plain["log"]
		var ins: Dictionary = est["inputs"]
		var inp := "冷却 我%s 敌%s · 耐力 %s/回 %s · 格挡 %s · 洞察 %d · 抢先 %s" % [_cools(ins["cool"][0]), _cools(ins["cool"][1]),
			F.secs(int(ins["sides"][0]["stamina"])), F.secs(int(ins["sides"][0]["stamina_regen"])), F.secs(int(ins["sides"][0]["block"])),
			int(ins["insight"]), "是" if bool(ins["rush"]) else "否"]
		out.append("| %s | %s | %s | %s | %s |" % [c[0], inp, "<br>".join(mine), "<br>".join(theirs), "是" if same else "**否**"])
	out.append("")
	out.append(F.omit_text({}))
	var fh := FileAccess.open(path, FileAccess.WRITE)
	fh.store_string("\n".join(out) + "\n")
	fh.close()
	print("\n".join(out))
	quit(0)


static func _cools(d: Dictionary) -> String:
	var parts: Array[String] = []
	for uid in d:
		parts.append(F.secs(int(d[uid])))
	return "[" + ", ".join(parts) + "]"
