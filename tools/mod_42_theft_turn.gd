## MOD-42 偷取一次提交表（只读，不存档；需 MOD-28 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_42_theft_turn.gd > table.md
## 一：三键八组合，E1 同源、余量 3、持眼力、有洞察、踩点两份：首件、预告、候选数、三手成功率、扣费与余量。
## 二：第二手掷 89 两路。三：旧单（换敌、换批、换余量、眼力、份数、只关预告）。四：一次操作的实际调用与前后账
## （空池、同名异件、失手、重发、关键后选原件、两次读回）。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const T := preload("res://core/run/faith/p07_trial_casework.gd")

const COMBOS := [[], ["theft.eye_choice"], ["theft.mark_preview"], ["steal.case_bonus"], ["theft.eye_choice", "theft.mark_preview"],
	["theft.eye_choice", "steal.case_bonus"], ["theft.mark_preview", "steal.case_bonus"],
	["theft.eye_choice", "theft.mark_preview", "steal.case_bonus"]]


static func _s(sd: int = -1) -> Dictionary:
	return Mod42Turn.fresh(2, true, true, 1, sd)


static func _uid(k: String) -> int:
	return int(k.get_slice("#", 1))


## 实例号 → 物品 id（E1 / E2 / E3 原批次）
static func _name(k: String) -> String:
	var uid := _uid(k)
	for which in P07TheftPoolPractice.LOOT:
		for row in P07TheftPoolPractice.LOOT[which]:
			if int(row[1]) == uid:
				return "%s #%d" % [String(row[0]), uid]
	return k


static func _offer(a: Array) -> String:
	var out: Array[String] = []
	for k in a:
		out.append(_name(String(k)))
	return ", ".join(out) if not out.is_empty() else "—"


static func _hand(s: Dictionary, cfg: Mod42Config) -> Array:
	var r := Mod42Turn.steal(s, cfg, Mod42Turn.quote(s, cfg))
	var st: Dictionary = r["state"]
	if bool(r["ok"]) and bool(r["res"]["hit"]):
		st = Mod42Turn.pick(st, int(r["res"]["hand"]), _uid(String((r["res"]["offer"] as Array)[0])))["state"]
	return [st, r]


static func _off(off: Array) -> String:
	if off.is_empty():
		return "全开"
	var out: Array[String] = []
	for k in off:
		out.append({"theft.eye_choice": "眼力", "theft.mark_preview": "预告", "steal.case_bonus": "踩点"}[k])
	return "关 " + "、".join(out)


## 一步：动作、结果、手、率、掷、扣、余量前后、池版本前后、池剩、已取
static func _step(i: int, what: String, before: Dictionary, r: Dictionary) -> String:
	var st: Dictionary = r["state"]
	var res: Dictionary = r["res"]
	var p0 := Mod39Steal.pool_of(before)
	var p1 := Mod39Steal.pool_of(st)
	var taken: Array = []
	for t in p1["taken"]:
		taken.append(String((t as Dictionary)["key"]))
	return "| %d | %s | %s | %s | %s | %s | %s | %d → %d | %d → %d | %s | %s |" % [i, what, ("失手" if res.has("hit") and not bool(res["hit"]) else "成") if bool(r["ok"]) else "拒 " + String(r["why"]),
		str(res.get("hand", "—")), ("%d%%" % int(res["pct"])) if res.has("pct") else "—", str(res.get("roll", "—")),
		str(res.get("pay", 0)) if not bool(res.get("replay", false)) else "0（重放）", int(before["left"]), int(st["left"]),
		int(p0["ver"]), int(p1["ver"]), _offer(p1["pool"]), _offer(taken)]


func _init() -> void:
	if not Mod42Keys.m28_present():
		print("MOD-28 不在本支（%s）：请在含 #1866 db9e05648 core/run/mod_28/ 的配套副本里运行。" % Mod42Keys.WHY_ABSENT)
		quit(0)
		return
	var out: Array[String] = ["# MOD-42 偷取一次提交（L2-15 原池，E1 同源：种子 %d，余量 3，持眼力、有洞察、踩点两份、暗记一处）" %
		P07TheftPoolPractice.find_seed("E1"), "", "## 一、三键八组合", "",
		"| 组合 | 首手率 | 预告 | 首手候选 | 首件 | 第二手率 | 第三手率 | 每手扣 | 余量 | 已取 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for off in COMBOS:
		var cfg := Mod42Config.without(off)
		var s := _s()
		var q1 := Mod42Turn.quote(s, cfg)
		var a := _hand(s, cfg)
		var r1: Dictionary = a[1]
		var q2 := Mod42Turn.quote(a[0], cfg)
		var b := _hand(a[0], cfg)
		var q3 := Mod42Turn.quote(b[0], cfg)
		var c := _hand(b[0], cfg)
		var pays: Array[String] = []
		for r in [a[1], b[1], c[1]]:
			pays.append(str(int((r as Dictionary)["res"]["pay"])))
		out.append("| %s | %d%% | %s | %s | %s | %d%% | %d%% | %s | %d | %d |" % [_off(off), int(q1["pct"]),
			{"one": "一格", "small": "小件", "big": "大件"}.get(String(q1["mark_tier"]), "没有预告"), _offer(r1["res"]["offer"]),
			_name(String((r1["res"]["offer"] as Array)[0])), int(q2["pct"]), int(q3["pct"]), " / ".join(pays), int(c[0]["left"]),
			(Mod39Steal.pool_of(c[0])["taken"] as Array).size()])
	out.append_array(["", "## 二、第二手掷 89（种子 %d）" % T.seed_for_roll(89), "",
		"| 组合 | 率 | 掷 | 结果 | 候选 | 扣 | 余量 | 本层回执 |", "|---|---|---|---|---|---|---|---|"])
	for off in [[], ["steal.case_bonus"], ["theft.eye_choice"], ["theft.eye_choice", "steal.case_bonus"]]:
		var cfg := Mod42Config.without(off)
		var s: Dictionary = _hand(_s(T.seed_for_roll(89)), cfg)[0]
		var r := Mod42Turn.steal(s, cfg, Mod42Turn.quote(s, cfg))
		out.append("| %s | %d%% | %d | %s | %s | %d | %d | %d |" % [_off(off), int(r["res"]["pct"]), int(r["res"]["roll"]),
			"成" if bool(r["res"]["hit"]) else "失手", _offer(r["res"]["offer"]), int(r["res"]["pay"]), int(r["state"]["left"]),
			(r["state"]["turns"] as Array).size()])
	var on := Mod42Config.from({})
	var s1: Dictionary = _hand(_s(), on)[0]
	var q := Mod42Turn.quote(s1, on)
	out.append_array(["", "## 三、第二手的旧报价（戳 `%s`）" % String(q["stamp"]), "", "| 变化 | 结果 | 扣 | 状态未改 |", "|---|---|---|---|"])
	var other: Dictionary = s1.duplicate(true)
	other["pool"]["batch"] = "s1:R1:m1:E1:loot2"
	var away: Dictionary = Mod42Turn.face(s1, "E2")["state"]
	for row in [["关踩点", s1, Mod42Config.without(["steal.case_bonus"])], ["关眼力", s1, Mod42Config.without(["theft.eye_choice"])],
			["不再持眼力", s1.merged({"eye": false}, true), on], ["余量 3 → 1", s1.merged({"left": 1}, true), on],
			["换 E2 再回 E1", Mod42Turn.face(away, "E1")["state"], on], ["换批", other, on],
			["只关预告", s1, Mod42Config.without(["theft.mark_preview"])], ["不变", s1, on]]:
		var r := Mod42Turn.steal(row[1], row[2], q)
		out.append("| %s | %s | %d | %s |" % [row[0], "成（掷 %d）" % int(r["res"]["roll"]) if bool(r["ok"]) else "拒 " + String(r["why"]),
			int(r["res"].get("pay", 0)), "是" if r["state"] == row[1] else "否（%d → %d）" % [int(s1["left"]), int(r["state"]["left"])]])
	out.append_array(["", "## 四、一次操作的实际调用与前后账（掷 89 种子，全开）", "",
		"实际调用：`Mod42Turn.steal` → 核戳 → `Mod39Steal.send` → `P07TheftPoolHand.request` 一次；选物 `Mod42Turn.pick` → `Mod28TheftRules.pick` → `P07TheftPoolHand.pick`。", "",
		"| 步 | 动作 | 结果 | 手 | 率 | 掷 | 扣 | 余量 | 池版本 | 池剩 | 已取 |", "|---|---|---|---|---|---|---|---|---|---|---|"])
	var i := 0
	var cur := _s(T.seed_for_roll(89))
	var rr := Mod42Turn.steal(cur, on, Mod42Turn.quote(cur, on))
	i += 1
	out.append(_step(i, "首手确认", cur, rr))
	var k := String((rr["res"]["offer"] as Array)[0])
	var given: Array = []
	for o in rr["res"]["offer"]:
		given.append(_uid(String(o)))
	var twin := 12 if 11 in given else 11
	var t := Mod42Turn.pick(rr["state"], 1, twin)
	i += 1
	out.append(_step(i, "候选 %s，选未给的短剑 #%d" % [_offer(rr["res"]["offer"]), twin], rr["state"], t))
	var p := Mod42Turn.pick(rr["state"], 1, _uid(k))
	i += 1
	out.append(_step(i, "选首件 #%d" % _uid(k), rr["state"], p))
	cur = p["state"]
	var qb := Mod42Turn.quote(cur, on)
	rr = Mod42Turn.steal(cur, on, qb)
	i += 1
	out.append(_step(i, "第二手确认（两件候选）", cur, rr))
	var off_all := Mod42Config.without(Mod42Keys.ORDER)
	var again := Mod42Turn.steal(rr["state"], off_all, qb)
	i += 1
	out.append(_step(i, "三键全关后同号重发", rr["state"], again))
	var k2 := String((rr["res"]["offer"] as Array)[1])
	p = Mod42Turn.pick(rr["state"], 2, _uid(k2))
	i += 1
	out.append(_step(i, "关键后选原第二件", rr["state"], p))
	var back := Mod42Run.round_trip(p["state"], on)
	back = Mod42Run.round_trip(back[0], back[1])
	i += 1
	out.append(_step(i, "两次读回（池差异：%s）" % ("无" if Mod42Turn.facts(back[0]) == Mod42Turn.facts(p["state"]) else "有"), p["state"],
		{"ok": true, "why": "", "state": back[0], "res": {}}))
	var re := Mod42Turn.resend(back[0])
	i += 1
	out.append(_step(i, "读回后原样重发", back[0], re))
	var off_case := Mod42Config.without(["steal.case_bonus"])
	var m0: Dictionary = _hand(_s(T.seed_for_roll(89)), off_case)[0]
	var m := Mod42Turn.steal(m0, off_case, Mod42Turn.quote(m0, off_case))
	i += 1
	out.append(_step(i, "另一份：关踩点第二手", m0, m))
	i += 1
	out.append(_step(i, "失手后选物", m["state"], Mod42Turn.pick(m["state"], 2, _uid(k2))))
	var e := Mod42Turn.fresh(2, true, true, 1, -1, [])
	i += 1
	out.append(_step(i, "空池确认", e, Mod42Turn.steal(e, on)))
	print("\n".join(out))
	quit(0)
