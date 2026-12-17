## MOD-44 脱身失败到求饶结账（[Mod44Config] [Mod44Flow] [Mod44Run]），全部在一个 L2-16 演练上走。
## 本支不含 MOD-26：只核不在时只拒不写；配套副本（#1858 2286f891e 的 core/run/mod_26/）在时跑全部：
## 轻装一格有探头 85%（掷 84 离开、85 开战）；成功离开、胜利、未选完、重复结果、跨遭遇重放都不建账；判负只建一次；
## 关趁乱仍有普通开战与败后求饶；试算与结清不动余量；三键八组合实走与构造对照（100 / 40 / 1 / 只交 A）；
## 零次按原价抵物；重复实例、换过托盘的旧价（更低也拒）；成交前后两次存读、重发、换敌，钱、余次、战斗数、成交号守恒。
extends RefCounted

const P := preload("res://core/run/faith/p07_escape_odds_practice.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")

const CH := Mod44Keys.CHAOS
const NG := Mod44Keys.NEG
const HG := Mod44Keys.HAGGLE
const COMBOS := [[], [CH], [NG], [HG], [CH, NG], [CH, HG], [NG, HG], [CH, NG, HG]]


static func _cfg(off: Array) -> Mod44Config:
	return Mod44Config.without(off)


## 一格、最轻的那件
static func _light() -> String:
	var best := ""
	for k in P.loot_keys():
		var r := P.loot_row(String(k))
		if int(r["cells"]) == 1 and (best == "" or int(r["weight"]) < int(P.loot_row(best)["weight"])):
			best = String(k)
	return best


## 第一次遭遇：付一点探头，偷一格最轻的，整理回页
static func _ready(roll: int) -> Dictionary:
	var st := Mod44Flow.open(Mod44Flow.seed_for(roll))
	var p: P07EscapeOddsPractice = st["p"]
	p.face()
	p.pay_probe(1)
	p.steal(_light())
	p.take()
	return st


## 趁乱失败或失手被迫开战，判负，持两牌、托盘只放 A（t40），开讨价
static func _to_ransom(off: Array) -> Dictionary:
	var cfg := _cfg(off)
	var st := _ready(85)
	if CH in off:
		var p0: P07EscapeOddsPractice = st["p"]
		p0.stage = "page"
		Mod44Flow.miss(st)
	else:
		Mod44Flow.escape(st, cfg, Mod44Flow.escape_look(st, cfg))
	Mod44Flow.lose(st)
	var p: P07EscapeOddsPractice = st["p"]
	p.cards = {"neg": true, "haggle": true}
	p.put("t40")
	p.haggle_on = true
	return st


static func _absent(t: TestCase) -> bool:
	if Mod44Keys.m26_present():
		return false
	t.eq(Mod44Flow.escape_look(_ready(85), _cfg([]))["why"], Mod44Keys.WHY_ABSENT, "MOD-26 不在：趁乱拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-44 · MOD-26 不在：只拒不写")
	if Mod44Keys.m26_present():
		t.check(Mod44Config.from({}).have26, "配套副本在：读到 MOD-26")
		return
	var st := _ready(85)
	var p: P07EscapeOddsPractice = st["p"]
	var before := JSON.stringify(p.to_dict())
	var cfg := _cfg([])
	t.eq([cfg.on(CH), cfg.why(CH), cfg.on(NG), cfg.on(HG)], [false, Mod44Keys.WHY_ABSENT, true, true], "趁乱不在，谈判与讨价照 MOD-37")
	t.eq([Mod44Flow.escape(st, cfg, {})["why"], Mod44Flow.settle(st, cfg)["why"]], [Mod44Keys.WHY_ABSENT, Mod44Keys.WHY_ABSENT], "提交、结清：拒")
	t.eq(JSON.stringify(p.to_dict()), before, "演练一字不动")


static func run_config(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-44 · 三键：默认开；坏值只停本项；开发覆盖只收紧；读回一致")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认全开")
	var bad := Mod44Config.from({CH: "yes", HG: 0, "zz": 1})
	t.eq([bad.why(CH), bad.on(NG), bad.why(HG)], ["bad_value", true, "invalid"], "坏值只停本项")
	t.eq(Mod44Config.from({}, {CH: false}).why(CH), "dev_off", "开发覆盖收紧趁乱")
	t.eq(Mod44Config.from_dict(bad.to_dict()).off_keys(), [CH, HG] as Array[String], "读回一致")


static func run_routes(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-44 · A1 以遭遇结果决定去向：84 离开不求饶、85 开战判负建一次账；试算结清不动余量")
	var on := _cfg([])
	var a := _ready(84)
	var pa: P07EscapeOddsPractice = a["p"]
	var left0 := pa.left
	var tk := Mod44Flow.escape_look(a, on)
	t.eq([tk["pct"], tk["why"]], [85, ""], "轻装一格有探头：85%")
	var r := Mod44Flow.escape(a, on, tk)
	t.eq([r["res"]["roll"], r["res"]["ok"], pa.stage, pa.left], [84, true, "escaped", left0], "掷 84：离开，余量不动")
	t.eq([Mod44Flow.lose(a)["why"], Mod44Flow.look(a, on)["why"], (a["books"] as Dictionary).size(), (a["fights"] as Dictionary).size()],
		["no_fight", Mod44Flow.X_NO_RANSOM, 0, 0], "离开后：不能判负、没有求饶账、没有战斗")
	t.eq([Mod44Flow.settle(a, on)["go"], pa.left], ["stay", left0], "结清：去向离开，余量不动")
	var b := _ready(85)
	var pb: P07EscapeOddsPractice = b["p"]
	var tb := Mod44Flow.escape_look(b, on)
	var rb := Mod44Flow.escape(b, on, tb)
	t.eq([rb["res"]["roll"], rb["res"]["ok"], pb.stage, (b["fights"] as Dictionary).size(), pb.left], [85, false, "fight", 1, left0], "掷 85：开战，余量不动")
	t.eq([Mod44Flow.escape(b, on, tb)["res"]["replay"], (b["fights"] as Dictionary).size(), (b["books"] as Dictionary).size()], [true, 1, 0], "重复结果：只回原判定，不建账")
	var lb := Mod44Flow.lose(b)
	t.eq([lb["ok"], pb.stage, b["books"]["1"]], [true, "ransom", {"no": 1, "left": left0, "coins": P.COINS, "price": P.PRICE}], "判负：从当时余量与钱包建一次账")
	t.eq([Mod44Flow.lose(b)["why"], pb.ransom_no], [Mod44Flow.X_BOOKED, 1], "再判负：拒，不新建")
	t.eq([Mod44Flow.settle(b, on)["ok"], Mod44Flow.settle(b, on)["why"]], [true, "mod26:settled"], "结清只一次")


static func run_no_book(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-44 · A1 胜利、未选完、跨遭遇重放都不建账；关趁乱仍有普通开战与败后求饶")
	var on := _cfg([])
	var w := _ready(85)
	Mod44Flow.escape(w, on, Mod44Flow.escape_look(w, on))
	t.eq([Mod44Flow.win(w)["ok"], Mod44Flow.lose(w)["why"], (w["books"] as Dictionary).size()], [true, "no_fight", 0], "胜利后：不建账")
	var k := Mod44Flow.open(Mod44Flow.seed_for(85))
	var pk: P07EscapeOddsPractice = k["p"]
	pk.face()
	pk.steal(_light())
	t.eq([Mod44Flow.escape_look(k, on)["why"], Mod44Flow.lose(k)["why"]], ["busy", "no_fight"], "未选完：不能试、不能判负")
	var off := _cfg([CH])
	var c := _ready(85)
	var pc: P07EscapeOddsPractice = c["p"]
	var tc := Mod44Flow.escape_look(c, off)
	t.eq([Mod44Flow.escape(c, off, tc)["why"], pc.stage], ["mod26:off", "page"], "关趁乱：不能试，留在页面")
	t.eq([Mod44Flow.miss(c)["ok"], pc.stage, Mod44Flow.lose(c)["ok"], (c["books"] as Dictionary).size()], [true, "forced", true, 1], "失手被迫开战，判负照样建账")
	var x := _to_ransom([])
	var old := Mod44Flow.escape_look(_ready(85), on)
	Mod44Flow.deal(x, on)
	var px: P07EscapeOddsPractice = x["p"]
	px.face()
	var rx := Mod44Flow.escape(x, on, old)
	t.eq([rx["ok"], px.enc_no, (x["books"] as Dictionary).size(), Mod44Flow.lose(x)["why"]], [false, 2, 1, "no_fight"], "换敌后交上一遭遇的凭据：拒，不建账")


static func run_combos(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-44 · A2 八组合实走：钱包 30、余次 2、只交 A；成交一次，守恒")
	var want := {false: {false: 60, true: 40}, true: {false: 20, true: 0}}
	for off in COMBOS:
		var cfg := _cfg(off)
		var st := _to_ransom(off)
		var p: P07EscapeOddsPractice = st["p"]
		var l := Mod44Flow.look(st, cfg)
		var cost: int = want[not HG in off][not NG in off]
		var c0 := p.coins
		var l0 := p.left
		var d := Mod44Flow.deal(st, cfg, l)
		var payable := cost <= c0
		t.eq([l["coins"], bool(d["ok"]), p.coins, p.left, p.stage, (st["deals"] as Array).size(), (st["fights"] as Dictionary).size()],
			[cost, payable, c0 - (cost if payable else 0), l0 - (int(l["use"]) if payable else 0), "paid" if payable else "ransom",
			1 if payable else 0, 1], "关 %s" % [off])
		if payable:
			var again := Mod44Flow.deal(st, cfg, l)
			t.eq([again["res"]["replay"], p.coins, (st["deals"] as Array).size()], [true, c0 - cost, 1], "关 %s：重发只回原结果" % [off])


static func run_construct(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-44 · A2 构造对照：原价 100、钱包 40、余次 1、只交 A；双开 0、仅谈判 40、仅讨价 20、双关拒；零次按原价抵物")
	var q := {"req": "k1", "price": 100, "tray": [P.tray_row("t40")], "cards": {"neg": true, "haggle": true}, "haggle_on": true}
	var rows: Array = []
	for off in [[], [HG], [NG], [NG, HG]]:
		var out := Mod37Tray.deal(M.fresh(1, 40), _cfg(off).tray, q)
		var got: Variant = String(out["why"])
		if bool(out["ok"]):
			got = int(out["res"]["coins"])
		rows.append([bool(out["ok"]), got])
	t.eq(rows, [[true, 0], [true, 40], [true, 20], [false, M.X_SHORT]], "双开 / 仅谈判 / 仅讨价 / 双关")
	var z := Mod37Tray.deal(M.fresh(0, 0), _cfg([]).tray, {"req": "k2", "price": 100, "tray": [P.tray_row("t40"), P.tray_row("t70")], "cards": {}, "haggle_on": false})
	t.eq([z["ok"], z["res"]["coins"], z["res"]["use"], z["state"]["left"]], [true, 0, 0, 0], "零次：按原价抵物，不扣次")


static func run_stale(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-44 · A2 重复实例拒；换过托盘的旧价（新价更低）也拒；关键拒；确认前不扣")
	var cfg := _cfg([])
	var st := _to_ransom([])
	var p: P07EscapeOddsPractice = st["p"]
	p.haggle_on = false
	var l := Mod44Flow.look(st, cfg)
	p.put("t70")
	var c0 := p.coins
	var r := Mod44Flow.deal(st, cfg, l)
	t.eq([r["why"], int(r["fresh"]["coins"]) < int(l["coins"]), p.coins, p.stage], [Mod44Flow.X_STALE, true, c0, "ransom"], "加放乙更便宜：旧价仍拒，附新价")
	var l2 := Mod44Flow.look(st, cfg)
	t.eq(Mod44Flow.deal(st, _cfg([NG]), l2)["why"], Mod44Flow.X_STALE, "报价后关谈判：拒")
	p.tray.append("t70")
	t.eq([Mod44Flow.look(st, cfg)["why"], Mod44Flow.deal(st, cfg)["why"], p.coins], [Mod37Tray.X_DUP, Mod37Tray.X_DUP, c0], "同一件放两次：拒")


static func run_save(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-44 · A2 成交前后两次存读、重发、换敌：钱、余次、战斗数、成交号守恒")
	var cfg := Mod44Config.from({HG: true, "zz": 1})
	var st := _to_ransom([])
	var got := Mod44Run.round_trip(st, cfg)
	got = Mod44Run.round_trip(got[0], got[1])
	var a: Dictionary = got[0]
	t.eq([Mod44Flow.facts(a), Mod44Flow.stamp(a, got[1]) == Mod44Flow.stamp(st, cfg)], [Mod44Flow.facts(st), true], "成交前读回：同账，旧报价仍有效")
	var l := Mod44Flow.look(a, got[1])
	var d := Mod44Flow.deal(a, got[1], l)
	t.check(bool(d["ok"]), "读回后成交")
	var after := Mod44Flow.facts(a)
	var b := Mod44Run.round_trip(a, got[1])
	b = Mod44Run.round_trip(b[0], b[1])
	t.eq(Mod44Flow.facts(b[0]), after, "成交后两次读回：同账")
	var again := Mod44Flow.deal(b[0], b[1], l)
	t.eq([again["res"]["replay"], Mod44Flow.facts(b[0])], [true, after], "读回后重发：只回原结果")
	var pb: P07EscapeOddsPractice = b[0]["p"]
	pb.face()
	t.eq([Mod44Flow.deal(b[0], b[1], l)["why"], Mod44Flow.lose(b[0])["why"], Mod44Flow.facts(b[0])["deals"], Mod44Flow.facts(b[0])["fights"]],
		[Mod44Flow.X_STALE, "no_fight", ["d1"], 1], "换敌后：旧成交号拒，不新建账")
	var old := Mod44Run.save(st, cfg)
	old.erase(Mod44Run.KEY)
	t.eq((Mod44Run.restore(old)[1] as Mod44Config).off_keys(), [] as Array[String], "旧档：三键默认")
