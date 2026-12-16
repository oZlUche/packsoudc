## P07-L2-09 Marcus's phalera practice (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_marcus_formation.gd -- --table
##                                                                                         <- the tables (markdown) on stdout
## Samples: [P07MarcusFormationPractice] (Marcus as the data has him, real items around the phalera, a borrowed foe).
## Exit 0 = the tables were written.
extends CliTool

const F := preload("res://core/run/faith/p07_marcus_formation.gd")
const E := preload("res://core/run/faith/p07_marcus_formation_effect.gd")
const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		print(table())
		finish(0)
		return
	print("usage: --table")
	finish(1)


static func n(v: int) -> String:
	var f := StatMath.to_float(v)
	return str(int(f)) if is_equal_approx(f, round(f)) else ("%.2f" % f).rstrip("0").rstrip(".")


static func t_of(v: int) -> String:
	return "%.2f" % StatMath.to_float(v)


## The whole set of tables
static func table() -> String:
	var out: PackedStringArray = []
	out.append(layout_table())
	out.append(fight_table())
	out.append(special_table())
	out.append(three_table())
	return "\n\n".join(out)


static func layout_table() -> String:
	var rows: PackedStringArray = ["### 军功牌四邻（真实摆放）", "",
		"| 摆法 | 上 | 下 | 左 | 右 | 只碰角 | 02P2 盾 / 开场盾 / 格挡 | 02P4 横轴 | 02P4 竖轴 |", "|---|---|---|---|---|---|---|---|---|"]
	for layout in P.LAYOUT_ORDER:
		var built := P.board_of(layout)
		var b := built["board"] as GridInventory
		var c := F.contacts(b)
		var cells: PackedStringArray = []
		for d in F.DIRS:
			var k := P.key_of(built, int(c["dirs"][d]))
			cells.append(k if k != "" else "-")
		var diag: PackedStringArray = []
		for u in c["diag"]:
			diag.append(P.key_of(built, int(u)))
		var dis := F.discipline(b, c)
		var cov := F.cover(b, c)
		var p2 := String(dis["why"]) if String(dis["why"]) != "" else "%d / %d / +%d" % [(dis["shields"] as Array).size(), int(dis["shield"]), int(dis["block"])]
		var axes: PackedStringArray = []
		for axis in F.AXIS_ORDER:
			var a: Dictionary = cov[axis]
			if String(a["why"]) != "":
				axes.append(String(a["why"]))
			else:
				axes.append("%s + %s" % [P.key_of(built, int(a["uids"][0])), P.key_of(built, int(a["uids"][1]))])
		rows.append("| %s | %s | %s | %s | %s | %s |" % [layout, " | ".join(cells), ", ".join(diag) if not diag.is_empty() else "-", p2, axes[0], axes[1]])
	return "\n".join(rows)


## Per-hit sources of [param out]: your first hits up to [param upto] seconds and the foe's first two
static func hits_rows(out: Dictionary, upto: float) -> PackedStringArray:
	var rows: PackedStringArray = []
	for h in out["hits"]:
		if int(h["t"]) > StatMath.from_float(upto):
			break
		var parts: PackedStringArray = ["基础 %s" % n(int(h["base"]))]
		if int(h["pct"]) != 0:
			parts.append("军功牌 +%d%%" % roundi(StatMath.to_float(int(h["pct"])) * 100.0))
		if int(h["cover"]) != 0:
			parts.append("交叉掩护 +%s" % n(int(h["cover"])))
		if int(h["step"]) != 0:
			parts.append("齐步 +%s" % n(int(h["step"])))
		if int(h["relay"]) != 0:
			parts.append("接力 +%s" % n(int(h["relay"])))
		if bool(h["crit"]):
			parts.append("暴击")
		rows.append("| %s | 我方 %s | %s | %s | %s |" % [t_of(int(h["t"])), String(h["key"]), "、".join(parts), n(int(h["raw"])), n(int(h["amount"]))])
	var i := 0
	for h in out["taken"]:
		if i >= 2:
			break
		i += 1
		var parts: PackedStringArray = ["原始 %s" % n(int(h["raw"])), "格挡 %s" % n(int(h["block"]))]
		if int(h["shield"]) != 0:
			parts.append("开场盾 %s" % n(int(h["shield"])))
		if int(h["hold"]) != 0:
			parts.append("守住阵线 %s" % n(int(h["hold"])))
		rows.append("| %s | 对手 %s | %s | %s | %s |" % [t_of(int(h["t"])), String(h["key"]), "、".join(parts), n(int(h["raw"])), n(int(h["amount"]))])
	return rows


static func dealt(out: Dictionary, upto: float = 999.0) -> int:
	var s := 0
	for h in out["hits"]:
		if int(h["t"]) < StatMath.from_float(upto):
			s += int(h["amount"])
	return s


static func taken(out: Dictionary) -> int:
	var s := 0
	for h in out["taken"]:
		s += int(h["amount"])
	return s


static func fight_table() -> String:
	var rows: PackedStringArray = ["### 换位前后，首战与第五战（持 02P2 + 02P4）", "",
		"首战军功牌铜阶（0 军功），第五战银阶（前四场普通胜利 4 军功：贴边武器伤害 +5%、速度 +5%、耐力消耗 −5%）。对手为借用短剑数值的样本（每 2.5 秒 28 点，400 生命），战斗 12 秒。", "",
		"| 场次 | 摆法 | 前 6 秒我方伤害 | 12 秒我方伤害 | 我方受伤 | 剩余耐力 |", "|---|---|---|---|---|---|"]
	var outs := {}
	for fight in P.FIGHT_ORDER:
		for layout in ["line", "corner"]:
			var out := P.play("a1_line", fight, {"layout": layout, "held": [F.P2, F.P4]})
			outs["%d:%s" % [fight, layout]] = out
			rows.append("| 第 %d 战 | %s | %s | %s | %s | %s |" % [fight, layout, n(dealt(out, 6.0)), n(dealt(out)), n(taken(out)), n(int(out["stamina"]))])
	for fight in P.FIGHT_ORDER:
		for layout in ["line", "corner"]:
			rows.append("")
			rows.append("#### 第 %d 战 · %s：每击来源（前 3 秒我方，及对手前两击）" % [fight, layout])
			rows.append("")
			rows.append("| 秒 | 出手 | 来源 | 原始 | 落到身上 |")
			rows.append("|---|---|---|---|---|")
			rows.append_array(hits_rows(outs["%d:%s" % [fight, layout]], 3.0))
	return "\n".join(rows)


static func special_table() -> String:
	var rows: PackedStringArray = ["### 02S1 齐步与 02S2 守住阵线（line，首战）", "", "| 场景 | 来源 | 结果 |", "|---|---|---|"]
	var step := P.play("a1_step", 1)
	for l in P.lines(step, E.A_STEP):
		rows.append("| 02S1 | %s 秒 %s 首次自主命中 +%s | 原始 %s → %s |" % [t_of(int(l["t"])), P.key_of({"keys": step["keys"]}, int(l["uid"])), n(int(l["add"])), n(int(l["raw_before"])), n(int(l["raw_after"]))])
	var hold := P.play("a1_hold", 1)
	var h: Dictionary = P.line(hold, E.A_HOLD)
	rows.append("| 02S2 | %s 秒首击：28 − 鸢盾格挡 9 = %s 将扣血 | 减 %s，剩 %s |" % [t_of(int(h["t"])), n(int(h["loss"])), n(int(h["cut"])), n(int(h["left"]))])
	var all := P.play("a1_all", 1)
	var first: Dictionary = all["taken"][0]
	rows.append("| 四张同持 | 2.50 秒首击：28 − 格挡 11 = 17，开场盾 %s，守住阵线 %s | 落到身上 %s |" % [n(int(first["shield"])), n(int(first["hold"])), n(int(first["amount"]))])
	return "\n".join(rows)


static func three_table() -> String:
	var rows: PackedStringArray = ["### 无牌 / 持牌未用 / 使用（首战）", "", "| 牌 | 持牌未用的场景 | 与无牌同一场 | 使用的场景 | 与无牌不同 | 使用后变化 |", "|---|---|---|---|---|---|"]
	var cases := {
		F.P2: [{"layout": "apart", "held": [F.P2]}, {"layout": "line", "held": [F.P2]}],
		F.P4: [{"layout": "corner", "held": [F.P4]}, {"layout": "line", "held": [F.P4]}],
		F.S1: [{"layout": "line", "held": [F.S1]}, {"layout": "line", "held": [F.S1], "s1": ["sword", "axe"]}],
		F.S2: [{"layout": "line", "held": [F.S2]}, {"layout": "line", "held": [F.S2], "s2": "kite"}],
	}
	for card in F.LAYOUT_CARDS:
		var pair: Array = cases[card]
		var unused := P.play("a1_line", 1, pair[0])
		var unused0 := P.play("a1_line", 1, {"layout": pair[0]["layout"], "held": []})
		var used := P.play("a1_line", 1, pair[1])
		var used0 := P.play("a1_line", 1, {"layout": pair[1]["layout"], "held": []})
		var change := "我方伤害 %s → %s，受伤 %s → %s" % [n(dealt(used0)), n(dealt(used)), n(taken(used0)), n(taken(used))]
		rows.append("| %s | %s 持牌%s | %s | %s | %s | %s |" % [card, String(pair[0]["layout"]), "（条件不成立）" if F.PASSIVES.has(card) else "（本场未指定）",
			"是" if unused["sig"] == unused0["sig"] else "否", String(pair[1]["layout"]), "是" if used["sig"] != used0["sig"] else "否", change])
	return "\n".join(rows)
