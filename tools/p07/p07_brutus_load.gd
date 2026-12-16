## P07-L2-10 Brutus's load practice (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_brutus_load.gd -- --table
##                                                                                <- the tables (markdown) on stdout
## Samples: [P07BrutusLoadPractice] (Brutus's real capacity 64 and the card's constructed 100, real goods with their
## real settled weights, the game's own load levels, a sample map with two constructed long roads and a portal).
## Exit 0 = the tables were written.
extends CliTool

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const K := preload("res://core/run/faith/p07_brutus_load_cards.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")

const ROAD: Array = ["03P1", "03P2", "03S1", "03S2"]
const VARIANT_TEXT := {"none": "无牌", "hold": "持牌不用", "use": "持牌使用"}
const ROUTE_TEXT := {"carry": "扛着走（丢下铁钉桶，155）", "light": "轻装绕行（卸到 28，回起点再扛 155）"}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		print(table())
		finish(0)
		return
	print("usage: --table")
	finish(1)


static func table() -> String:
	var out: PackedStringArray = []
	out.append(goods_table())
	out.append(tier_table())
	out.append(load_table())
	out.append(bill_table())
	out.append(route_table())
	out.append(step_table("light", "use"))
	out.append(step_table("carry", "use"))
	out.append(edge_table())
	return "\n\n".join(out)


## 03P2's word for a bill: cashed, nothing stored, or why it waits
static func p2_text(why: String) -> String:
	return "兑现" if why == R.P_OK else ("-" if why == R.P_NONE else why)


static func count_text(why: String) -> String:
	return "计入" if why == R.C_OK else why


static func goods_table() -> String:
	var rows: PackedStringArray = ["### 货物（真实物品、结算原重）", "", "| 键 | 物品 | 重 | 格 | 战斗件 |", "|---|---|---:|---:|---|"]
	for k in M.all_goods():
		var g := M.good(k)
		rows.append("| %s | %s（`%s`） | %d | %d | %s |" % [k, g["name"], g["id"], int(g["weight"]), int(g["cells"]),
			"是" if bool(g["fight"]) else "-"])
	rows.append("")
	rows.append("合计 %d；布鲁图斯负重上限 %d（角色数据，未计科技）。" % [M.weight_of(M.all_goods()), M.brutus_cap()])
	return "\n".join(rows)


static func tier_table() -> String:
	var rows: PackedStringArray = ["### 03P1 以身护货（整数比较，不按显示百分比）", "",
		"| 上限 | 负重 | 显示 | 档 | 开场盾 |", "|---:|---:|---:|---:|---:|"]
	for pair in [[100, [49, 50, 79, 80, 99, 100, 130]], [64, [31, 32, 51, 52, 63, 64, 155]]]:
		var cap := int(pair[0])
		for w in pair[1]:
			rows.append("| %d | %d | %d%% | %d | %d |" % [cap, int(w), roundi(float(w) * 100.0 / float(cap)),
				R.tier_of(int(w), cap), R.shield_of(int(w), cap)])
	return "\n".join(rows)


static func load_table() -> String:
	var rows: PackedStringArray = ["### 负重档与移动（上限 64；附加耗时按实局标准负重规则，硬上限为样本）", "",
		"| 负重 | 实局档 | 走一步倍数 | 低于半载 | 03P1 盾 | 过硬上限 %d |" % R.hard_cap(64), "|---:|---|---:|---|---:|---|"]
	var r := R.rules()
	for w in [28, 31, 32, 52, 64, 77, 103, 140, 141, 155, 160, 161, 167]:
		var lv := R.level_of(w, 64)
		rows.append("| %d | %s | %d | %s | %d | %s |" % [w, r.name_of(lv) if r != null else str(lv), R.travel_mult(w, 64),
			"是" if R.half_light(w, 64) else "-", R.shield_of(w, 64), "是" if R.over_hard(w, 64) else "-"])
	return "\n".join(rows)


static func _bill_row(label: String, m: Dictionary) -> String:
	var full := {"kind": "step", "base": 1, "weight": 28, "cap": 64, "gold": 10, "held": ROAD, "stored": 0, "cashed": 0}
	full.merge(m, true)
	var b := R.bill(full)
	var why := String(b["why"]) if String(b["why"]) != "" else "-"
	return "| %s | %s | %d | %d | %d | %s | %d | %d | %s |" % [label, String(full["kind"]), int(full["base"]),
		int(full["weight"]), int(b["old"]), why, int(b["time"]), int(b["fee"]), p2_text(String(b["p2"]["why"]))]


static func bill_table() -> String:
	var rows: PackedStringArray = ["### 单步账单（先验硬上限，再看牌；拒绝时不扣钱、不走时间）", "",
		"| 情形 | 方式 | 基础 | 负重 | 原耗时 | 拒绝 | 实耗 | 加付金 | 存次 |", "|---|---|---:|---:|---:|---|---:|---:|---|"]
	rows.append(_bill_row("03S1 长路超重", {"base": 2, "weight": 155, "s1": true}))
	rows.append(_bill_row("03S1 短路超重", {"weight": 155, "s1": true}))
	rows.append(_bill_row("03S1 未到加时档", {"weight": 140, "s1": true}))
	rows.append(_bill_row("03S1 没钱", {"weight": 155, "s1": true, "gold": 0}))
	rows.append(_bill_row("03S1 传送", {"weight": 155, "s1": true, "kind": "teleport"}))
	rows.append(_bill_row("过硬上限再要 03S1", {"base": 2, "weight": 165, "s1": true}))
	rows.append(_bill_row("03S2 长路轻装", {"base": 2, "s2": true}))
	rows.append(_bill_row("03S2 短路（已是 1）", {"s2": true}))
	rows.append(_bill_row("03S2 恰好半载 32", {"base": 2, "weight": 32, "s2": true}))
	rows.append(_bill_row("03S2 只有 2 金", {"base": 2, "s2": true, "gold": 2}))
	rows.append(_bill_row("存 1 次 + 03S2 同步", {"base": 2, "s2": true, "stored": 1}))
	rows.append(_bill_row("存 1 次 长路", {"base": 2, "stored": 1}))
	rows.append(_bill_row("存 1 次 短路", {"stored": 1}))
	rows.append(_bill_row("存 1 次 本章已兑 3", {"stored": 1, "cashed": 3}))
	rows.append(_bill_row("存 1 次 半载以上", {"weight": 40, "stored": 1}))
	rows.append(_bill_row("存 1 次 传送", {"stored": 1, "kind": "teleport"}))
	return "\n".join(rows)


static func route_table() -> String:
	var rows: PackedStringArray = ["### 两条路线（同一组货，上限 64，样本钱袋 10 金）", "",
		"| 路线 | 牌 | 实耗时间 | 无牌原耗 | 付金 | 步数 | 战斗（点·负重·开场盾） | 用牌 | 最重 / 硬上限 |",
		"|---|---|---:|---:|---:|---:|---|---|---|"]
	for route in P.ROUTE_KEYS:
		for v in P.VARIANTS:
			var r := P.run_route(route, v).result()
			var fights: PackedStringArray = []
			for f in r["fights"]:
				fights.append("%d·%d·%d" % [int(f[0]), int(f[1]), int(f[2])])
			var uses: PackedStringArray = []
			for c in ["03P2", "03S1", "03S2"]:
				if (r["uses"] as Dictionary).has(c):
					uses.append("%s×%d" % [c, int(r["uses"][c])])
			rows.append("| %s | %s | %d | %d | %d | %d | %s | %s | %d / %d |" % [ROUTE_TEXT[route], VARIANT_TEXT[v],
				int(r["time"]), int(r["old"]), int(r["fee"]), int(r["moves"]), "，".join(fights),
				"、".join(uses) if not uses.is_empty() else "-", int(r["peak"]), int(r["hard"])])
	return "\n".join(rows)


static func step_table(route: String, variant: String) -> String:
	var p := P.run_route(route, variant)
	var rows: PackedStringArray = ["### 逐步：%s · %s" % [ROUTE_TEXT[route], VARIANT_TEXT[variant]], "",
		"| 时刻 | 动作 | 负重 | 原耗 | 实耗 | 付金 | 存次 | 计数 | 存着 |", "|---:|---|---:|---:|---:|---:|---|---|---:|"]
	for row in p.record["log"]:
		match String(row["act"]):
			"drop", "pick":
				rows.append("| %d | %s %s @%d | %d | | | | | | |" % [int(row["t"]), "放下" if String(row["act"]) == "drop" else "拾起",
					String(row["key"]), int(row["at"]), int(row["weight"])])
			"step":
				rows.append("| %d | %d → %d（%s） | | %d | %d | %d | %s | %s | %d |" % [int(row["t"]), int(row["from"]),
					int(row["to"]), String(row["kind"]), int(row["old"]), int(row["time"]), int(row["fee"]),
					p2_text(String(row["p2"])), count_text(String(row["count"])), int(row["stored"])])
			"fight":
				rows.append("| %d | 战斗 @%d | %d | | | | | | 盾 %d |" % [int(row["t"]), int(row["node"]), int(row["weight"]),
					int(row["shield"])])
	return "\n".join(rows)


static func edge_table() -> String:
	var rows: PackedStringArray = ["### 原地、传送、折返、读回、跨章", "", "| 情形 | 结果 |", "|---|---|"]
	var light: Array[String] = ["log", "copper", "ore", "steel", "hide"]
	var p := P.open(ROAD, {"carry": light})
	for id in [4, 5, 9]:
		p.step_to(id)
	rows.append("| 轻装首次步行到 4、5、9 | 存 %d 次，计数 %d |" % [int(p.p2()["stored"]), int(p.p2()["count"])])
	var keep := p.p2().duplicate(true)
	p.wait(2)
	rows.append("| 原地等 2 | 时间 +2，存次与计数%s |" % ("不变" if p.p2() == keep else "变了"))
	var saved := JSON.stringify(p.to_dict())
	var tp := p.step_to(3)
	rows.append("| 传送 9 → 3 | %s，存次 %s，计数 %s，仍存 %d |" % [String(tp["kind"]), p2_text(String(tp["p2"]["why"])),
		count_text(String(tp["counted"])), int(p.p2()["stored"])])
	var back := P.restore(JSON.parse_string(saved))
	var bb := back.step_to(5)
	rows.append("| 读回（传送前）后折返 9 → 5 | 实耗 %d（%s），计数 %s，本章已兑 %d |" % [int(bb["time"]), p2_text(String(bb["p2"]["why"])),
		count_text(String(bb["counted"])), back.cashed()])
	var q := P.open(ROAD, {"carry": light})
	for id in [4, 5, 9]:
		q.step_to(id)
	q.drop("hide")
	q.next_chapter()
	var c2 := q.step_to(1)
	rows.append("| 存着进下一章 | 第 2 章首步实耗 %d（%s），计数 %s，留在上一章地上：%s |" % [int(c2["time"]), p2_text(String(c2["p2"]["why"])),
		count_text(String(c2["counted"])),
		"、".join(PackedStringArray(q.record["left"]))])
	return "\n".join(rows)
