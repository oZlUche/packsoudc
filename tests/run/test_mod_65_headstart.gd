## MOD-65 先手准备与识破（[Mod65Config] [Mod65Fight] [Mod65Run]），全部在 T23 样例事件与 L2-17 原闪避服务上跑：
## 洞察 1 / 2、直伤 8、掷 99：抵 6 / 8，实掉 2 / 0，只有后者两次自主命中 +3、+6；关先手仍全挡；关识破保留首次 +3；
## 一项关闭不清另一项、洞察或持牌；自损、开局先损、全挡、反击、落空、多段、追加来袭；重复事件；不持牌；坏值；
## 开战号锁定；中途存读两轮接着打；旧副本与同号重开不多走、不多开；猜题不进战斗；旧档全开。
extends RefCounted

const H := preload("res://core/run/faith/p07_trial_headstart.gd")
const HEAD := Mod65Keys.HEAD
const SEE := Mod65Keys.SEE


static func _f(off: Array, q: Dictionary) -> Dictionary:
	return Mod65Fight.fight(Mod65Config.without(off), Mod65Fight.fresh_rec(), q)


static func _blow(r: Dictionary) -> Dictionary:
	for l in r["lines"]:
		if String(l["side"]) == "foe" and not bool(l["replay"]):
			return l
	return {}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-65 · 配置：未设置全开；false 关；非布尔只停本项；原服务不在 = absent；未知键留")
	t.check(Mod65Keys.present(), "L2-17：闪避服务在")
	t.eq(Mod65Config.from({}).off_keys(), [] as Array[String], "默认全开")
	var bad := Mod65Config.from({"combat.head_start": 1, "zz": 2})
	t.eq([bad.reasons[HEAD], bad.on(SEE), bad.unknown], ["invalid", true, {"zz": 2}], "坏值只停先手，识破仍开；未知键原样留")
	t.eq(Mod65Config.from({}, false).off_keys(), ["combat.head_start", "combat.see_through"] as Array[String], "原服务不在：全关")
	t.eq(Mod65Config.from({}, false).reasons[SEE], "absent", "原因 absent")
	t.eq(Mod65Config.from_dict(Mod65Config.from({"combat.see_through": false, "zz": 1}).to_dict()).off_keys(), ["combat.see_through"] as Array[String], "读回一致")
	t.eq(Mod65Keys.inventory().size(), 2, "清单两项")


static func run_main(t: TestCase) -> void:
	t.begin("MOD-65 · A1 洞察 1 / 2 × 开关")
	var a := _f([], {"insight": 1})
	var b := _f([], {"insight": 2})
	t.eq([_blow(a)["absorbed"], _blow(a)["loss"], a["gains"], a["lost"]], [6, 2, [3, 0], 2], "洞察 1：抵 6，实掉 2，两击 +3 / +0")
	t.eq([_blow(b)["absorbed"], _blow(b)["loss"], b["gains"], b["lost"], b["insight_after"]], [8, 0, [3, 6], 0, 2], "洞察 2：抵 8，实掉 0，两击 +3 / +6，洞察不耗")
	t.eq([_blow(b)["roll"], _blow(b)["src"], _blow(b)["from"]], [99, "roll_miss", ["see"]], "掷 99 没闪过，来源识破")
	for ins in [1, 2]:
		var orig := H.side(H.SC_MAIN, ins, [["all"]])
		var on := _f([], {"insight": ins})
		t.eq([on["gains"], on["lost"], on["see_used"], _blow(on)["absorbed"]], [orig["gains"], orig["lost"], orig["see_used"], orig["blows"][0]["absorbed"]], "全开 = T23 原回执（洞察 %d）" % ins)
	var nh := _f([HEAD], {"insight": 2})
	t.eq([_blow(nh)["absorbed"], nh["lost"], nh["gains"], nh["head_on"], nh["head_why"]], [8, 0, [0, 0], false, "disabled"], "关先手：仍全挡，不加")
	t.eq([nh["held"], nh["see_n"], nh["insight_after"]], [{"head": true, "see": 1, "insight": 2}, 1, 2], "关先手不清持牌、识破份数、洞察")
	var ns := _f([SEE], {"insight": 2})
	t.eq([_blow(ns)["absorbed"], _blow(ns)["loss"], ns["gains"], ns["see_used"], ns["see_why"]], [0, 8, [3, 0], false, "disabled"], "关识破：不抵，实掉 8，保留首次 +3")
	t.eq([ns["held"], ns["head_on"], ns["insight_after"]], [{"head": true, "see": 1, "insight": 2}, true, 2], "关识破不清持牌、先手、洞察")
	var both := _f([HEAD, SEE], {"insight": 2})
	t.eq([both["gains"], both["lost"], both["held"]["see"], both["held"]["head"]], [[0, 0], 8, 1, true], "全关：不加不抵，持牌事实照留")
	var bad := Mod65Fight.fight(Mod65Config.from({"combat.see_through": "x"}), Mod65Fight.fresh_rec(), {"insight": 2})
	t.eq([bad["gains"], bad["see_why"], bad["head_on"]], [[3, 0], "invalid", true], "识破坏值只停识破")
	var gone := Mod65Fight.fight(Mod65Config.from({}, false), Mod65Fight.fresh_rec(), {"insight": 2})
	t.eq([gone["gains"], gone["lost"], gone["head_why"], gone["see_why"]], [[0, 0], 8, "absent", "absent"], "缺服务：两项 absent")


static func run_a2(t: TestCase) -> void:
	t.begin("MOD-65 · A2 自损、先损、全挡、反击、落空、多段、追加来袭")
	var want := {H.SC_SELF: [[3, 0], 1], H.SC_PREFIX: [[0, 0], 1], H.SC_ZERO: [[3, 6], 0], H.SC_COUNTER: [[3, 6], 0],
		H.SC_MISS: [[3, 6], 0], H.SC_MULTI: [[3, 6], 0], H.SC_TAIL: [[3, 6], 1]}
	for sc in want:
		var r := _f([], {"scene": sc, "insight": 2})
		t.eq([r["gains"], r["lost"]], want[sc], "%s（洞察 2）：两击加成与掉血" % sc)
		var orig := H.side(sc, 2, [["all"]])
		t.eq([r["gains"], r["lost"]], [orig["gains"], orig["lost"]], "%s：全开 = T23 原样" % sc)
	var zero := _f([], {"scene": H.SC_ZERO, "insight": 2})
	t.eq([zero["see_used"], zero["absorbed"]], [false, 0], "原防御全挡：识破没用上")
	var zs := _f([SEE], {"scene": H.SC_ZERO, "insight": 1})
	t.eq(zs["gains"], [3, 6], "全挡 + 关识破：先手照加 +3 / +6")
	var tail := _f([], {"scene": H.SC_TAIL, "insight": 2})
	var last: Dictionary = tail["lines"][3]
	t.eq([last["absorbed"], last["loss"], tail["absorbed"]], [0, 1, 8], "追加来袭：识破已用尽，不再抵")
	var multi := _f([], {"scene": H.SC_MULTI, "insight": 2})
	t.eq([multi["lines"][0]["segments"], multi["lines"][0]["head_n"]], [3, 1], "三段命中只记一次")
	var self_off := _f([HEAD], {"scene": H.SC_SELF, "insight": 2})
	t.eq([self_off["gains"], self_off["lost"], self_off["absorbed"]], [[0, 0], 1, 8], "自损 + 关先手：识破照抵")


static func run_dup_held(t: TestCase) -> void:
	t.begin("MOD-65 · 重复事件、不持牌、坏值、猜题不进战斗")
	var dup := _f([], {"insight": 2, "resend": ["m1", "f1", "f1", "m2"]})
	var reps := (dup["lines"] as Array).filter(func(l: Dictionary) -> bool: return bool(l["replay"])).size()
	t.eq([dup["gains"], dup["lost"], dup["absorbed"], reps], [[3, 6], 0, 8, 4], "重发只回原结果：合计不变")
	var nh := _f([], {"insight": 2, "head": false})
	t.eq([nh["head_on"], nh["head_why"], nh["gains"], nh["absorbed"]], [false, "not_held", [0, 0], 8], "不持 01P1：先手不生效，识破照抵")
	var ns := _f([], {"insight": 2, "see": 0})
	t.eq([ns["see_n"], ns["see_why"], ns["gains"], ns["lost"]], [0, "not_held", [3, 0], 8], "没有识破：先手首次 +3")
	var two := _f([], {"insight": 1, "see": 2})
	t.eq([two["see_cap"], _blow(two)["absorbed"], two["gains"]], [12, 8, [3, 6]], "两份识破（洞察 1）抵满 8")
	for q in [{"see": "x"}, {"insight": -1}, {"head": 1}, {"insight": 1.5}]:
		var r := Mod65Fight.fight(Mod65Config.from({}), Mod65Fight.fresh_rec(), q)
		t.eq([r["ok"], r["why"]], [false, "bad_held"], "坏事实 %s：拒绝" % str(q))
	t.eq(Mod65Fight.fight(Mod65Config.from({}), Mod65Fight.fresh_rec(), {"scene": "zz"})["why"], "bad_scene", "未知场景：拒绝")
	var g := _f([], {"insight": 2, "guess": 9, "pick": 1, "hint": 2})
	var plain := _f([], {"insight": 2})
	t.eq([g["gains"], g["lines"], g.has("guess")], [plain["gains"], plain["lines"], false], "猜题、选样本、提示不进战斗")


static func run_lock_save(t: TestCase) -> void:
	t.begin("MOD-65 · 开战号锁定；中途存读两轮；旧副本与同号重开")
	var rec := Mod65Fight.fresh_rec()
	var a := Mod65Fight.fight(Mod65Config.from({}), rec, {"id": "b1", "insight": 2})
	var b := Mod65Fight.fight(Mod65Config.without([HEAD, SEE]), rec, {"id": "b1", "insight": 1})
	t.eq([b["replay"], b["gains"], b["absorbed"], b["off"]], [true, a["gains"], a["absorbed"], a["off"]], "打完后改开关：同号回原回执")
	var one := _f([], {"id": "x", "insight": 2})
	var cfg := Mod65Config.from({})
	var r2 := Mod65Fight.fresh_rec()
	var o := Mod65Fight.open(cfg, r2, {"id": "c1", "insight": 2})
	t.eq(Mod65Fight.open(cfg, r2, {"id": "c1", "insight": 2})["why"], "open", "同号未打完：不另开一场")
	var s1 := Mod65Fight.next(r2, o["fight"])
	t.eq(Mod65Fight.next(r2, o["fight"])["why"], "stale", "旧副本再走：拒绝，不多走")
	var back := Mod65Run.round_trip(Mod65Config.without([HEAD]), r2)
	back = Mod65Run.round_trip(back[0], back[1])
	var r3: Dictionary = back[1]
	var cur: Dictionary = r3["open"]["c1"]
	t.eq([cur["next"], cur["head_on"], cur["s"]["head_n"]], [1, true, 1], "中途读回两轮：进度 1、开战快照（先手开）未被新开关改写")
	var s2 := Mod65Fight.next(r3, cur)
	t.eq([s2["ok"], s2["fight"]["next"]], [true, 2], "读回后接着走第 2 步")
	var mid := Mod65Run.round_trip(back[0], r3)
	var fin := Mod65Fight.finish(mid[1], mid[1]["open"]["c1"])
	t.eq([fin["gains"], fin["lost"], fin["absorbed"], fin["lines"].size()], [one["gains"], one["lost"], one["absorbed"], one["lines"].size()], "分步 + 三次存读 = 一次打完")
	t.eq(Mod65Fight.next(mid[1], s1["fight"])["why"], "done", "打完后旧回调：不再走")
	t.eq([(mid[1]["open"] as Dictionary).has("c1"), (mid[1]["fights"] as Dictionary).has("c1")], [false, true], "打完移出未完表")
	var got := Mod65Run.round_trip(Mod65Config.from({"combat.head_start": "x"}), mid[1])
	got = Mod65Run.round_trip(got[0], got[1])
	t.eq([(got[0] as Mod65Config).reasons[HEAD], got[1]["fights"]["c1"]["gains"]], ["invalid", [3, 6]], "开关（含坏值）与回执两轮读回")
	t.eq((Mod65Run.restore({})[0] as Mod65Config).off_keys(), [] as Array[String], "旧档：全开")
