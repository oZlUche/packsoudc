## MOD-41 乘机开关（[Mod41Config] [Mod41Fight] [Mod41Run]），全部在 L2-17 原闪避事件与 T26 的固定时刻上跑：
## 偷袭剩 140、敌 1.2 秒先动、首次 +4；抢先剩 160、我 0.9 秒先动、首次 +8；关乘机都 0，削血与时刻不变；只关抢先仍 +4；
## 偷袭不耗乘机；落空后再中 +4；被闪仍算已出手；持续伤害不算；追加、反击、二次命中、重复编号不额外触发；
## 初始 10 核下限 0；27 同刻两种输入顺序；开战号锁定；两次读回。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_initiative.gd")
const W := Mod41Keys.WAIT


static func _cfg(off: Array) -> Mod41Config:
	return Mod41Config.without(off)


static func _f(off: Array, scene: String, rush: bool, rush_ok := true, extra := {}) -> Dictionary:
	var q := {"scene": scene, "want_rush": rush, "rush_ok": rush_ok}
	q.merge(extra, true)
	return Mod41Fight.fight(_cfg(off), Mod41Fight.fresh_rec(), q)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-41 · 配置：未设置开；false 关；非布尔只停本项；原服务不在 = absent")
	t.check(Mod41Keys.present(), "L2-17：闪避事件在")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认开")
	t.eq(Mod41Config.from({"combat.wait_hit": 1, "zz": 1}).reasons[W], "invalid", "坏值只停本项")
	t.eq(Mod41Config.from({}, false).reasons[W], "absent", "原服务不在")
	t.eq(Mod41Config.from_dict(Mod41Config.from({"combat.wait_hit": false}).to_dict()).off_keys(), ["combat.wait_hit"] as Array[String], "读回一致")


static func run_main(t: TestCase) -> void:
	t.begin("MOD-41 · A1 偷袭 / 抢先 × 开关")
	var plain := _f([], T.SC_MAIN, false)
	t.eq([plain["left"], plain["foe_at"], plain["me_at"], plain["actual"], plain["first_wait"]], [140, 12, 24, "foe", 4], "偷袭：剩 140，敌 1.2 先动，首次 +4")
	var rush := _f([], T.SC_MAIN, true)
	t.eq([rush["left"], rush["me_at"], rush["foe_at"], rush["actual"], rush["first_wait"]], [160, 9, 12, "me", 8], "抢先：剩 160，我 0.9 先动，首次 +8")
	for which in [false, true]:
		var on := _f([], T.SC_MAIN, which)
		var off := _f([W], T.SC_MAIN, which)
		t.eq([off["first_wait"], off["wait_total"]], [0, 0], "%s 关乘机：加成 0" % ("抢先" if which else "偷袭"))
		t.eq([off["left"], off["me_at"], off["foe_at"], off["first_me"], off["first_foe"], off["actual"]], [on["left"], on["me_at"], on["foe_at"], on["first_me"], on["first_foe"], on["actual"]], "削血、时刻、先动照原")
	var no_rush := _f([], T.SC_MAIN, true, false)
	t.eq([no_rush["pick"], no_rush["left"], no_rush["first_wait"]], ["plain", 140, 4], "只关抢先（MOD-25 不可用）：走普通路线，仍 +4")
	var orig := T.side(T.SC_MAIN, T.PICK_RUSH, [["all"]])
	t.eq([rush["first_wait"], rush["wait_total"], rush["first_me"], rush["first_foe"]], [orig["first_wait"], orig["wait_total"], orig["first_me"], orig["first_foe"]], "全开 = T26 原回执")


static func run_a2(t: TestCase) -> void:
	t.begin("MOD-41 · A2 偷袭不耗、落空、被闪、持续伤害、追加与反击、二次命中")
	var m := _f([], T.SC_MAIN, false)
	t.eq([m["waits"].size(), m["waits"][1]["wait"]], [2, 0], "偷袭不是自主命中；第二次命中 0")
	var miss := _f([], T.SC_MISS, true)
	t.eq([miss["first_me"], miss["first_hit"], miss["first_wait"]], [9, 30, 4], "抢先首击落空、敌先出手，再中只 +4")
	var dodged := _f([], T.SC_DODGED, false)
	t.eq([dodged["lines"][1]["dodged"], dodged["foe_acted"], dodged["first_wait"]], [true, true, 4], "敌出手被闪仍算已出手：+4")
	var dot := _f([], T.SC_DOT, false)
	t.eq([dot["foe_acted"], dot["first_wait"]], [false, 8], "只有持续伤害：不算出手，+8")
	var ex := _f([], T.SC_EXTRA, false)
	t.eq([ex["lines"][1]["wait"], ex["lines"][3]["wait"], ex["first_wait"], ex["wait_total"]], [0, 0, 4, 4], "追加、反击不触发；首次自主命中 +4，只一次")
	var dup := _f([], T.SC_MAIN, true, true, {"resend": ["m1", "m1", "m2"]})
	t.eq([dup["wait_total"], dup["lines"].filter(func(l: Dictionary) -> bool: return bool(l["replay"])).size()], [8, 3], "重复编号重送：只回原结果，不额外触发")
	for off in [[], [W]]:
		var e := _f(off, T.SC_EXTRA, false)
		t.eq(e["wait_total"], 4 if off.is_empty() else 0, "关 %s：追加场景合计" % str(off))


static func run_times(t: TestCase) -> void:
	t.begin("MOD-41 · 初始 10 核下限 0；27 同刻两种输入顺序")
	var early := _f([], T.SC_EARLY, true)
	t.eq([early["me0"], early["me_at"], early["first_wait"]], [10, 0, 8], "初始 10 抢先到 0：我先，+8")
	var tf := _f([], T.SC_TIE_FOE, true)
	var tm := _f([], T.SC_TIE_ME, true)
	t.eq([tf["me_at"], tf["foe_at"], tf["actual"], tf["first_wait"]], [12, 12, "foe", 4], "同刻、敌的输入在前：+4")
	t.eq([tm["actual"], tm["first_wait"]], ["me", 8], "同刻、我的输入在前：+8（不新增优先级，按输入顺序）")
	for sc in [T.SC_EARLY, T.SC_TIE_FOE, T.SC_TIE_ME]:
		t.eq(_f([W], sc, true)["wait_total"], 0, "%s 关乘机：0" % sc)


static func run_lock_save(t: TestCase) -> void:
	t.begin("MOD-41 · 开战号锁定；两次读回")
	var rec := Mod41Fight.fresh_rec()
	var a := Mod41Fight.fight(_cfg([]), rec, {"id": "b1", "want_rush": true})
	var b := Mod41Fight.fight(_cfg([W]), rec, {"id": "b1", "want_rush": true})
	t.eq([b["replay"], b["first_wait"], b["off"]], [true, a["first_wait"], a["off"]], "开战后关乘机：同号回原回执（+8）")
	var cfg := Mod41Config.from({"combat.wait_hit": "x"})
	var got := Mod41Run.round_trip(cfg, rec)
	got = Mod41Run.round_trip(got[0], got[1])
	t.eq([(got[0] as Mod41Config).reasons[W], int(got[1]["fights"]["b1"]["first_wait"])], ["invalid", 8], "开关（含坏值）与回执读回")
	var c := Mod41Fight.fight(got[0], got[1], {"id": "b1"})
	t.eq([c["replay"], c["first_wait"]], [true, 8], "读回后同号：原回执")
	t.eq((Mod41Run.restore({})[0] as Mod41Config).off_keys(), [] as Array[String], "旧档：全开")
