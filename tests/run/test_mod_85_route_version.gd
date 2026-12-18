## MOD-85 路标报价与地图版本绑定（[Mod85Route]）：凭据绑定趟、图修订、路径、位置、路标余量、次数与有效配置；报价与实走仍是 MOD-67。
## 核：同日志长度不同边、同位不同路标、报价后改配置、读旧档：MOD-67 的戳认为一样，本层拒绝且不扣；重报后只扣本步；
## 已走段不追扣不退款；过期路标不恢复；拒绝日志、重复提交、跨章与途中进战斗点；只有关报价时可不带凭据普通行走；两轮存读。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_waymark.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const G := preload("res://core/run/mod_85/mod85_route.gd")


static func _base() -> P07StarRerollPractice:
	return T.base(T.SM_MAIN)


static func _chg(p: P07StarRerollPractice, cfg: Mod67Config, st: Dictionary, id: int, far: bool) -> Dictionary:
	return Mod67Route.change(p, cfg, st["rec"], {"req": "c%d_%d" % [id, (st["rec"]["done"] as Dictionary).size()], "id": id, "far": far})


static func _copy(p: P07StarRerollPractice) -> P07StarRerollPractice:
	return P.restore(JSON.parse_string(JSON.stringify(p.to_dict())))


## 报价并走第一步
static func _go(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config, path: Array, req: String) -> Dictionary:
	var q := G.quote(st, p, cfg, path)
	return G.step(st, p, cfg, {"req": req, "ticket": q["ticket"], "path": path})


static func run_same_length(t: TestCase) -> void:
	var cfg := Mod67Config.from({})
	var a := _base()
	var b := _base()
	var sa := G.fresh("T1")
	var sb := G.fresh("T1")
	for to in [3, 0, 2, 0]:
		_go(sa, a, cfg, [to], "a%d_%d" % [to, (sa["to"] as Dictionary).size()])
	for to in [2, 0, 3, 0]:
		_go(sb, b, cfg, [to], "b%d_%d" % [to, (sb["to"] as Dictionary).size()])
	t.eq([a.here(), b.here(), Mod67Route.stamp(a) == Mod67Route.stamp(b), G.rev(a) != G.rev(b)], [0, 0, true, true],
		"same log length, different edges: MOD-67's stamp is the same, the revision is not")
	var qa := G.quote(sa, a, cfg, [3])
	var c0 := b.travel().clock.total
	var r := G.step(sb, b, cfg, {"req": "x", "ticket": qa["ticket"], "path": [3]})
	t.eq([r["ok"], r["why"], b.here(), b.travel().clock.total, (r["fresh"] as Dictionary).has("ticket")], [false, G.X_STALE, 0, c0, true],
		"the other branch's ticket: refused, nothing charged, a fresh quote attached")
	var ok := G.step(sb, b, cfg, {"req": "x", "ticket": r["fresh"]["ticket"], "path": [3]})
	t.eq([ok["ok"], b.travel().clock.total - c0, int(ok["actual"]["time"])], [true, int(ok["actual"]["time"]), int(r["fresh"]["total"])], "re-quoted: only this step is charged")


static func run_markers(t: TestCase) -> void:
	var cfg := Mod67Config.from({})
	var a := _base()
	var b := _base()
	var sa := G.fresh("T1")
	var sb := G.fresh("T1")
	t.eq(_chg(a, cfg, sa, 6, false)["ok"], true, "a: waymark on 6")
	t.eq(_chg(b, cfg, sb, 9, true)["ok"], true, "b: waymark on 9")
	t.eq([Mod67Route.stamp(a) == Mod67Route.stamp(b), G.parts(sa, a, cfg, [3])["markers"], G.parts(sb, b, cfg, [3])["markers"]], [true, [6], [9]],
		"same place, same log length, different waymarks")
	var qa := G.quote(sa, a, cfg, [3])
	var r := G.step(sb, b, cfg, {"req": "y", "ticket": qa["ticket"], "path": [3]})
	t.eq([r["why"], b.markers().size(), b.travel().clock.total], [G.X_STALE, 1, 0], "a's ticket on b: refused, b's waymark untouched")


static func run_cfg_and_save(t: TestCase) -> void:
	var on := Mod67Config.from({})
	var p := _base()
	var st := G.fresh("T1")
	_chg(p, on, st, 6, false)
	var q := G.quote(st, p, on, [3, 6])
	var later := Mod67Config.from({"arrive.marker": false})
	var r := G.step(st, p, later, {"req": "k", "ticket": q["ticket"], "path": [3, 6]})
	t.eq([r["why"], p.here(), p.markers().size()], [G.X_STALE, 0, 1], "config changed after the quote: refused, nothing used")
	var save := p.to_dict()
	var s1 := _go(st, p, on, [3, 6], "w1")
	t.eq([s1["ok"], s1["rest"], p.here()], [true, [6], 3], "first step walked; the rest needs a new quote")
	var q2 := G.quote(st, p, on, [6])
	var old := P.restore(JSON.parse_string(JSON.stringify(save)))
	var r2 := G.step(st, old, on, {"req": "w2", "ticket": q2["ticket"], "path": [6]})
	t.eq([r2["why"], old.here(), old.travel().clock.total], [G.X_STALE, 0, 0], "old save read back: the newer ticket refused, nothing charged")
	var stale := G.step(st, p, on, {"req": "w3", "ticket": q["ticket"], "path": [3, 6]})
	t.eq([stale["why"], p.here()], [G.X_STALE, 3], "the first ticket after its step: refused")
	var c0 := p.travel().clock.total
	var s2 := G.step(st, p, on, {"req": "w3", "ticket": q2["ticket"], "path": [6]})
	t.eq([s2["ok"], p.here(), p.travel().clock.total - c0, int(s2["actual"]["time"])], [true, 6, int(s2["actual"]["time"]), int(q2["total"])],
		"re-quoted second step: charged once, the walked part neither charged again nor refunded")


static func run_edges(t: TestCase) -> void:
	var on := Mod67Config.from({})
	var p := _base()
	var st := G.fresh("T1")
	_chg(p, on, st, 6, false)
	var q := G.quote(st, p, on, [3])
	var s := G.step(st, p, on, {"req": "d", "ticket": q["ticket"], "path": [3]})
	var again := G.step(st, p, on, {"req": "d", "ticket": "x", "path": [3]})
	var other := G.step(st, p, on, {"req": "d", "ticket": "x", "path": [6]})
	t.eq([again["replay"], again["actual"], other["why"], p.here()], [true, s["actual"], G.X_OTHER, 3], "same request: the first receipt; same id elsewhere: refused")
	# 拒绝日志
	var qn := G.quote(st, p, on, [9])
	var rv := G.rev(p)
	var no := G.step(st, p, on, {"req": "n", "ticket": qn["ticket"], "path": [9]})
	t.eq([no["ok"], no["why"], G.rev(p) != rv], [false, "no_road", true], "a refused step logs: the revision moves")
	t.eq(G.step(st, p, on, {"req": "n2", "ticket": qn["ticket"], "path": [9]})["why"], G.X_STALE, "after the refusal log the old ticket is stale")
	# 途中进战斗点
	var f := _base()
	var sf := G.fresh("T1")
	var qf := G.quote(sf, f, on, [3, 6])
	var w := G.step(sf, f, on, {"req": "f1", "ticket": qf["ticket"], "path": [3, 6]})
	var fought := bool(w["actual"]["fight"])
	t.eq(G.step(sf, f, on, {"req": "f2", "ticket": qf["ticket"], "path": [6]})["why"], G.X_STALE, "after a step (fight %s) the route is quoted again" % str(fought))
	# 跨章：过期路标不恢复
	var c := _base()
	var sc := G.fresh("T1")
	_chg(c, on, sc, 6, false)
	var qc := G.quote(sc, c, on, [3])
	Mod67Route.next_chapter(c, on)
	var rc := G.step(sc, c, on, {"req": "c1", "ticket": qc["ticket"], "path": [3]})
	t.eq([rc["why"], c.markers().size(), (rc["fresh"]["markers"] as Array)], [G.X_STALE, 0, []], "next chapter: old ticket refused, the lapsed waymark stays gone")
	# 关报价：普通行走不带凭据
	var off := Mod67Config.from({"route.quote": false})
	var o := _base()
	var so := G.fresh("T1")
	var wo := G.step(so, o, off, {"req": "o1", "to": 3})
	t.eq([wo["ok"], o.here(), G.quote(so, o, off, [6])["ok"]], [true, 3, false], "quote off: plain walk without a ticket, no quote")
	t.eq(G.step(so, o, on, {"req": "o2", "to": 6})["why"], G.X_PATH, "quote on: a walk needs a quoted path")
	t.eq(G.step(so, o, on, {"to": 6})["why"], Mod67Route.X_NO_REQ, "no request id: refused")


static func run_trip_and_save(t: TestCase) -> void:
	var on := Mod67Config.from({})
	var p := _base()
	var st := G.fresh("T1")
	var q := G.quote(st, p, on, [3])
	var other := G.fresh("T2")
	t.eq(G.step(other, p, on, {"req": "t", "ticket": q["ticket"], "path": [3]})["why"], G.X_STALE, "another trip: refused")
	G.step(st, p, on, {"req": "t", "ticket": q["ticket"], "path": [3]})
	var back := G.from_dict(JSON.parse_string(JSON.stringify(G.to_dict(G.from_dict(JSON.parse_string(JSON.stringify(G.to_dict(st))))))))
	var p2 := _copy(_copy(p))
	var rep := G.step(back, p2, on, {"req": "t", "ticket": "x", "path": [3]})
	t.eq([rep["replay"], p2.here(), G.ticket(back, p2, on, [6]) == G.ticket(st, p, on, [6])], [true, 3, true], "two read-backs: same request replays, the same ticket")
