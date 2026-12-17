## MOD-50 一手取物一次入账表（只读，不存档；需账本、MOD-31、MOD-28 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_50_theft_ledger.gd > table.md
## 一：E1 余 3、持眼力、有洞察、两份踩点（经 Mod31Ledger 选得），踩点开 / 关两路逐手：池、候选、背包、账本、随机状态。
## 二：开关与边界（关预告、关供选、关眼力、旧价、同号、选物中、跨敌、零余量、空池、写失败、两次读回）。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_casework.gd")


static func _uid(k: String) -> int:
	return int(k.get_slice("#", 1))


static func _short(a: Array) -> String:
	var out: Array[String] = []
	for k in a:
		out.append("#%d" % _uid(String(k)))
	return ",".join(out) if not out.is_empty() else "—"


static func _row(tag: String, s: Dictionary, res: Dictionary) -> String:
	var f := Mod50Flow.facts(s)
	var bag: Array[String] = []
	for b in f["bag"]:
		bag.append("%s/%d/#%d" % [String(b[0]), int(b[1]), int(b[2])])
	var rnd := "seed %d · hand %d" % [int(s["theft"]["seed"]), int(Mod39Steal.pool_of(s["theft"])["hand"])]
	return "| %s | %s | %s | %s | %s | %d/%d · 支出 %d | %s · 版本 %d | %s |" % [tag, _short(f["pool"]["pool"]),
		_short(res.get("offer", [])), ",".join(bag) if not bag.is_empty() else "—",
		"%s%% 掷 %s 付 %s" % [str(res.get("pct", "—")), str(res.get("roll", "—")), str(res.get("pay", "—"))],
		int(f["left"]), int(f["cap"]), int(f["spent"]), String(f["stage"]), int(f["ver"]), rnd]


func _init() -> void:
	if not Mod50Keys.present():
		print("配套不在（%s）：本表在配套副本里出" % Mod50Keys.WHY_ABSENT)
		quit(0)
		return
	var sd := T.seed_for_roll(89)
	print("# MOD-50 一手取物一次入账\n")
	print("## 一 · E1 余 3 两手（种子 %d，第二手掷 89）\n" % sd)
	for off in [[], ["steal.case_bonus"]]:
		var cfg := Mod50Config.without(off)
		print("### 踩点%s\n" % ("开" if off.is_empty() else "关"))
		print("| 步 | 池 | 候选 | 背包 | 判定 | 账本余 / 上限 | 阶段 | 随机状态 |")
		print("|---|---|---|---|---|---|---|---|")
		var o := Mod50Flow.open("slot1", "trip1", cfg, ["case_mark", "case_mark"], true, true, 1, sd)
		var s: Dictionary = o["state"]
		print(_row("开局（两份踩点）", s, {}))
		var r := Mod50Flow.steal(s, cfg, Mod50Flow.quote(s, cfg))
		print(_row("首手", r["state"], r["res"]))
		var p := Mod50Flow.pick(r["state"], 1, _uid(String((r["res"]["offer"] as Array)[0])))
		print(_row("选一件", p["state"], {}))
		var b := Mod50Flow.tidied(p["state"])
		print(_row("整理完", b["state"], {}))
		var r2 := Mod50Flow.steal(b["state"], cfg, Mod50Flow.quote(b["state"], cfg))
		print(_row("第二手", r2["state"], r2["res"]))
		if bool(r2["res"]["hit"]):
			var p2 := Mod50Flow.pick(r2["state"], 2, _uid(String((r2["res"]["offer"] as Array)[0])))
			print(_row("选一件", p2["state"], {}))
		else:
			var fight := Mod50Flow.act(r2["state"], "fight", "fight1")
			print(_row("强制战斗", fight["state"], {}))
		print("")
	print("## 二 · 开关与边界\n")
	print("| 情形 | 结果 | 付 | 账本余 | 两边是否原样 |")
	print("|---|---|---|---|---|")
	var all := Mod50Config.from({})
	var s0 := Mod50Flow.open("slot1", "trip1", all, ["case_mark", "case_mark"], true, true, 1, sd)["state"] as Dictionary
	var base := Mod50Flow.steal(s0, all)
	for off in [["theft.mark_preview"], ["card.case_mark"]]:
		var c := Mod50Config.without(off)
		var so := Mod50Flow.open("slot1", "trip1", c, ["case_mark", "case_mark"], true, true, 1, sd)["state"] as Dictionary
		var ro := Mod50Flow.steal(so, c)
		print("| 关 %s 首手 | 候选 %s（全开 %s） | %d | %d | — |" % [off[0], _short(ro["res"]["offer"]), _short(base["res"]["offer"]),
			int(ro["res"]["pay"]), int(ro["res"]["left"])])
	var pe := Mod50Flow.pick(base["state"], 1, _uid(String((base["res"]["offer"] as Array)[1])))
	print("| 付后关眼力再选第二件 | %s | — | %d | — |" % ["ok" if bool(pe["ok"]) else String(pe["why"]), int(pe["state"]["ledger"]["left"])])
	var q1 := Mod50Flow.quote(s0, all)
	var again := Mod50Flow.steal(base["state"], all, q1)
	print("| 同号重发 | 重放 %s | 0 | %d | %s |" % [str(again["res"]["replay"]), int(again["state"]["ledger"]["left"]), str(again["state"] == base["state"])])
	var busy := Mod50Flow.steal(base["state"], all)
	print("| 选物中再取 | %s | 0 | %d | %s |" % [String(busy["why"]), int(busy["state"]["ledger"]["left"]), str(busy["state"] == base["state"])])
	var s2: Dictionary = Mod50Flow.tidied(pe["state"])["state"]
	var cut := Mod50Config.without(["steal.case_bonus"])
	var st := Mod50Flow.steal(s2, cut, Mod50Flow.quote(s2, all))
	print("| 报价后关踩点（旧价） | %s，新价 %d%% | 0 | %d | %s |" % [String(st["why"]), int(st["res"]["fresh"]["pct"]), int(st["state"]["ledger"]["left"]), str(st["state"] == s2)])
	var wf := Mod50Flow.steal(s2, all, Mod50Flow.quote(s2, all), false)
	print("| 写失败 | %s | 0 | %d | %s |" % [String(wf["why"]), int(wf["state"]["ledger"]["left"]), str(wf["state"] == s2)])
	var miss := Mod50Flow.steal(s2, cut, Mod50Flow.quote(s2, cut))
	var q_miss := Mod50Flow.quote(s2, cut)
	var won: Dictionary = Mod50Flow.battle_over(Mod50Flow.act(miss["state"], "fight", "f1")["state"], true)["state"]
	var away: Dictionary = Mod50Flow.face(won, "E2")["state"]
	var re := Mod50Flow.steal(away, cut, q_miss)
	print("| 战后换 E2 重发 E1 第二手 | %s | 0 | %d | %s |" % [String(re["why"]), int(re["state"]["ledger"]["left"]), str(re["state"] == away)])
	var zero := s2.duplicate(true)
	zero["ledger"]["left"] = 0
	var z := Mod50Flow.steal(zero, all)
	print("| 零余量 | %s | 0 | 0 | %s |" % [String(z["why"]), str(z["state"] == zero)])
	var e := Mod50Flow.open("slot1", "trip1", all, ["case_mark", "case_mark"], true, true, 1, -1, [])["state"] as Dictionary
	var re2 := Mod50Flow.steal(e, all)
	print("| 空池 | %s，已知空 %s | 0 | %d | 只记已知空 |" % [String(re2["why"]), str(Mod50Flow.facts(re2["state"])["known_empty"]),
		int(re2["state"]["ledger"]["left"])])
	var got := Mod50Run.round_trip(miss["state"], cut)
	got = Mod50Run.round_trip(got[0], got[1])
	print("| 两次读回（失手后） | 事实一致 %s | — | %d | — |" % [str(Mod50Flow.facts(got[0]) == Mod50Flow.facts(miss["state"])),
		int((got[0] as Dictionary)["ledger"]["left"])])
	quit(0)
