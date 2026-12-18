## MOD-44 脱身失败到求饶结账表（只读，不存档；需 MOD-26 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_44_escape_ransom.gd > table.md
## 一：轻装一格有探头 85%，掷 84 / 85 两路。二：一趟实走的逐步账（阶段、余次、钱、战斗数、求饶账、成交号）。
## 三：三键八组合实走（钱包 30、余次 2、只交 A）。四：构造对照（100 / 40 / 1 / 只交 A）与零次抵物。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_escape_odds_practice.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")

const NAMES := {"encounter.chaos_escape": "趁乱", "ransom.neg": "谈判", "ransom.haggle": "讨价"}


static func _light() -> String:
	var best := ""
	for k in P.loot_keys():
		var r := P.loot_row(String(k))
		if int(r["cells"]) == 1 and (best == "" or int(r["weight"]) < int(P.loot_row(best)["weight"])):
			best = String(k)
	return best


static func _ready(roll: int) -> Dictionary:
	var st := Mod44Flow.open(Mod44Flow.seed_for(roll))
	var p: P07EscapeOddsPractice = st["p"]
	p.face()
	p.pay_probe(1)
	p.steal(_light())
	p.take()
	return st


static func _off(off: Array) -> String:
	if off.is_empty():
		return "全开"
	var out: Array[String] = []
	for k in off:
		out.append(NAMES[k])
	return "关 " + "、".join(out)


static func _row(i: int, what: String, r: Variant, st: Dictionary) -> String:
	var f := Mod44Flow.facts(st)
	var res := "—"
	if r is Dictionary:
		res = "成" if bool((r as Dictionary).get("ok", false)) else "拒 " + String((r as Dictionary).get("why", ""))
		if bool(((r as Dictionary).get("res", {}) as Dictionary).get("replay", false)):
			res = "重放"
	var books: Array[String] = []
	for k in f["books"]:
		books.append("遭遇 %s → 求饶 %d（余次 %d、钱 %d）" % [k, int(f["books"][k]["no"]), int(f["books"][k]["left"]), int(f["books"][k]["coins"])])
	return "| %d | %s | %s | %s | %d | %d | %d | %s | %s |" % [i, what, res, String(f["stage"]), int(f["left"]), int(f["coins"]), int(f["fights"]),
		"; ".join(books) if not books.is_empty() else "—", ", ".join(PackedStringArray(f["deals"])) if not (f["deals"] as Array).is_empty() else "—"]


func _init() -> void:
	if not Mod44Keys.m26_present():
		print("MOD-26 不在本支（%s）：请在含 #1858 2286f891e core/run/mod_26/ 的配套副本里运行。" % Mod44Keys.WHY_ABSENT)
		quit(0)
		return
	var on := Mod44Config.from({})
	var out: Array[String] = ["# MOD-44 脱身失败到求饶结账（L2-16 一个演练；原价 %d，钱包 %d，随机应变 %d；偷 %s 一格，探头 1 点）" % [P.PRICE, P.COINS, P.WITS, P.loot_row(_light())["id"]],
		"", "## 一、84 / 85", "", "| 掷 | 种子 | 率 | 去向 | 判负 | 求饶账 | 战斗数 | 余次（偷后 → 试后） |", "|---|---|---|---|---|---|---|---|"]
	for roll in [84, 85]:
		var st := _ready(roll)
		var p: P07EscapeOddsPractice = st["p"]
		var l0 := p.left
		var r := Mod44Flow.escape(st, on, Mod44Flow.escape_look(st, on))
		var lo := Mod44Flow.lose(st)
		out.append("| %d | %d | %d%% | %s | %s | %d | %d | %d → %d |" % [roll, Mod44Flow.seed_for(roll), int(r["res"]["pct"]), "离开" if bool(r["res"]["ok"]) else "开战",
			"成" if bool(lo["ok"]) else "拒 " + String(lo["why"]), (st["books"] as Dictionary).size(), (st["fights"] as Dictionary).size(), l0, p.left])
	out.append_array(["", "## 二、一趟实走（掷 85，全开，持两牌，托盘只放 A）", "",
		"| 步 | 动作 | 结果 | 阶段 | 余次 | 钱 | 战斗数 | 求饶账 | 成交号 |", "|---|---|---|---|---|---|---|---|---|"])
	var s := Mod44Flow.open(Mod44Flow.seed_for(85))
	var ps: P07EscapeOddsPractice = s["p"]
	var i := 1
	out.append(_row(i, "面对敌人", ps.face(), s))
	i += 1
	out.append(_row(i, "付探头 1 点", ps.pay_probe(1), s))
	i += 1
	out.append(_row(i, "偷一格", ps.steal(_light()), s))
	i += 1
	out.append(_row(i, "未选完就判负", Mod44Flow.lose(s), s))
	i += 1
	out.append(_row(i, "整理回页", ps.take(), s))
	var tk := Mod44Flow.escape_look(s, on)
	i += 1
	out.append(_row(i, "趁乱试算（%d%%）" % int(tk["pct"]), {"ok": String(tk["why"]) == "", "why": String(tk["why"])}, s))
	i += 1
	out.append(_row(i, "提交凭据（掷 %d）" % int(P07EscapeOddsTry.roll_of(ps.try_state, 1)), Mod44Flow.escape(s, on, tk), s))
	i += 1
	out.append(_row(i, "同一凭据重发", Mod44Flow.escape(s, on, tk), s))
	i += 1
	out.append(_row(i, "判负", Mod44Flow.lose(s), s))
	i += 1
	out.append(_row(i, "再判负", Mod44Flow.lose(s), s))
	i += 1
	out.append(_row(i, "结清", Mod44Flow.settle(s, on), s))
	i += 1
	out.append(_row(i, "再结清", Mod44Flow.settle(s, on), s))
	ps.cards = {"neg": true, "haggle": true}
	ps.put("t40")
	ps.haggle_on = true
	var lk := Mod44Flow.look(s, on)
	i += 1
	out.append(_row(i, "持两牌、放 A、开讨价，报价付 %d、扣次 %d" % [int(lk["coins"]), int(lk["use"])], {"ok": true}, s))
	var g := Mod44Run.round_trip(s, on)
	g = Mod44Run.round_trip(g[0], g[1])
	s = g[0]
	ps = s["p"]
	i += 1
	out.append(_row(i, "存读两次", {"ok": true}, s))
	i += 1
	out.append(_row(i, "按报价成交", Mod44Flow.deal(s, on, lk), s))
	i += 1
	out.append(_row(i, "同一报价重发", Mod44Flow.deal(s, on, lk), s))
	g = Mod44Run.round_trip(s, on)
	g = Mod44Run.round_trip(g[0], g[1])
	s = g[0]
	ps = s["p"]
	i += 1
	out.append(_row(i, "存读两次", {"ok": true}, s))
	i += 1
	out.append(_row(i, "换敌", ps.face(), s))
	i += 1
	out.append(_row(i, "拿旧报价再成交", Mod44Flow.deal(s, on, lk), s))
	i += 1
	out.append(_row(i, "拿旧凭据再试", Mod44Flow.escape(s, on, tk), s))
	i += 1
	out.append(_row(i, "新遭遇判负", Mod44Flow.lose(s), s))
	out.append_array(["", "## 三、三键八组合实走（钱包 30、余次 2、持两牌、只交 A、开讨价）", "",
		"| 组合 | 开战起因 | 报价 付 / 扣次 | 结果 | 钱 | 余次 | A | 乙 | 成交号 | 战斗数 |", "|---|---|---|---|---|---|---|---|---|---|"])
	for off in [[], ["encounter.chaos_escape"], ["ransom.neg"], ["ransom.haggle"], ["encounter.chaos_escape", "ransom.neg"],
			["encounter.chaos_escape", "ransom.haggle"], ["ransom.neg", "ransom.haggle"], ["encounter.chaos_escape", "ransom.neg", "ransom.haggle"]]:
		var cfg := Mod44Config.without(off)
		var st := _ready(85)
		var p: P07EscapeOddsPractice = st["p"]
		if "encounter.chaos_escape" in off:
			Mod44Flow.miss(st)
		else:
			Mod44Flow.escape(st, cfg, Mod44Flow.escape_look(st, cfg))
		Mod44Flow.lose(st)
		p.cards = {"neg": true, "haggle": true}
		p.put("t40")
		p.haggle_on = true
		var c0 := p.coins
		var l0 := p.left
		var l := Mod44Flow.look(st, cfg)
		var d := Mod44Flow.deal(st, cfg, l)
		var rc: Dictionary = d.get("receipt", {})
		var fates: Dictionary = rc.get("fates", {})
		out.append("| %s | %s | %d / %d | %s | %d → %d | %d → %d | %s | %s | %s | %d |" % [_off(off), String(st["fights"]["1"]), int(l["coins"]), int(l["use"]),
			"成" if bool(d["ok"]) else "拒 " + String(d["why"]), c0, p.coins, l0, p.left, {"given": "交出", "kept": "保留"}.get(String(fates.get("t40", "")), "保留"),
			{"given": "交出", "kept": "保留"}.get(String(fates.get("t70", "")), "保留"), String(rc.get("req", "—")), (st["fights"] as Dictionary).size()])
	out.append_array(["", "## 四、构造对照（原价 100、钱包 40、余次 1、只交 A，持两牌、开讨价）", "", "| 组合 | 结果 | 付 | 扣次 | 余次 |", "|---|---|---|---|---|"])
	var q := {"req": "k1", "price": 100, "tray": [P.tray_row("t40")], "cards": {"neg": true, "haggle": true}, "haggle_on": true}
	for off in [[], ["ransom.haggle"], ["ransom.neg"], ["ransom.neg", "ransom.haggle"]]:
		var o := Mod37Tray.deal(M.fresh(1, 40), Mod44Config.without(off).tray, q)
		out.append("| %s | %s | %s | %s | %s |" % [_off(off), "成" if bool(o["ok"]) else "拒 " + String(o["why"]),
			str(int(o["res"]["coins"])) if bool(o["ok"]) else "—", str(int(o["res"]["use"])) if bool(o["ok"]) else "—", str(int(o["state"]["left"]))])
	var z := Mod37Tray.deal(M.fresh(0, 0), on.tray, {"req": "k2", "price": 100, "tray": [P.tray_row("t40"), P.tray_row("t70")], "cards": {}, "haggle_on": false})
	out.append("| 零次、钱包 0、交 A + 乙 | %s | %d | %d | %d |" % ["成" if bool(z["ok"]) else "拒", int(z["res"]["coins"]), int(z["res"]["use"]), int(z["state"]["left"])])
	print("\n".join(out))
	quit(0)
