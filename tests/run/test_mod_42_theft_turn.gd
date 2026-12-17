## MOD-42 偷取报价与选物共用一次提交（[Mod42Config] [Mod42Turn] [Mod42Run]），在 L2-15 E1 原池上跑。
## 本支不含 MOD-28：只核不在时只拒不写；配套副本（#1866 db9e05648 的 core/run/mod_28/）在时跑全部：
## 三键八组合同一首件、首手 100 / 第二手 90 或 70 / 第三手 40、掷 89 两路各扣一次、旧单拒、关预告不改抽取扣费、
## 锁定的同一手关键后仍可选原件、空池、同名异件、失手、重发、两次读回。
extends RefCounted

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const T := preload("res://core/run/faith/p07_trial_casework.gd")

const COMBOS := [[], [Mod42Keys.EYE], [Mod42Keys.MARK], [Mod42Keys.CASE], [Mod42Keys.EYE, Mod42Keys.MARK],
	[Mod42Keys.EYE, Mod42Keys.CASE], [Mod42Keys.MARK, Mod42Keys.CASE], [Mod42Keys.EYE, Mod42Keys.MARK, Mod42Keys.CASE]]


static func _s(sd: int = -1) -> Dictionary:
	return Mod42Turn.fresh(2, true, true, 1, sd)


static func _uid(k: String) -> int:
	return int(k.get_slice("#", 1))


## 偷一手并拿第一件
static func _hand(s: Dictionary, cfg: Mod42Config) -> Array:
	var r := Mod42Turn.steal(s, cfg, Mod42Turn.quote(s, cfg))
	var st: Dictionary = r["state"]
	if bool(r["ok"]) and bool(r["res"]["hit"]):
		st = Mod42Turn.pick(st, int(r["res"]["hand"]), _uid(String((r["res"]["offer"] as Array)[0])))["state"]
	return [st, r]


## MOD-28 不在：本项只核报价拒（配套副本里跑全部）
static func _absent(t: TestCase) -> bool:
	if Mod42Keys.m28_present():
		return false
	t.eq(Mod42Turn.quote(_s(), Mod42Config.from({}))["why"], Mod42Keys.WHY_ABSENT, "MOD-28 不在：报价拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-42 · MOD-28 不在：只拒不写")
	if Mod42Keys.m28_present():
		t.check(Mod42Config.from({}).have28, "配套副本在：读到 MOD-28")
		return
	var cfg := Mod42Config.from({})
	var s := _s()
	var r := Mod42Turn.steal(s, cfg)
	t.eq([cfg.on(Mod42Keys.EYE), cfg.why(Mod42Keys.MARK), cfg.on(Mod42Keys.CASE)], [false, Mod42Keys.WHY_ABSENT, true], "眼力 / 预告不在，踩点照 MOD-39")
	t.eq([r["ok"], r["why"], r["state"] == s], [false, Mod42Keys.WHY_ABSENT, true], "提交：拒，状态不变")
	t.eq(Mod42Turn.pick(s, 1, 11)["why"], Mod42Keys.WHY_ABSENT, "选物：拒")


static func run_config(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-42 · 三键：默认开；坏值只停本项；开发覆盖只收紧；读回一致")
	t.eq(Mod42Config.from({}).off_keys(), [] as Array[String], "默认全开")
	var bad := Mod42Config.from({Mod42Keys.EYE: "yes", "zz": 1})
	t.eq([bad.why(Mod42Keys.EYE), bad.on(Mod42Keys.MARK), bad.on(Mod42Keys.CASE)], ["bad_value", true, true], "坏值只停眼力")
	t.eq(Mod42Config.from({}, {Mod42Keys.MARK: false}).why(Mod42Keys.MARK), "dev_off", "开发覆盖收紧预告")
	t.eq(Mod42Config.from({Mod42Keys.CASE: false}, {Mod42Keys.CASE: true}).on(Mod42Keys.CASE), false, "开发设置不打开踩点")
	t.eq(Mod42Config.from_dict(bad.to_dict()).off_keys(), [Mod42Keys.EYE] as Array[String], "读回一致")


static func run_first_hand(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-42 · A2 首手：八组合同一首件，眼力给一或两件、预告可见、成功率互不改变，只扣一次")
	var firsts := {}
	for off in COMBOS:
		var cfg := Mod42Config.without(off)
		var s := _s()
		var q := Mod42Turn.quote(s, cfg)
		var r := Mod42Turn.steal(s, cfg, q)
		var st: Dictionary = r["state"]
		var eye_on: bool = not Mod42Keys.EYE in off
		var mark_on: bool = not Mod42Keys.MARK in off
		var first := String((r["res"]["offer"] as Array)[0])
		firsts[first] = true
		var tier := String(P.entry(Mod39Steal.pool_of(s), first)["tier"])
		t.eq([q["pct"], q["shown"], r["res"]["shown"], q["mark_tier"] == tier, q["mark_tier"] == "", r["res"]["pay"], st["left"],
			(st["turns"] as Array).size(), (Mod39Steal.pool_of(st)["offers"] as Dictionary).size(), Mod39Steal.pool_of(st)["ver"]],
			[100, 2 if eye_on else 1, 2 if eye_on else 1, mark_on, not mark_on, 1, 2, 1, 1, 1], "关 %s" % [off])
		if not mark_on:
			t.eq(q["mark_why"], "mod28:mark_off", "关预告：内部原因 mark_off")
	t.eq(firsts.size(), 1, "八组合首件相同")


static func run_hands(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-42 · A2 首手到第三手：100 / 第二手开 90 关 70 / 第三手 40，余量 3 → 0")
	for off in COMBOS:
		var cfg := Mod42Config.without(off)
		var s := _s()
		var pcts: Array = []
		for i in 3:
			pcts.append(int(Mod42Turn.quote(s, cfg)["pct"]))
			s = _hand(s, cfg)[0]
		var case_on: bool = not Mod42Keys.CASE in off
		t.eq([pcts, s["left"], (s["turns"] as Array).size(), (Mod39Steal.pool_of(s)["taken"] as Array).size()],
			[[100, 90 if case_on else 70, 40], 0, 3, 2], "关 %s" % [off])
	var e := Mod42Turn.steal(_hand(_hand(_hand(_s(), Mod42Config.from({}))[0], Mod42Config.from({}))[0], Mod42Config.from({}))[0], Mod42Config.from({}))
	t.eq([e["why"], e["state"]["left"]], [H.X_LEFT, 0], "余量用完：次数不够，不扣")


static func run_roll89(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-42 · A2 第二手掷 89：开踩点 90 中、关 70 失手，两路都只扣一次")
	var sd := T.seed_for_roll(89)
	t.check(sd >= 0, "有掷 89 的种子")
	var rows: Array = []
	for off in [[], [Mod42Keys.CASE], [Mod42Keys.EYE], [Mod42Keys.EYE, Mod42Keys.CASE]]:
		var cfg := Mod42Config.without(off)
		var s: Dictionary = _hand(_s(sd), cfg)[0]
		var r := Mod42Turn.steal(s, cfg, Mod42Turn.quote(s, cfg))
		var st: Dictionary = r["state"]
		rows.append([r["res"]["roll"], r["res"]["pct"], r["res"]["hit"], r["res"]["pay"], st["left"], (r["res"]["offer"] as Array).size(),
			(st["turns"] as Array).size()])
	t.eq(rows, [[89, 90, true, 1, 1, 2, 2], [89, 70, false, 1, 1, 0, 2], [89, 90, true, 1, 1, 1, 2], [89, 70, false, 1, 1, 0, 2]],
		"掷、率、中否、扣、余量、候选数、本层回执数")


static func run_stale(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-42 · A1 旧单：换敌、换批、换余量、眼力或份数变化拒，不掷不扣；只关预告不改抽取或扣费")
	var cfg := Mod42Config.from({})
	var s: Dictionary = _hand(_s(), cfg)[0]
	var q := Mod42Turn.quote(s, cfg)
	var cases := {
		"case_off": [s, Mod42Config.without([Mod42Keys.CASE])],
		"eye_off": [s, Mod42Config.without([Mod42Keys.EYE])],
		"eye_lost": [s.merged({"eye": false}, true), cfg],
		"left": [s.merged({"left": 1}, true), cfg],
	}
	var away: Dictionary = Mod42Turn.face(s, "E2")["state"]
	cases["face_back"] = [Mod42Turn.face(away, "E1")["state"], cfg]
	var other: Dictionary = s.duplicate(true)
	other["pool"]["batch"] = "s1:R1:m1:E1:loot2"
	cases["batch"] = [other, cfg]
	for k in cases:
		var st: Dictionary = cases[k][0]
		var r := Mod42Turn.steal(st, cases[k][1], q)
		t.eq([r["why"], r["res"]["pay"], r["state"] == st, (r["res"]["fresh"] as Dictionary).has("stamp")], [Mod42Turn.X_STALE, 0, true, true], k)
	var a := Mod42Turn.steal(s, cfg, q)
	var b := Mod42Turn.steal(s, Mod42Config.without([Mod42Keys.MARK]), q)
	t.eq([b["ok"], b["res"]["offer"] == a["res"]["offer"], b["res"]["roll"] == a["res"]["roll"], b["state"]["left"] == a["state"]["left"]],
		[true, true, true, true], "只关预告：同一抽取、同一掷、同样扣一次")


static func run_locked(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-42 · A1 锁定：已判定同号按首次回执，关键后仍可选原件，不再扣")
	var cfg := Mod42Config.from({})
	var s: Dictionary = _hand(_s(), cfg)[0]
	var q := Mod42Turn.quote(s, cfg)
	var r := Mod42Turn.steal(s, cfg, q)
	var st: Dictionary = r["state"]
	var off := Mod42Config.without(Mod42Keys.ORDER)
	var again := Mod42Turn.steal(st, off, q)
	t.eq([again["ok"], again["res"]["replay"], again["res"]["offer"], again["state"]["left"]], [true, true, r["res"]["offer"], st["left"]],
		"全关后同号：原两件候选，不扣")
	t.eq(Mod42Turn.resend(st)["res"]["replay"], true, "原样重发：回原结果")
	var second := String((r["res"]["offer"] as Array)[1])
	var p := Mod42Turn.pick(st, 2, _uid(second))
	t.eq([p["ok"], (p["res"]["left_in_pool"] as Array).size(), p["state"]["left"]], [true, 1, st["left"]], "关键后选原第二件：另一件留池")
	t.eq(Mod42Turn.pick(p["state"], 2, _uid(second))["res"]["replay"], true, "同件再选：重放")
	t.eq(Mod42Turn.pick(p["state"], 2, _uid(String((r["res"]["offer"] as Array)[0])))["why"], H.X_PICKED, "已选过：不能换")


static func run_edges(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-42 · A2 空池、同名异件、失手、换敌后的旧手")
	var cfg := Mod42Config.from({})
	var e := Mod42Turn.fresh(2, true, true, 1, -1, [])
	var r := Mod42Turn.steal(e, cfg)
	t.eq([r["why"], r["state"]["left"], (r["state"]["turns"] as Array).size(), P.known_empty(Mod39Steal.pool_of(r["state"]))],
		[H.X_EMPTY, 3, 0, true], "空池：不付、不掷、不记回执，记已知无货")
	var one := Mod42Config.without([Mod42Keys.EYE])
	var h1 := Mod42Turn.steal(_s(), one)
	var got := String((h1["res"]["offer"] as Array)[0])
	var twin := 12 if _uid(got) == 11 else 11
	t.eq(Mod42Turn.pick(h1["state"], 1, twin)["why"], H.X_NOT_OFFERED, "同名异件（短剑 11 / 12）：按实例号，未给的拒")
	t.eq(Mod42Turn.pick(h1["state"], 1, _uid(got))["ok"], true, "给的那件：可选")
	var cfg_off := Mod42Config.without([Mod42Keys.CASE])
	var m := Mod42Turn.steal(_hand(_s(T.seed_for_roll(89)), cfg_off)[0], cfg_off)
	t.eq([m["res"]["hit"], m["res"]["pay"], m["state"]["left"], Mod42Turn.pick(m["state"], 2, 11)["why"]], [false, 1, 1, H.X_MISSED],
		"失手：扣一次，不能选")
	var away: Dictionary = Mod42Turn.face(_hand(_s(), cfg)[0], "E2")["state"]
	t.eq(Mod42Turn.pick(away, 1, 11)["why"], Mod42Turn.X_NO_TURN, "换敌后选 E1 的旧手：拒")
	var old_q := Mod42Turn.quote(h1["state"], one)
	var hq: Dictionary = (h1["state"]["turns"] as Array)[0]
	var back: Dictionary = Mod42Turn.face(Mod42Turn.face(Mod42Turn.pick(h1["state"], 1, _uid(got))["state"], "E2")["state"], "E1")["state"]
	t.eq(Mod42Turn.steal(back, one, {"req": hq["req"]})["why"], Mod42Turn.X_STALE, "跨遭遇拿首手旧号：拒")
	t.eq(Mod42Turn.steal(back, one, old_q)["why"], Mod42Turn.X_STALE, "跨遭遇的旧报价：拒")


static func run_save(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-42 · 两次读回：池、余量、本层回执、三键（含坏值）；读回后重发与选物")
	var cfg := Mod42Config.from({Mod42Keys.EYE: "yes", Mod42Keys.CASE: true})
	var s: Dictionary = _hand(_s(T.seed_for_roll(89)), cfg)[0]
	var r := Mod42Turn.steal(s, cfg, Mod42Turn.quote(s, cfg))
	var got := Mod42Run.round_trip(r["state"], cfg)
	got = Mod42Run.round_trip(got[0], got[1])
	var back: Dictionary = got[0]
	t.eq([Mod42Turn.facts(back) == Mod42Turn.facts(r["state"]), JSON.stringify(back["turns"]) == JSON.stringify(r["state"]["turns"]),
		(got[1] as Mod42Config).why(Mod42Keys.EYE), back["eye"], back["left"]], [true, true, "bad_value", true, 1], "读回一致")
	var again := Mod42Turn.resend(back)
	t.eq([again["res"]["replay"], again["state"]["left"]], [true, 1], "读回后重发：原回执，不扣")
	var k := String((r["res"]["offer"] as Array)[0])
	t.eq(Mod42Turn.pick(back, 2, _uid(k))["ok"], true, "读回后按首次回执选物")
	var old := Mod42Run.save(s, Mod42Config.from({}))
	old.erase(Mod42Run.KEY)
	t.eq((Mod42Run.restore(old)[1] as Mod42Config).off_keys(), [] as Array[String], "旧档：三键按默认")
