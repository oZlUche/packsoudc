## MOD-35 08P4 遇敌率修正开关（[Mod35Config] [Mod35Risk] [Mod35Run]），全部在 L2-12 原预查服务与真实普通搜索曲线上跑：
## 默认全开与原 p4_cut / chance 一致；同一 k 下未查 / 甲乙各一件再查乙另一槽 / 三件各一次 = 10 / 8 / 7，关修正都回 10；
## 两把同名剑分开计、回看不加、08P2 双槽只计一件、非法槽不扣；关修正照常预查与鉴定、记录与余次不动；资格关时新查与写入式回看都拒、
## 已有结果只读、不删已查事实；
## 预览不推进、不抽敌；已结算搜索不重掷；无牌；换章；开关切换前后重新预览；两次存读。
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")


static func _cfg(off: Array) -> Mod35Config:
	return Mod35Config.without(off)


static func _k10() -> int:
	var c := R.curve()
	for k in c.size():
		if is_equal_approx(c[k], 10.0):
			return k
	return -1


static func _run(cards: Array, acts: Array) -> P07AppraiserCheckPractice:
	var p := P.open(cards)
	for a in acts:
		p.check(p.uid_of(String(a[0])), a[1])
	return p


static func _pct(p: P07AppraiserCheckPractice, cfg: Mod35Config, k: int) -> int:
	return int(round(float(Mod35Risk.preview(p, cfg, k)["now"])))


static func run_config(t: TestCase) -> void:
	t.begin("MOD-35 · 配置：未设置开；false 关；非布尔只停本项；原服务不在 = absent")
	t.check(Mod35Keys.present(), "L2-12：预查服务在")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认开")
	t.eq(Mod35Config.from({"search.p4_cut": "no", "zz": 1}).reasons[Mod35Keys.CUT], "invalid", "坏值只停本项")
	t.eq(Mod35Config.from({}, false).reasons[Mod35Keys.CUT], "absent", "原服务不在")
	t.eq(Mod35Config.from_dict(Mod35Config.from({"search.p4_cut": false}).to_dict()).off_keys(), ["search.p4_cut"] as Array[String], "读回一致")


static func run_ten_eight_seven(t: TestCase) -> void:
	t.begin("MOD-35 · 同一 k（基值 10%）：未查 10、甲乙各一件再查乙另一槽 8、三件各一次 7；关修正都回 10")
	var k := _k10()
	t.check(k >= 0, "真实曲线里有 10%% 的那一次（k = %d）" % k)
	var on := _cfg([])
	var off := _cfg([Mod35Keys.CUT])
	var rows := [["未查", []], ["甲乙各一件再查乙另一槽", [["sw_a", [0]], ["sw_b", [0]], ["sw_b", [1]]]], ["三件各一次", [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]]]]
	var got: Array = []
	var got_off: Array = []
	for row in rows:
		var p := _run([R.P4], row[1])
		got.append(_pct(p, on, k))
		got_off.append(_pct(p, off, k))
		t.eq(float(Mod35Risk.preview(p, on, k)["now"]), p.chance(k), "%s：开着与原演练 chance(k) 一致" % row[0])
	t.eq([got, got_off], [[10, 8, 7], [10, 10, 10]], "10 / 8 / 7；关修正 10 / 10 / 10")
	var p2 := _run([R.P4], rows[1][1])
	t.eq([Mod35Risk.counted(p2).size(), p2.left(), Mod35Risk.preview(p2, off, k)["counted"]], [2, 0, 2], "关修正：计入件数、余次照原记录")


static func run_counting(t: TestCase) -> void:
	t.begin("MOD-35 · 计件照原：同名两把剑分开计、回看不加、08P2 双槽只计一件、非法槽不扣")
	var on := _cfg([])
	var p := _run([R.P4], [["sw_a", [0]], ["sw_a", [0]]])
	t.eq([Mod35Risk.cut(p, on), p.left()], [1, 2], "回看：不加、不扣")
	var q := _run([R.P4, R.P2], [["sw_b", [0, 1]]])
	t.eq([Mod35Risk.cut(q, on), q.left()], [1, 2], "08P2 一次看两槽：只计一件、扣一次")
	var bad := P.open([R.P4])
	var w := Mod35Risk.check(bad, bad.uid_of("sw_a"), [9])
	t.eq([w != "", bad.left(), Mod35Risk.cut(bad, on)], [true, 3, 0], "非法槽：拒，不扣")
	var two := _run([R.P4], [["sw_a", [0]], ["sw_b", [0]]])
	t.eq(Mod35Risk.cut(two, on), 2, "同名两把剑：两件")


static func run_off_keeps(t: TestCase) -> void:
	t.begin("MOD-35 · 关修正：照常预查与鉴定，记录与余次不动；预览的 p4 读 0；再开按原记录")
	var off := _cfg([Mod35Keys.CUT])
	var p := P.open([R.P4])
	var look := Mod35Risk.check_look(p, off, p.uid_of("sw_a"), [0])
	t.eq([look["why"], look["cost"], look["p4"]], ["", 1, {"from": 0, "to": 0}], "预查预览照原（耗 1），修正读 0")
	t.eq(Mod35Risk.check(p, p.uid_of("sw_a"), [0]), "", "预查照常")
	t.eq([p.left(), Mod35Risk.cut(p, off), Mod35Risk.cut(p, _cfg([]))], [2, 0, 1], "余次 2；关着 0，再开 1")
	var raw := P.open([R.P4])
	raw.check(raw.uid_of("sw_a"), [0])
	t.eq(JSON.stringify(p.to_dict()), JSON.stringify(raw.to_dict()), "记录与原服务逐字一致")
	t.eq(p.appraise(p.uid_of("sw_a"), 0), raw.appraise(raw.uid_of("sw_a"), 0), "鉴定资格照原")


static func run_gate(t: TestCase) -> void:
	t.begin("MOD-35 · 预查资格（MOD-22 输入）关着：新查、写入式回看都拒；已有结果只读显示；本章已查事实照算修正")
	var on := _cfg([])
	var p := _run([R.P4], [["sw_a", [0]]])
	var g := {"check": false}
	var before := JSON.stringify(p.to_dict())
	t.eq([Mod35Risk.check(p, p.uid_of("sw_b"), [0], g), p.left()], [Mod35Risk.X_CHECK_OFF, 2], "新预查：拒，不扣")
	t.eq(Mod35Risk.check_look(p, on, p.uid_of("sw_b"), [0], g)["why"], Mod35Risk.X_CHECK_OFF, "新预查预览同样拒")
	t.eq([Mod35Risk.check(p, p.uid_of("sw_a"), [0], g), p.left()], [Mod35Risk.X_CHECK_OFF, 2], "回看确认：拒（会写记录）")
	var look := Mod35Risk.check_look(p, on, p.uid_of("sw_a"), [0], g)
	var raw := p.check_look(p.uid_of("sw_a"), [0])
	t.eq([look["why"], look["again"], look["read_only"], look["cost"], look["rows"]], ["", true, true, 0, raw["rows"]], "回看预览：已有结果只读显示")
	t.eq(JSON.stringify(p.to_dict()), before, "record、acts、余次逐字不变")
	t.eq(Mod35Risk.cut(p, on), 1, "已查一件照算")
	t.eq(Mod35Risk.check_look(p, on, p.uid_of("sw_a"), [0])["read_only"], false, "资格开着：不是只读")
	t.eq([Mod35Risk.check(p, p.uid_of("sw_a"), [0]), p.left(), Mod35Risk.cut(p, on)], ["", 2, 1], "资格开着：回看照原（不扣不加）")


## 资格关着的一次尝试：确认被拒、演练逐字不变；回 [预览 why, read_only]
static func _try_off(t: TestCase, p: P07AppraiserCheckPractice, key: String, slots: Array, tag: String) -> Array:
	var g := {"check": false}
	var before := JSON.stringify(p.to_dict())
	var cut0 := Mod35Risk.cut(p, _cfg([]))
	var look := Mod35Risk.check_look(p, _cfg([]), p.uid_of(key), slots, g)
	t.eq(Mod35Risk.check(p, p.uid_of(key), slots, g), Mod35Risk.X_CHECK_OFF, tag + "：确认拒")
	t.eq([JSON.stringify(p.to_dict()) == before, Mod35Risk.cut(p, _cfg([]))], [true, cut0], tag + "：record、acts、余次、修正不变")
	return [look["why"], look["read_only"]]


static func run_gate_cases(t: TestCase) -> void:
	t.begin("MOD-35 · 资格关着逐项：同件同槽、同件另一槽、换章、同名异件、两轮读回；随机流不动")
	var p := _run([R.P4], [["sw_b", [0]]])
	t.eq(_try_off(t, p, "sw_b", [0], "同件同槽"), ["", true], "同件同槽：只读显示")
	t.eq(_try_off(t, p, "sw_b", [1], "同件另一槽"), [Mod35Risk.X_CHECK_OFF, false], "同件另一槽：新查拒")
	t.eq(_try_off(t, p, "sw_b", [0, 1], "同件含新槽"), [Mod35Risk.X_CHECK_OFF, false], "含未看过的槽：新查拒")
	t.eq(_try_off(t, p, "sw_a", [0], "同名异件"), [Mod35Risk.X_CHECK_OFF, false], "同名另一把剑：新查拒")
	t.eq(p.next_chapter(), "", "换章")
	t.eq(_try_off(t, p, "sw_b", [0], "换章看上一章的槽"), ["", true], "换章：上一章的结果只读显示")
	t.eq(_try_off(t, p, "kite", [1], "换章新件"), [Mod35Risk.X_CHECK_OFF, false], "换章：新查拒")
	var cfg := _cfg([])
	var back := Mod35Run.round_trip(p, cfg, Mod35Risk.fresh_rec())
	back = Mod35Run.round_trip(back[0], back[1], back[2])
	var q: P07AppraiserCheckPractice = back[0]
	t.eq(JSON.stringify(q.to_dict()), JSON.stringify(p.to_dict()), "两轮读回：演练一致")
	t.eq(_try_off(t, q, "sw_b", [0], "读回同件同槽"), ["", true], "读回后：只读显示")
	t.eq(_try_off(t, q, "sw_b", [1], "读回另一槽"), [Mod35Risk.X_CHECK_OFF, false], "读回后：新查拒")
	var ctl := _run([R.P4], [["sw_b", [0]]])
	ctl.next_chapter()
	t.eq(JSON.stringify(q.to_dict()), JSON.stringify(ctl.to_dict()), "与没试过的对照逐字一致")
	t.eq([q.appraise(q.uid_of("sw_b"), 0), q.appraise_look(q.uid_of("sw_b"), 0)], [ctl.appraise(ctl.uid_of("sw_b"), 0), ctl.appraise_look(ctl.uid_of("sw_b"), 0)], "鉴定随机流与对照一致")
	t.eq(JSON.stringify(q.to_dict()), JSON.stringify(ctl.to_dict()), "鉴定后记录与对照一致")


static func run_preview_settle(t: TestCase) -> void:
	t.begin("MOD-35 · 预览不推进不抽敌；已结算搜索不重掷；无牌；换章；切换前后重新预览")
	var k := _k10()
	var on := _cfg([])
	var off := _cfg([Mod35Keys.CUT])
	var p := _run([R.P4], [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]])
	var before := JSON.stringify(p.to_dict())
	for i in 5:
		Mod35Risk.preview(p, on, k)
	t.eq(JSON.stringify(p.to_dict()), before, "预览五次：演练逐字不变")
	var rec := Mod35Risk.fresh_rec()
	var s := Mod35Risk.settle(rec, p, on, "s1", k, 8)
	t.eq([s["res"]["met"], int(round(float(s["res"]["pct"])))], [false, 7], "7% 下掷 8：没遇敌")
	var again := Mod35Risk.settle(s["rec"], p, off, "s1", k, 8)
	t.eq([again["replay"], again["res"]["met"], int(round(float(again["res"]["pct"])))], [true, false, 7], "关修正后同号重发：回原结果，不重掷")
	var s2 := Mod35Risk.settle(again["rec"], p, off, "s2", k, 8)
	t.eq([s2["res"]["met"], int(round(float(s2["res"]["pct"])))], [true, 10], "关修正后新的一次：10% 下掷 8 遇敌")
	var none := _run([], [["sw_a", [0]]])
	t.eq([_pct(none, on, k), Mod35Risk.preview(none, on, k)["held"]], [10, false], "无 08P4：10%")
	p.next_chapter()
	t.eq([_pct(p, on, k), p.left()], [10, 3], "换章：本章没查，10%，余次 3")
	var q := _run([R.P4], [["sw_a", [0]]])
	t.eq([_pct(q, on, k), _pct(q, off, k), _pct(q, on, k)], [9, 10, 9], "开 → 关 → 开：每次重新预览照当时开关")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-35 · 两次存读：演练、开关、已结算搜索一致；旧档无 mod35 = 全开")
	var k := _k10()
	var cfg := _cfg([Mod35Keys.CUT])
	var p := _run([R.P4], [["sw_a", [0]], ["sw_b", [0]]])
	var s := Mod35Risk.settle(Mod35Risk.fresh_rec(), p, cfg, "s1", k, 3)
	var got := Mod35Run.round_trip(p, cfg, s["rec"])
	got = Mod35Run.round_trip(got[0], got[1], got[2])
	t.eq([JSON.stringify((got[0] as P07AppraiserCheckPractice).to_dict()) == JSON.stringify(p.to_dict()), (got[1] as Mod35Config).off_keys()], [true, cfg.off_keys()], "演练与开关读回")
	var r := Mod35Risk.settle(got[2], got[0], _cfg([]), "s1", k, 3)
	t.eq([r["replay"], r["res"]["met"]], [true, true], "读回后同号：原结果（10% 下掷 3 遇敌），不重掷")
	t.eq((Mod35Run.restore({"practice": p.to_dict()})[1] as Mod35Config).off_keys(), [] as Array[String], "旧档：全开")
