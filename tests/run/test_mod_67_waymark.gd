## MOD-67 路标行走（[Mod67Config] [Mod67Route] [Mod67Run]），全部在 T34 样例（L2-07 标准图 FULL，起点 0，持 04P2 与 04S2）上跑：
## 改 6、9 两种顺序，实走 0 → 3 → 6：两枚不同路标、总耗时 0，每步报价 = 实扣；报价不写原演练；旧报价（走过、换章、读回前）
## 不能确认；折返；关报价仍能走；同号确认只回首次。MOD-24 在（临时配测）时：关扩距拒三边意图且不耗次数，关新改星保留已成路标，
## 关路标恢复正常耗时且不追扣，首步后改键逐步对照。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_waymark.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")


static func _base() -> P07StarRerollPractice:
	return T.base(T.SM_MAIN)


static func _chg(p: P07StarRerollPractice, cfg: Mod67Config, rec: Dictionary, id: int, far: bool) -> Dictionary:
	return Mod67Route.change(p, cfg, rec, {"req": "c%d_%d" % [id, rec["done"].size()], "id": id, "far": far})


static func _walk(p: P07StarRerollPractice, cfg: Mod67Config, rec: Dictionary, to: int) -> Dictionary:
	return Mod67Route.step(p, cfg, rec, {"req": "s%d_%d" % [to, rec["done"].size()], "stamp": Mod67Route.stamp(p), "to": to})


static func _reload(p: P07StarRerollPractice) -> P07StarRerollPractice:
	return P.restore(JSON.parse_string(JSON.stringify(p.to_dict())))


static func run_config(t: TestCase) -> void:
	t.begin("MOD-67 · 配置：未设置开；false 关；坏值只停本项；原演练不在 = absent；未知键留；MOD-24 键交给它")
	t.check(Mod67Keys.present(), "L2-07 演练在")
	t.eq(Mod67Config.from({}).off_keys(), [] as Array[String], "默认全开")
	var bad := Mod67Config.from({"route.quote": 2, "zz": 1})
	t.eq([bad.reasons[Mod67Keys.QUOTE], bad.unknown], ["invalid", {"zz": 1}], "坏值只停本项，未知键原样留")
	t.eq(Mod67Config.from({}, false).reasons[Mod67Keys.QUOTE], "absent", "原演练不在：absent")
	var back := Mod67Config.from_dict(Mod67Config.from({"route.quote": false, "arrive.marker": false}).to_dict())
	t.eq([back.on(Mod67Keys.QUOTE), back.raw.has("arrive.marker")], [false, true], "读回一致，MOD-24 键原样保留")
	if Mod67Keys.m24_present():
		t.eq([back.has24(), back.pending()], [true, {}], "MOD-24 在：交给它解析")
	else:
		t.eq(back.pending(), {"arrive.marker": Mod67Keys.WHY_ABSENT}, "MOD-24 不在：它的键记为待接")


static func run_main(t: TestCase) -> void:
	t.begin("MOD-67 · A1 改 6、9 两种顺序，实走 0 → 3 → 6：两枚不同路标、总耗时 0，报价 = 实扣")
	var cfg := Mod67Config.from({})
	for order in [[[6, false], [9, true]], [[9, true], [6, false]]]:
		var p := _base()
		var rec := Mod67Route.fresh_rec()
		for c in order:
			t.eq(_chg(p, cfg, rec, int(c[0]), bool(c[1]))["ok"], true, "改 %d" % int(c[0]))
		var before := p.to_dict()
		var q := Mod67Route.quote(p, cfg, [3, 6])
		t.eq(p.to_dict(), before, "报价只读：原演练一字不变")
		var marks: Array = (q["steps"] as Array).map(func(r: Dictionary) -> int: return int(r["marker"]))
		t.eq([q["reach"], q["total"], marks.size(), marks[0] != marks[1], marks.has(6) and marks.has(9)], [true, 0, 2, true, true], "%s：报价两步各 0、两枚不同路标" % str(order))
		var s1 := _walk(p, cfg, rec, 3)
		t.eq([s1["ok"], s1["same"], s1["actual"]["time"], s1["actual"]["marker"], s1["after"]["markers"].size()], [true, true, 0, marks[0], 1], "首步：报价 = 实扣，只用一枚、另一枚留着")
		var s2 := _walk(p, cfg, rec, 6)
		t.eq([s2["same"], s2["actual"]["marker"], p.here(), p.travel().clock.total], [true, marks[1], 6, 0], "次步：用另一枚，到 6，总耗时 0")
	var one := _base()
	var r1 := Mod67Route.fresh_rec()
	_chg(one, cfg, r1, 6, false)
	var q1 := Mod67Route.quote(one, cfg, [3, 6])
	t.eq([q1["total"], (q1["steps"] as Array).map(func(r: Dictionary) -> int: return int(r["time"]))], [1, [0, 1]], "只改 6：先 0 后 1")
	var none := Mod67Route.quote(_base(), cfg, [3, 6])
	t.eq([none["total"], none["markers"]], [2, []], "没有路标：两步共 2")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-67 · 旧报价、换章、读回、折返、走不通、同号、关报价")
	var cfg := Mod67Config.from({})
	var p := _base()
	var rec := Mod67Route.fresh_rec()
	_chg(p, cfg, rec, 6, false)
	_chg(p, cfg, rec, 9, true)
	var st0 := Mod67Route.stamp(p)
	var s1 := Mod67Route.step(p, cfg, rec, {"req": "w1", "stamp": st0, "to": 3})
	var dup := Mod67Route.step(p, cfg, rec, {"req": "w1", "stamp": st0, "to": 3})
	t.eq([dup["replay"], p.here(), p.travel().clock.total, p.markers().size()], [true, 3, 0, 1], "同号确认：回首次回执，不再走、不再扣")
	var old := Mod67Route.step(p, cfg, rec, {"req": "w2", "stamp": st0, "to": 6})
	t.eq([old["why"], p.here()], ["stale", 3], "走过后的旧报价：不能确认")
	# 每步后读回两次（演练 + 本层）
	var p2 := _reload(_reload(p))
	var back := Mod67Run.round_trip(cfg, rec)
	back = Mod67Run.round_trip(back[0], back[1])
	t.eq([Mod67Route.brief(p2)["here"], Mod67Route.brief(p2)["markers"].size()], [3, 1], "读回：在 3、剩一枚")
	var s2 := _walk(p2, back[0], back[1], 6)
	t.eq([s2["same"], s2["actual"]["time"], p2.travel().clock.total], [true, 0, 0], "读回后第二步照样用掉、耗时 0")
	t.eq(Mod67Route.step(p2, back[0], back[1], {"req": "w1", "stamp": "x", "to": 3})["replay"], true, "读回后同号：首次回执")
	# 折返
	var b := _base()
	var rb := Mod67Route.fresh_rec()
	_chg(b, cfg, rb, 6, false)
	var qb := Mod67Route.quote(b, cfg, [2, 0])
	var w1 := _walk(b, cfg, rb, 2)
	var w2 := _walk(b, cfg, rb, 0)
	t.eq([(qb["steps"] as Array).map(func(r: Dictionary) -> int: return int(r["time"])), [w1["actual"]["time"], w2["actual"]["time"]], w1["actual"]["marker"], w2["actual"]["marker"], w2["same"]],
		[[1, 0], [1, 0], -1, 6, true], "折返 0 → 2 → 0：离远花 1 不消耗，接近才用、花 0；逐步 = 报价")
	# 走不通、走到原地
	var nb := _base()
	var qn := Mod67Route.quote(nb, cfg, [6])
	var wn := _walk(nb, cfg, Mod67Route.fresh_rec(), 6)
	t.eq([qn["reach"], qn["steps"][0]["why"], wn["ok"], wn["why"], nb.here(), nb.travel().clock.total], [false, "no_road", false, "no_road", 0, 0], "0 直接到 6：报价与实走同为 no_road，不动")
	# 换章
	var c := _base()
	var rc := Mod67Route.fresh_rec()
	_chg(c, cfg, rc, 6, false)
	var stc := Mod67Route.stamp(c)
	Mod67Route.next_chapter(c, cfg)
	var wc := Mod67Route.step(c, cfg, rc, {"req": "n1", "stamp": stc, "to": 3})
	t.eq([wc["why"], c.markers().size(), c.left()], ["stale", 0, 2], "换章：旧报价作废，路标失效，次数回到 2")
	t.eq(Mod67Route.quote(c, cfg, [3])["total"], 1, "新章第一步照常 1")
	# 关报价仍能走
	var off := Mod67Config.from({"route.quote": false})
	var o := _base()
	var ro := Mod67Route.fresh_rec()
	_chg(o, off, ro, 6, false)
	var qo := Mod67Route.quote(o, off, [3])
	var wo := _walk(o, off, ro, 3)
	t.eq([qo["ok"], qo["why"], wo["ok"], wo["quoted"], wo["actual"]["time"]], [false, "disabled", true, {}, 0], "关报价：不报价，路照走，路标照用")
	t.eq(Mod67Route.step(o, off, ro, {"stamp": "x", "to": 6})["why"], "no_request", "没有请求号：拒绝")
	t.eq((Mod67Run.restore({})[0] as Mod67Config).off_keys(), [] as Array[String], "旧档：全开")
	# 每步报价与实扣的战斗点标记一致
	var f := _base()
	var rf := Mod67Route.fresh_rec()
	for to in [3, 6]:
		var qq := Mod67Route.quote(f, cfg, [to])
		var ww := _walk(f, cfg, rf, to)
		t.eq(qq["steps"][0]["fight"], ww["actual"]["fight"], "走到 %d：报价与实走的进战斗点标记一致" % to)


static func run_mod24(t: TestCase) -> void:
	t.begin("MOD-67 · 接 MOD-24：关扩距、关新改星、关路标、首步后改键（MOD-24 不在 = 原演练）")
	if not Mod67Keys.m24_present():
		var p0 := _base()
		var r0 := Mod67Route.fresh_rec()
		var near := _chg(p0, Mod67Config.from({"reroll.far": false}), r0, 9, false)
		t.eq([near["ok"], near["why"], p0.left()], [false, "needs_far", 2], "MOD-24 不在：三边目标不带扩距照原演练拒绝，不耗次数")
		return
	var far_off := Mod67Config.from({"reroll.far": false})
	var p := _base()
	var rec := Mod67Route.fresh_rec()
	var r := _chg(p, far_off, rec, 9, true)
	t.eq([r["ok"], r["why"], p.left(), p.markers().size()], [false, "disabled", 2, 0], "关扩距：三边意图被拒，不耗次数、不给路标")
	t.eq(_chg(p, far_off, rec, 6, false)["ok"], true, "关扩距：两边目标照改")
	var full := Mod67Config.from({})
	var q := _base()
	var rq := Mod67Route.fresh_rec()
	_chg(q, full, rq, 6, false)
	_chg(q, full, rq, 9, true)
	var no_start := Mod67Config.from({"reroll.start": false})
	var x := _chg(q, no_start, rq, 5, false)
	var qs := Mod67Route.quote(q, no_start, [3, 6])
	t.eq([x["why"], q.markers().size(), qs["total"]], ["disabled", 2, 0], "关新改星：不能再改，已成两枚路标照留、报价照 0")
	var no_mark := Mod67Config.from({"arrive.marker": false})
	var qm := Mod67Route.quote(q, no_mark, [3, 6])
	t.eq([(qm["steps"] as Array).map(func(rr: Dictionary) -> int: return int(rr["time"])), qm["markers"].size()], [[1, 1], 2], "关路标：报价恢复正常耗时 1 / 1，路标冻结")
	var m1 := _walk(q, full, rq, 3)
	t.eq([m1["actual"]["time"], q.markers().size()], [0, 1], "首步（路标开）：0，用掉一枚")
	var q6 := Mod67Route.quote(q, no_mark, [6])
	var m2 := _walk(q, no_mark, rq, 6)
	t.eq([q6["steps"][0]["time"], m2["actual"]["time"], m2["same"], q.markers().size(), q.travel().clock.total], [1, 1, true, 1, 1], "首步后关路标：第二步报价 1 = 实扣 1，剩一枚冻结")
	var after := Mod67Route.quote(q, full, [3])
	t.eq([q.travel().clock.total, after["ok"]], [1, true], "再开路标：已走的不追扣、不补退（时钟仍 1）")
	var both := Mod67Config.from({"route.quote": false, "arrive.marker": false})
	t.eq(both.off_keys(), ["route.quote", "arrive.marker"] as Array[String], "交叉关闭：各自列出")
