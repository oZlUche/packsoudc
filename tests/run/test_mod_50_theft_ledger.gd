## MOD-50 一手取物一次判定、一笔支出（[Mod50Config] [Mod50Flow] [Mod50Run]），L2-15 E1 原池 + L2-14 共享账本。
## 本支不含账本、MOD-31、MOD-28：只核不在时只拒不写；配套副本（#1859 53e42e932 账本与 core/run/mod_31/、
## #1866 3fd39e475 core/run/mod_28/）在时跑全部：两份踩点经 Mod31Ledger 选得、E1 余 3 首手付 1 选一件另一件留池、
## 第二手掷 89 开 90 中 / 关 70 失手转强制战斗两路余量均 1、关供选不撤持牌、关预告不改抽取、已付后关眼力仍选原件、
## 旧价、跨敌重发、选物中再取、零余量、空池、写失败重试、两次读回。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_casework.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")

const CASE := "steal.case_bonus"
const EYE := "theft.eye_choice"
const MARK := "theft.mark_preview"
const CARD_CASE := "card.case_mark"


static func _uid(k: String) -> int:
	return int(k.get_slice("#", 1))


static func _open(cfg: Mod50Config, sd: int = -1, entries: Variant = null) -> Dictionary:
	return Mod50Flow.open("slot1", "trip1", cfg, ["case_mark", "case_mark"], true, true, 1, sd, entries)["state"]


## 首手：报价、确认、选第一件、整理完
static func _first(s: Dictionary, cfg: Mod50Config) -> Dictionary:
	var r := Mod50Flow.steal(s, cfg, Mod50Flow.quote(s, cfg))
	var k := String((r["res"]["offer"] as Array)[0])
	var p := Mod50Flow.pick(r["state"], 1, _uid(k))
	return Mod50Flow.tidied(p["state"])["state"]


static func _absent(t: TestCase) -> bool:
	if Mod50Keys.present():
		return false
	t.eq(Mod50Flow.quote({"ledger": {}}, Mod50Config.from({}))["why"], Mod50Keys.WHY_ABSENT, "配套不在：报价拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-50 · 账本 / MOD-31 / MOD-28 不在：只拒不写")
	if Mod50Keys.present():
		t.check(Mod50Config.from({}).c31 != null, "配套副本在：读到 MOD-31 配置")
		return
	var cfg := Mod50Config.from({})
	var o := Mod50Flow.open("slot1", "trip1", cfg, ["case_mark"])
	t.eq([o["ok"], o["why"], (o["state"]["ledger"] as Dictionary).is_empty(), (o["state"]["theft"] as Dictionary).is_empty()],
		[false, Mod50Keys.WHY_ABSENT, true, true], "开局拒，不建账本与池")
	var s: Dictionary = o["state"]
	var r := Mod50Flow.steal(s, cfg)
	t.eq([r["ok"], r["why"], r["res"]["pay"], r["state"] == s], [false, Mod50Keys.WHY_ABSENT, 0, true], "确认拒：不掷、不扣、不改状态")
	for got in [Mod50Flow.pick(s, 1, 11), Mod50Flow.tidied(s), Mod50Flow.act(s, "fight", "r"), Mod50Flow.face(s, "E2")]:
		t.eq([got["why"], got["state"] == s], [Mod50Keys.WHY_ABSENT, true], "其余操作拒")
	t.eq([cfg.c31 == null, cfg.c42.on(CASE)], [true, true], "MOD-31 配置不在；踩点键照 MOD-39")


static func run_open(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-50 · 供选与份数：两份踩点经 Mod31Ledger 选得；关供选只停供选，不撤持牌")
	var cfg := Mod50Config.from({})
	var o := Mod50Flow.open("slot1", "trip1", cfg, ["case_mark", "case_mark"], true, true, 1, T.seed_for_roll(89))
	var s: Dictionary = o["state"]
	t.eq([o["ok"], o["res"]["case"], o["res"]["left"], (o["res"]["ups"] as Array).size()], [true, 2, 3, 2], "两份、余 3")
	t.check(((o["res"]["ups"] as Array)[0][3] as Array).has("case_mark"), "首次升级供选里有踩点")
	var off := Mod50Config.without([CARD_CASE])
	var o2 := Mod50Flow.open("slot1", "trip1", off, ["case_mark"])
	t.eq([o2["res"]["case"], (o2["res"]["ups"] as Array)[0][1], (o2["res"]["ups"] as Array)[0][2]], [0, false, "disabled"],
		"开局就关：踩点不在供选，选牌拒，份数 0")
	var on2 := _first(s, cfg)
	var q_on := Mod50Flow.quote(on2, cfg)
	var q_off := Mod50Flow.quote(on2, off)
	t.eq([q_on["case"], q_on["pct"], q_off["case"], q_off["pct"], q_on["stamp"] == q_off["stamp"]], [2, 90, 2, 90, true],
		"之后关供选：持有两份照算，第二手 90，戳不变")
	t.eq([q_on["left"], q_on["cap"], q_on["hand"], q_on["ledger_hand"], q_on["stage"]], [2, 3, 2, 2, "back"], "报价余量取账本")
	for k in ["seed", "roll", "pool", "items", "order"]:
		t.check(not q_on.has(k), "报价不露 " + k)


static func run_two_hands(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-50 · A2 E1 余 3：首手付 1 选一件另一件留池；第二手掷 89 开 90 中 / 关 70 失手转强制战斗，余量均 1")
	var sd := T.seed_for_roll(89)
	var rows: Array = []
	for off in [[], [CASE]]:
		var cfg := Mod50Config.without(off)
		var s := _open(cfg, sd)
		var r1 := Mod50Flow.steal(s, cfg, Mod50Flow.quote(s, cfg))
		var offer: Array = r1["res"]["offer"]
		t.eq([r1["ok"], r1["res"]["pct"], r1["res"]["hit"], r1["res"]["pay"], r1["res"]["cost"], r1["res"]["left"], offer.size(),
			r1["res"]["stage"]], [true, 100, true, 1, 1, 2, 2, "pick"], "首手：100 中，付 1 余 2，两件候选，账本到选物")
		var mid: Dictionary = r1["state"]
		t.eq([mid["theft"]["left"], mid["ledger"]["left"], mid["ledger"]["spent"]], [2, 2, 1], "池的余量只是同一笔的镜像")
		var p := Mod50Flow.pick(mid, 1, _uid(String(offer[0])))
		var f := Mod50Flow.facts(p["state"])
		t.eq([p["ok"], p["res"]["stage"], (f["pool"]["pool"] as Array).has(String(offer[1])), (f["pool"]["pool"] as Array).has(String(offer[0])),
			f["bag"]], [true, "tidy", true, false, [["E1", 1, _uid(String(offer[0]))]]], "按实例拿一件，另一件留池；账本 took 到整理")
		var b := Mod50Flow.tidied(p["state"])
		t.eq(b["res"]["stage"], "back", "整理完回页面")
		var s2: Dictionary = b["state"]
		var r2 := Mod50Flow.steal(s2, cfg, Mod50Flow.quote(s2, cfg))
		rows.append([r2["res"]["roll"], r2["res"]["pct"], r2["res"]["hit"], r2["res"]["pay"], r2["res"]["cost"], r2["res"]["left"],
			r2["state"]["theft"]["left"], r2["res"]["outcome"], r2["res"]["stage"], r2["state"]["ledger"]["spent"]])
		if not bool(r2["res"]["hit"]):
			var fight := Mod50Flow.act(r2["state"], "fight", "fight1")
			t.eq([fight["ok"], fight["res"]["outcome"], fight["res"]["cost"], fight["res"]["left"]], [true, "battle", 0, 1],
				"失手后只能应战：不扣")
			t.eq(Mod50Flow.act(r2["state"], "free", "free1")["why"], "forced", "失手后不能脱身")
	t.eq(rows, [[89, 90, true, 1, 1, 1, 1, "pick", "pick", 2], [89, 70, false, 1, 1, 1, 1, "forced", "forced", 2]],
		"掷、率、中否、付、账本扣、余量（账本 / 池）、结果、阶段、总支出")


static func run_toggles(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-50 · 关预告不改抽取；已付后关眼力仍选原件；关供选不改判定")
	var sd := T.seed_for_roll(89)
	var all := Mod50Config.from({})
	var base := Mod50Flow.steal(_open(all, sd), all)
	for off in [[MARK], [CARD_CASE], [MARK, CARD_CASE]]:
		var cfg := Mod50Config.without(off)
		var r := Mod50Flow.steal(_open(cfg, sd), cfg)
		t.eq([r["res"]["offer"], r["res"]["roll"], r["res"]["pay"], r["res"]["left"]],
			[base["res"]["offer"], base["res"]["roll"], 1, 2], "关 %s：首手候选、掷、付、余量同全开" % ",".join(off))
	var k := String((base["res"]["offer"] as Array)[1])
	var no_eye := Mod50Config.without([EYE])
	var p := Mod50Flow.pick(base["state"], 1, _uid(k))
	t.eq([p["ok"], Mod50Flow.quote(p["state"], no_eye)["eye"]], [true, false], "付后关眼力：仍按首次回执选第二件；之后报价无眼力")
	var e := Mod50Flow.steal(_open(no_eye, sd), no_eye)
	t.eq([(e["res"]["offer"] as Array).size(), e["res"]["pay"], e["res"]["left"]], [1, 1, 2], "开局就关眼力：一件候选，照付 1")


static func run_stale(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-50 · 旧价、同号重发、选物中再取、跨敌重发：拒或重放，两边不动")
	var cfg := Mod50Config.from({})
	var s := _open(cfg, T.seed_for_roll(89))
	var q1 := Mod50Flow.quote(s, cfg)
	var r1 := Mod50Flow.steal(s, cfg, q1)
	var again := Mod50Flow.steal(r1["state"], cfg, q1)
	t.eq([again["ok"], again["res"]["replay"], again["res"]["roll"], again["state"] == r1["state"]], [true, true, r1["res"]["roll"], true],
		"同号重发：首次回执，不调服务、不扣")
	var busy := Mod50Flow.steal(r1["state"], cfg)
	t.eq([busy["ok"], busy["why"], busy["state"] == r1["state"]], [false, "busy", true], "选物中再取：账本拒 busy")
	var k := String((r1["res"]["offer"] as Array)[0])
	var s2: Dictionary = Mod50Flow.tidied(Mod50Flow.pick(r1["state"], 1, _uid(k))["state"])["state"]
	var cut := Mod50Config.without([CASE])
	var q_on := Mod50Flow.quote(s2, cfg)
	var st := Mod50Flow.steal(s2, cut, q_on)
	t.eq([st["ok"], st["why"], st["res"]["pay"], st["state"] == s2, st["res"]["fresh"]["pct"]], [false, Mod50Flow.X_STALE, 0, true, 70],
		"报价后关踩点：旧价拒，附新价 70")
	var moved := s2.duplicate(true)
	moved["ledger"]["ver"] = int(moved["ledger"]["ver"]) + 1
	t.eq(Mod50Flow.steal(moved, cfg, q_on)["why"], Mod50Flow.X_STALE, "账本版本变：旧价拒")
	var other := s2.duplicate(true)
	other["save"] = "slot2"
	t.eq(Mod50Flow.steal(other, cfg, q_on)["why"], Mod50Flow.X_STALE, "换存档：旧价拒")
	var miss := Mod50Flow.steal(s2, cut, Mod50Flow.quote(s2, cut))
	var q_miss := Mod50Flow.quote(s2, cut)
	var won: Dictionary = Mod50Flow.battle_over(Mod50Flow.act(miss["state"], "fight", "f1")["state"], true)["state"]
	var away := Mod50Flow.face(won, "E2")
	t.eq([away["ok"], away["res"]["enc"], away["state"]["ledger"]["left"]], [true, 2, 1], "战后换 E2：新遭遇，余量带过去")
	var re := Mod50Flow.steal(away["state"], cut, q_miss)
	t.eq([re["ok"], re["why"], re["res"]["pay"], re["state"] == away["state"]], [false, Mod50Flow.X_STALE, 0, true], "跨敌重发 E1 第二手：拒")
	t.eq(Mod50Flow.face(miss["state"], "E2")["why"], "open", "强制战斗未完：不能换敌")


static func run_left(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-50 · 零余量与空池：不掷、不扣；空池只记已知空")
	var cfg := Mod50Config.from({})
	var s := _first(_open(cfg, T.seed_for_roll(89)), cfg)
	var r2 := Mod50Flow.steal(s, cfg)
	var s3: Dictionary = Mod50Flow.tidied(Mod50Flow.pick(r2["state"], 2, _uid(String((r2["res"]["offer"] as Array)[0])))["state"])["state"]
	var zero := s3.duplicate(true)
	zero["ledger"]["left"] = 0     # 第三手前余次已在别处用尽（如逃离）
	var q0 := Mod50Flow.quote(zero, cfg)
	var z := Mod50Flow.steal(zero, cfg, q0)
	t.eq([q0["left"], q0["ledger_why"], z["ok"], z["why"], z["res"]["pay"], z["state"] == zero], [0, "left", false, "left", 0, true],
		"零余量：报价标出，确认拒，池不掷")
	var e := _open(cfg, -1, [])
	var r := Mod50Flow.steal(e, cfg)
	var f := Mod50Flow.facts(r["state"])
	t.eq([r["ok"], r["why"], r["res"]["pay"], f["left"], f["spent"], f["known_empty"], f["pool"]["turns"], f["receipts"]],
		[false, "empty", 0, 3, 0, true, 0, 0], "空池：不付、不掷，账本记已知空，池也记")
	var r_again := Mod50Flow.steal(r["state"], cfg)
	t.eq([r_again["why"], r_again["state"] == r["state"]], ["empty", true], "再来：账本先拒，不再调池")


static func run_write(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-50 · 写失败：两边回原状态，不留半张回执；同一报价重试得同一结果")
	var cfg := Mod50Config.from({})
	var s := _first(_open(cfg, T.seed_for_roll(89)), cfg)
	var q := Mod50Flow.quote(s, cfg)
	var bad := Mod50Flow.steal(s, cfg, q, false)
	t.eq([bad["ok"], bad["why"], bad["res"]["pay"], bad["state"] == s], [false, "write", 0, true], "写失败：账本、池、回执都不动")
	var good := Mod50Flow.steal(s, cfg, q)
	t.eq([good["ok"], good["res"]["roll"], good["res"]["hit"], good["res"]["left"]], [true, 89, true, 1], "重试：同一掷 89，付一次")
	var k := String((good["res"]["offer"] as Array)[0])
	var pb := Mod50Flow.pick(good["state"], 2, _uid(k), false)
	t.eq([pb["why"], pb["state"] == good["state"]], ["write", true], "选物写失败：池与账本都不动")
	var e := _open(cfg, -1, [])
	t.eq(Mod50Flow.steal(e, cfg, {}, false)["state"] == e, true, "空池写失败：已知空也不留")


static func run_save(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-50 · 两次读回：账本、池、回执、背包、键（含坏值）；读回后重放与选物")
	var cfg := Mod50Config.from({EYE: "yes", CASE: true, CARD_CASE: false})
	var s := _first(_open(Mod50Config.from({}), T.seed_for_roll(89)), cfg)
	var q := Mod50Flow.quote(s, cfg)
	var r := Mod50Flow.steal(s, cfg, q)
	var got := Mod50Run.round_trip(r["state"], cfg)
	got = Mod50Run.round_trip(got[0], got[1])
	var back: Dictionary = got[0]
	var c2: Mod50Config = got[1]
	t.eq([Mod50Flow.facts(back) == Mod50Flow.facts(r["state"]), back["receipts"] == r["state"]["receipts"], back["bag"] == r["state"]["bag"],
		c2.c42.why(EYE), c2.c31.why_off("case_mark")], [true, true, true, "bad_value", "disabled"], "读回一致")
	var rp := Mod50Flow.steal(back, c2, q)
	t.eq([rp["res"]["replay"], rp["res"]["roll"], rp["state"]["ledger"]["left"]], [true, 89, r["state"]["ledger"]["left"]], "读回后同号：重放")
	var k := String((r["res"]["offer"] as Array)[0])
	t.eq(Mod50Flow.pick(back, 2, _uid(k))["ok"], true, "读回后按首次回执选物")
	var old := Mod50Run.save(s, Mod50Config.from({}))
	old.erase(Mod50Run.KEY)
	t.eq((Mod50Run.restore(old)[1] as Mod50Config).off_keys(), [] as Array[String], "旧档：键按默认")
