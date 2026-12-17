## MOD-39 踩点第二手修正开关（[Mod39Config] [Mod39Steal] [Mod39Run]），全部在 L2-15 原池与按手偷取（E1 同源）上跑：
## 0～3 份无洞察 70/75/80/85、有洞察 70/80/90/95，关闭都回 70；首手 100、取完两件后第三手 40；全开与 T27 回执一致；
## 89/90、94/95 两侧实掷与构造分列；报价后关项拒旧单不掷不扣；失手照扣；锁定的选件与重放不受切换影响；
## 换敌返回、空池、选物中、旧手序、同号重发；报价不露未揭物与下一掷；两次读回。
extends RefCounted

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const T := preload("res://core/run/faith/p07_trial_casework.gd")


static func _cfg(off: Array) -> Mod39Config:
	return Mod39Config.without(off)


## 首手偷到并拿第一件（首手 100%），停在第二手报价前
static func _first(case_n: int, insight: bool, sd: int = -1) -> Dictionary:
	var s := Mod39Steal.fresh(case_n, insight, sd)
	var r := Mod39Steal.steal(s, _cfg([]))
	s = r["state"]
	return Mod39Steal.pick(s, String((r["res"]["offer"] as Array)[0]))["state"]


static func run_config(t: TestCase) -> void:
	t.begin("MOD-39 · 配置：未设置开；false 关；非布尔只停本项；原服务不在 = absent")
	t.check(Mod39Keys.present(), "L2-15：按手偷取在")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认开")
	t.eq(Mod39Config.from({"steal.case_bonus": "no", "zz": 1}).reasons[Mod39Keys.CASE], "invalid", "坏值只停本项")
	t.eq(Mod39Config.from({}, false).reasons[Mod39Keys.CASE], "absent", "原服务不在")
	t.eq(Mod39Config.from_dict(Mod39Config.from({"steal.case_bonus": false}).to_dict()).off_keys(), ["steal.case_bonus"] as Array[String], "读回一致")


static func run_rates(t: TestCase) -> void:
	t.begin("MOD-39 · A1 第二手：无洞察 70/75/80/85、有洞察 70/80/90/95，关闭都回 70")
	for insight in [false, true]:
		var on_row: Array = []
		var off_row: Array = []
		for n in 4:
			var s := _first(n, insight)
			on_row.append(int(Mod39Steal.quote(s, _cfg([]))["pct"]))
			off_row.append(int(Mod39Steal.quote(s, _cfg([Mod39Keys.CASE]))["pct"]))
			t.eq(int(Mod39Steal.snapshot(s, _cfg([Mod39Keys.CASE]))["next_pct"]), 70, "%d 份%s：原 snapshot 关着 70" % [n, "有洞察" if insight else ""])
		t.eq(on_row, [70, 80, 90, 95] if insight else [70, 75, 80, 85], "%s 开" % ("有洞察" if insight else "无洞察"))
		t.eq(off_row, [70, 70, 70, 70], "%s 关" % ("有洞察" if insight else "无洞察"))
	var q3 := Mod39Steal.quote(_first(3, true), _cfg([Mod39Keys.CASE]))
	t.eq([q3["case"], q3["insight"], q3["full"], q3["off"]], [3, true, 95, "disabled"], "关着：份数、洞察照留，原因 disabled")


static func run_first_third(t: TestCase) -> void:
	t.begin("MOD-39 · 首手 100%；顺利取完两件后第三手仍 40%")
	for off in [[], [Mod39Keys.CASE]]:
		var s := Mod39Steal.fresh(3, true)
		t.eq(int(Mod39Steal.quote(s, _cfg(off))["pct"]), 100, "关 %s：首手 100" % str(off))
		s = _first(3, true)
		var r := Mod39Steal.steal(s, _cfg(off))
		t.eq([r["ok"], r["res"]["hit"], r["res"]["pct"]], [true, true, 95 if off.is_empty() else 70], "关 %s：第二手（E1 掷 8）成" % str(off))
		s = Mod39Steal.pick(r["state"], String((r["res"]["offer"] as Array)[0]))["state"]
		t.eq([int(Mod39Steal.quote(s, _cfg(off))["pct"]), (s["picked"] as Array).size()], [40, 2], "关 %s：第三手 40" % str(off))


static func run_same_as_trial(t: TestCase) -> void:
	t.begin("MOD-39 · 全开 = T27 回执（同种子、同首件、同第二手）")
	var a := Mod39Steal.fresh(2, true, T.base_seed())
	var b := T.fresh(T.S_INSIGHT, 2)
	var ra := Mod39Steal.steal(a, _cfg([]))
	var rb := T.steal(b)
	t.eq([ra["res"]["pct"], ra["res"]["hit"]], [rb["res"]["pct"], rb["res"]["hit"]], "首手同")
	var k := String((ra["res"]["offer"] as Array)[0])
	a = Mod39Steal.pick(ra["state"], k)["state"]
	b = T.pick(rb["state"], k)["state"]
	ra = Mod39Steal.steal(a, _cfg([]))
	rb = T.steal(b)
	t.eq([ra["res"]["pct"], ra["res"]["hit"], ra["res"]["left"]], [rb["res"]["pct"], rb["res"]["hit"], rb["res"]["left"]], "第二手同（90）")
	t.eq(P.to_text(Mod39Steal.pool_of(ra["state"])).replace("m39:E1:1:", "t27:E1:"), P.to_text(T.pool_of(rb["state"])), "池逐字同（只差请求号前缀）")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-39 · A2 89/90、94/95 两侧：实掷与构造分列")
	for row in [[89, 2, true, false], [90, 2, false, false], [94, 3, true, false], [95, 3, false, false]]:
		var sd := T.seed_for_roll(int(row[0]))
		t.check(sd >= 0, "找到第二手掷 %d 的种子" % row[0])
		var p := H.pct(2, int(row[1]), true)
		t.eq([H.lands(p, int(row[0])), H.lands(70, int(row[0]))], [row[2], row[3]], "构造：%d%% 下掷 %d %s；关 70%% 下失手" % [p, row[0], "成" if row[2] else "败"])
		for off in [[], [Mod39Keys.CASE]]:
			var s := _first(int(row[1]), true, sd)
			var r := Mod39Steal.steal(s, _cfg(off))
			var want_hit: bool = row[2] if off.is_empty() else row[3]
			t.eq([r["res"]["roll"], r["res"]["pct"], r["res"]["hit"], r["res"]["pay"], r["res"]["left"]], [row[0], p if off.is_empty() else 70, want_hit, 1, 1], "实掷 %d（关 %s）：失手也扣 1" % [row[0], str(off)])


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-39 · 报价后关项拒旧单：不掷、不扣；重新报价后才掷")
	var sd := T.seed_for_roll(89)
	var s := _first(2, true, sd)
	var qt := Mod39Steal.quote(s, _cfg([]))
	t.eq(qt["pct"], 90, "开着报 90")
	for k in ["roll", "offer", "remaining", "seed"]:
		t.check(not qt.has(k), "报价不含 %s" % k)
	var r := Mod39Steal.steal(s, _cfg([Mod39Keys.CASE]), qt)
	t.eq([r["ok"], r["why"], r["res"]["fresh"]["pct"], JSON.stringify(r["state"]) == JSON.stringify(s)], [false, "quote_stale", 70, true], "关后旧单：拒，新报价 70，一字不动")
	var r2 := Mod39Steal.steal(s, _cfg([Mod39Keys.CASE]), r["res"]["fresh"])
	t.eq([r2["res"]["pct"], r2["res"]["hit"], r2["res"]["left"]], [70, false, 1], "按新报价：70 下掷 89 失手，扣 1")
	var back := Mod39Steal.steal(_first(2, true, sd), _cfg([]), Mod39Steal.quote(_first(2, true, sd), _cfg([Mod39Keys.CASE])))
	t.eq(back["why"], "quote_stale", "反过来（关时报价、开着确认）也拒")


static func run_locked(t: TestCase) -> void:
	t.begin("MOD-39 · 已锁定的选件与重放不受切换影响；同号重发、旧手序、选物中")
	var s := _first(2, true, T.seed_for_roll(89))
	var r := Mod39Steal.steal(s, _cfg([]))
	s = r["state"]
	t.eq([r["res"]["pct"], r["res"]["hit"]], [90, true], "开着 90 成")
	t.eq(Mod39Steal.steal(s, _cfg([]))["why"], "busy", "选物中：不能开下一手")
	t.eq(Mod39Steal.face(s, "E2")["why"], "busy", "选物中：不能换敌")
	var again := Mod39Steal.resend(s)
	t.eq([again["res"]["replay"], again["res"]["pct"], again["res"]["hit"], again["state"]["left"]], [true, 90, true, 1], "同号重发（之后关了也一样）：原回执、不再扣")
	var k := String((r["res"]["offer"] as Array)[0])
	var pk := Mod39Steal.pick(s, k)
	t.eq([pk["ok"], (Mod39Steal.pool_of(pk["state"])["taken"] as Array).size()], [true, 2], "锁定的候选照选")
	var old := Mod39Steal.send(pk["state"], {"req": "m39:old", "enc": 1, "hand": 2, "left": 1, "eye": false, "case": 0, "insight": true})
	t.eq([old["why"], old["state"]["left"]], ["stale", 1], "旧手序：拒，不扣")


static func run_face_empty(t: TestCase) -> void:
	t.begin("MOD-39 · 换敌返回、空池")
	var s := _first(3, false)
	var f := Mod39Steal.face(s, "E2")
	t.eq([f["res"]["next_hand"], Mod39Steal.quote(f["state"], _cfg([]))["pct"]], [1, 100], "换 E2：从第一手 100 起")
	var b := Mod39Steal.face(f["state"], "E1")
	t.eq([b["res"]["next_hand"], Mod39Steal.quote(b["state"], _cfg([]))["pct"], Mod39Steal.quote(b["state"], _cfg([Mod39Keys.CASE]))["pct"]], [2, 85, 70], "回 E1：接着第二手，开 85 关 70")
	t.eq(Mod39Steal.steal(b["state"], _cfg([]), Mod39Steal.quote(s, _cfg([])))["why"], "quote_stale", "换敌前的报价：拒")
	var e := Mod39Steal.fresh(2, true, -1, [])
	var r := Mod39Steal.steal(e, _cfg([]))
	t.eq([r["why"], r["state"]["left"], P.known_empty(r["state"]["pool"])], ["empty", 3, true], "空池：不付、不掷，记已知无货")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-39 · 两次读回：池、余量、回执、开关（含坏值）；读回后同号重发")
	var cfg := Mod39Config.from({"steal.case_bonus": 2})
	var s := _first(2, true, T.seed_for_roll(89))
	var r := Mod39Steal.steal(s, cfg)
	var got := Mod39Run.round_trip(r["state"], cfg)
	got = Mod39Run.round_trip(got[0], got[1])
	t.eq([P.to_text(got[0]["pool"]) == P.to_text(r["state"]["pool"]), got[0]["left"], JSON.stringify(got[0]["receipts"]) == JSON.stringify(r["state"]["receipts"]), (got[1] as Mod39Config).reasons[Mod39Keys.CASE]], [true, 1, true, "invalid"], "读回一致")
	var again := Mod39Steal.resend(got[0])
	t.eq([again["res"]["replay"], again["res"]["pct"], again["state"]["left"]], [true, 70, 1], "读回后同号：原回执（70），不再扣")
	t.eq((Mod39Run.restore(Mod39Run.save(s, _cfg([])).merged({"mod39": null}, true))[1] as Mod39Config).off_keys(), [] as Array[String], "旧档：全开")
