## P07-L2-09 Marcus's phalera practice (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_marcus_formation.gd -- --table
##                                                                                         <- the tables (markdown) on stdout
## Samples: [P07MarcusFormationPractice] (Marcus as the data has him, real items around the phalera, a borrowed foe).
## Exit 0 = the tables were written.
extends CliTool

const F := preload("res://core/run/faith/p07_marcus_formation.gd")
const E := preload("res://core/run/faith/p07_marcus_formation_effect.gd")
const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")
const K := preload("res://core/run/faith/p07_marcus_formation_cards.gd")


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
	out.append(order_table())
	out.append(order_lines())
	out.append(trips_table())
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
	return P.dealt(out, upto)


static func taken(out: Dictionary) -> int:
	return P.taken_total(out)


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
	var rows: PackedStringArray = ["### 八个 ID：无牌 / 持牌未用 / 使用（首战）", "",
		"| 牌 | 持牌未用的场景 | 与无牌同一场 | 使用的场景 | 与无牌不同 | 使用后变化（无牌 → 使用） |", "|---|---|---|---|---|---|"]
	for card in F.CARDS:
		var r := P.three_way(card)
		var change := "我方伤害 %s → %s，受伤 %s → %s，剩余耐力 %s → %s，返还 %s" % [n(int(r["dealt"][0])), n(int(r["dealt"][1])),
			n(int(r["taken"][0])), n(int(r["taken"][1])), n(int(r["stamina"][0])), n(int(r["stamina"][1])), n(int(r["got"]))]
		rows.append("| %s | %s 持牌%s | %s | %s | %s | %s |" % [card, String(r["held_layout"]), "（条件不成立）" if F.PASSIVES.has(card) else "（本场未指定）",
			"是" if bool(r["held_same"]) else "否", String(r["used_layout"]), "是" if bool(r["used_differs"]) else "否", change])
	var ids := P.eight_ids()
	rows.append("")
	rows.append("应测 %d 个：%s；实测 %d 个；差集：%s" % [(ids["expected"] as Array).size(), ", ".join(ids["expected"]), (ids["tested"] as Array).size(),
		"空" if (ids["diff"] as Array).is_empty() else ", ".join(ids["diff"])])
	return "\n".join(rows)


## A2: each order scene, fight 1 and fight 5: what was due and what came back, and what really changed against the same
## fight with no card
const ORDER_NOTES := {
	"a2_pair": "02P1，line 真实物品",
	"a2_pair_wait": "02P1，短剑借用冷却 2 秒（同件连打只等待）",
	"a2_pair_full": "02P1，满耐（构造：两件每次只花 0.4）",
	"a2_swap": "02P3，line 真实物品",
	"a2_swap_same": "02P3，短剑借用冷却 2 秒（连续同件不返）",
	"a2_short": "02P1 + 02P3，缺耐（构造：耐力 12，不回复）",
	"a2_stagger": "02S3 手斧延后 0.5 秒",
	"a2_stagger_late": "02S3 短剑延后 1 秒",
	"a2_relay": "02S4 手斧 → 短剑",
	"a2_relay_miss": "02S4 短剑 → 手斧（手斧先到，落空）",
	"a2_relay_aab": "02S3 短剑延后 1 秒 + 02S4 手斧 → 短剑（A→A→B）",
	"a2_relay_flip": "02S3 手斧延后 0.5 秒 + 02S4 短剑 → 手斧（错开换序）",
	"a2_twin": "02P1 + 02P3 + 02S4，两把短剑同时就绪",
	"a2_extra": "02P1 + 02P3 + 02S4，0.5 秒短剑追加（替身）",
	"a2_counter": "02P1 + 02P3，手斧受击反击（替身）",
	"a2_cancel": "02P1 + 02S1 + 02S4，对手挡掉第一击（替身）",
	"a2_gear": "02S1 + 02S3 + 02S4 选好后取下手斧",
	"a2_edges": "02P2 + 02P4，对手 2.45 / 2.5 秒两件（5 秒、6 秒边界）",
}


static func order_table() -> String:
	var rows: PackedStringArray = ["### A2 逐项：返还（应返 / 实返）与有效变化（持牌 / 同场无牌）", "",
		"| 场景 | 内容 | 场次 | 应返 | 实返 | 自主出手 | 缺耐错过 | 剩余耐力 | 12 秒我方伤害 | 我方受伤 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for s in P.A2_SCENES:
		for fight in P.FIGHT_ORDER:
			var r := P.effect_of(s, fight)
			rows.append("| %s | %s | 第 %d 战 | %s | %s | %d / %d | %d / %d | %s / %s | %s / %s | %s / %s |" % [s, String(ORDER_NOTES.get(s, "")), fight,
				n(int(r["want"])), n(int(r["got"])), int(r["fires"][0]), int(r["fires"][1]), int(r["skipped"][0]), int(r["skipped"][1]),
				n(int(r["stamina"][0])), n(int(r["stamina"][1])), n(int(r["dealt"][0])), n(int(r["dealt"][1])), n(int(r["taken"][0])), n(int(r["taken"][1]))])
	return "\n".join(rows)


## A2: the cards' own lines in each order scene at fight 1 (what the effect said, with times)
static func order_lines() -> String:
	var rows: PackedStringArray = ["### A2 逐项：牌的记录（首战）", "", "| 场景 | 秒 | 记录 |", "|---|---|---|"]
	for s in P.A2_SCENES:
		var out := P.play(s, 1)
		var names := {}
		for k in out["keys"]:
			names[int(out["keys"][k])] = String(k)
		for l in out["lines"]:
			var act := String(l["act"])
			if act in [E.A_OPEN, E.A_END, E.A_COVER, E.A_SHIELD_UP, E.A_GUARD_ON]:
				continue
			rows.append("| %s | %s | %s |" % [s, t_of(int(l["t"])), line_text(l, names)])
	return "\n".join(rows)


static func line_text(l: Dictionary, names: Dictionary) -> String:
	var who := String(names.get(int(l.get("uid", 0)), ""))
	match String(l["act"]):
		E.A_PAIR:
			return "02P1 %s + %s 成对（第 %d 对）：应返 %s，实返 %s" % [names.get(int(l["with"]), "?"), who, int(l["n"]), n(int(l["want"])), n(int(l["got"]))]
		E.A_SWAP_NOTE:
			return "02P3 %s 付 %s：只登记" % [who, n(int(l["paid"]))]
		E.A_SWAP:
			return "02P3 %s → %s 付 %s（第 %d 次）：应返 %s，实返 %s" % [names.get(int(l["from"]), "?"), who, n(int(l["paid"])), int(l["n"]), n(int(l["want"])), n(int(l["got"]))]
		E.A_STAGGER:
			return "02S3 %s 首次出手 %s → %s 秒" % [who, t_of(int(l["from"])), t_of(int(l["to"]))]
		E.A_STAGGER_BACK:
			return "02S3 %s 首次自主实付 %s：应返 %s，实返 %s" % [who, n(int(l["paid"])), n(int(l["want"])), n(int(l["got"]))]
		E.A_RELAY:
			return "02S4 %s → %s 依序：第二击 +%s（%s → %s）" % [names.get(int(l["first"]), "?"), who, n(int(l["add"])), n(int(l["raw_before"])), n(int(l["raw_after"]))]
		E.A_RELAY_MISS:
			var seen: PackedStringArray = []
			for u in l["seen"]:
				seen.append(String(names.get(int(u), "?")))
			return "02S4 前两次自主命中 %s，与所选不符，落空" % " → ".join(seen)
		E.A_STEP:
			return "02S1 %s 首次自主命中 +%s" % [who, n(int(l["add"]))]
		E.A_UNDO:
			return "%s 这一击被挡掉，加成收回（齐步 %s）" % [who, n(int(l["step"]))]
		E.A_CLOSED:
			return "%s 关闭：%s" % [String(l["card"]), String(l["why"])]
		E.A_GUARD_OFF:
			return "02P2 格挡 +2 在 %s 秒撤下" % t_of(int(l["at"]))
		E.A_SHIELD:
			return "02P2 开场盾吸收 %s，剩 %s" % [n(int(l["take"])), n(int(l["left"]))]
		E.A_HOLD:
			return "02S2 减 %s，剩 %s" % [n(int(l["cut"])), n(int(l["left"]))]
	return String(l["act"])


## The five slots and the two sample trips
static func trips_table() -> String:
	var rows: PackedStringArray = ["### 五个正常质变位，两趟覆盖八张", "", "| 趟 | 6 级 | 12 级 | 18 级 | 24 级 | 30 级 |", "|---|---|---|---|---|---|"]
	for key in K.TRIP_ORDER_KEYS:
		var cells: PackedStringArray = []
		for p in K.trip(key):
			cells.append(String(p["card"]) if String(p["card"]) != K.GENERIC else "通用")
		rows.append("| %s | %s |" % [key, " | ".join(cells)])
	return "\n".join(rows)
