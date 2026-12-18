## MOD-114：多步路线报价续接与途中遇敌（大地试摆的真实演练地图，经 MOD-67 / MOD-85 实走）。
## 图（SM_MAIN）：0 起点 → 2 搜索 → 4 商店 → 8 搜索（无战斗）；0 → 3 问号 → 6 战斗 → 9 休息。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_waymark.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const G := preload("res://core/run/mod_85/mod85_route.gd")
const R := preload("res://core/run/mod_114/mod114_resume.gd")


static func _base() -> P07StarRerollPractice:
	return T.base(T.SM_MAIN)


static func _copy(p: P07StarRerollPractice) -> P07StarRerollPractice:
	return P.restore(JSON.parse_string(JSON.stringify(p.to_dict())))


static func run_three_steps(t: TestCase) -> void:
	var cfg := Mod67Config.from({})
	var p := _base()
	var st := R.fresh("T1")
	var pl := R.plan(st, p, cfg, [2, 4, 8])
	t.check(bool(pl["ok"]), "planned")
	var total := int(pl["quote"]["total"])
	t.eq(p.here(), 0, "planning does not move")
	var c0 := p.travel().clock.total
	var s1 := R.go(st, p, cfg, "a1")
	t.check(bool(s1["ok"]) and p.here() == 2 and not bool(s1["paused"]), "step 1")
	t.check(bool(s1["next"]["ok"]) and bool(s1["next"]["auto"]), "rest re-quoted automatically, unchanged")
	t.eq(p.here(), 2, "auto re-quote does not move")
	var again := R.go(st, p, cfg, "a1")
	t.check(bool(again["replay"]) and p.here() == 2, "same req: replay, no move")
	var s2 := R.go(st, p, cfg, "a2")
	var s3 := R.go(st, p, cfg, "a3")
	t.check(bool(s2["ok"]) and bool(s3["ok"]) and p.here() == 8, "three steps walked")
	t.eq(p.travel().clock.total - c0, total, "time spent = first quote total")
	t.eq(int(s1["actual"]["time"]) + int(s2["actual"]["time"]) + int(s3["actual"]["time"]), total, "each step charged once")
	t.check((st["plan"] as Dictionary).is_empty(), "arrived: plan closed")
	t.eq(String(R.go(st, p, cfg, "a4")["why"]), R.X_NONE, "nothing left to walk")


static func run_save_mid_route(t: TestCase) -> void:
	var cfg := Mod67Config.from({})
	var p := _base()
	var st := R.fresh("T1")
	R.plan(st, p, cfg, [2, 4, 8])
	R.go(st, p, cfg, "b1")
	var st2 := R.from_dict(JSON.parse_string(JSON.stringify(R.to_dict(st))))
	var p2 := _copy(p)
	t.check(bool(R.next(st2, p2, cfg)["auto"]), "round 1: rest re-quoted after reload")
	t.check(bool(R.go(st2, p2, cfg, "b2")["ok"]) and p2.here() == 4, "round 1: walk on")
	var st3 := R.from_dict(JSON.parse_string(JSON.stringify(R.to_dict(st2))))
	var p3 := _copy(p2)
	t.check(bool(R.go(st3, p3, cfg, "b2")["replay"]) and p3.here() == 4, "round 2: same req replays")
	t.check(bool(R.go(st3, p3, cfg, "b3")["ok"]) and p3.here() == 8, "round 2: arrive")
	# 旧档：读回走之前的存档，余程不覆盖
	var old := _copy(_base())
	t.eq(String(R.next(st2, old, cfg)["why"]), R.X_MOVED, "old save: stale rest dropped")
	t.check((st2["plan"] as Dictionary).is_empty(), "stale plan cleared")


static func run_fight_pause(t: TestCase) -> void:
	var cfg := Mod67Config.from({})
	var p := _base()
	var st := R.fresh("T1")
	R.plan(st, p, cfg, [3, 6, 9])
	var paused := false
	var n := 0
	while not paused and n < 3:
		var r := R.go(st, p, cfg, "f%d" % n)
		t.check(bool(r["ok"]), "step %d" % n)
		paused = bool(r["paused"])
		n += 1
	t.check(paused and (p.here() == 6 or p.here() == 3), "paused at a fight node (%d)" % p.here())
	var here := p.here()
	var c0 := p.travel().clock.total
	t.eq(String(R.go(st, p, cfg, "x")["why"]), R.X_FIGHT, "in fight: no walk")
	t.eq(String(R.next(st, p, cfg)["why"]), R.X_FIGHT, "in fight: no quote")
	t.eq(String(R.plan(st, p, cfg, [7])["why"]), R.X_FIGHT, "in fight: no re-plan")
	t.eq(String(R.accept(st)["why"]), R.X_FIGHT, "in fight: no accept")
	t.eq(String(R.walk(st, p, cfg, "x", 7)["why"]), R.X_FIGHT, "in fight: no plain walk")
	t.check(p.here() == here and p.travel().clock.total == c0, "nothing moved in fight")
	var back := R.fight_done(st, p, cfg)
	t.check(bool(back["ok"]) or bool(back.get("arrived", false)), "after fight: route re-checked from here")
	# 遇敌后改路：去 7
	var to := 7 if p.here() == 6 else 6
	t.check(bool(R.plan(st, p, cfg, [to])["ok"]), "re-planned after fight")
	t.check(bool(R.go(st, p, cfg, "g1")["ok"]) and p.here() == to, "walked the new route")


static func run_diff_and_chapter(t: TestCase) -> void:
	var cfg := Mod67Config.from({})
	var p := _base()
	var st := R.fresh("T1")
	R.plan(st, p, cfg, [2, 0, 1])
	R.go(st, p, cfg, "d1")
	var ch := Mod67Route.change(p, cfg, st["m85"]["rec"], {"req": "star", "id": 1, "far": false})
	t.check(bool(ch["ok"]), "waymark on 1 after the quote")
	var nx := R.next(st, p, cfg)
	t.eq(String(nx["why"]), R.X_DIFF, "rest changed (waymark makes 2 -> 0 cheaper): diff handed back")
	t.check(nx.has("diff") and nx["diff"]["was"] != nx["diff"]["now"], "diff shows old vs new")
	var c0 := p.travel().clock.total
	t.eq(String(R.go(st, p, cfg, "d2")["why"]), R.X_DIFF, "old confirmation not reused")
	t.eq(p.travel().clock.total, c0, "no charge")
	t.check(bool(R.accept(st)["ok"]), "accept new quote")
	var m0 := p.markers().size()
	var a := R.go(st, p, cfg, "d2")
	t.check(bool(a["ok"]) and p.here() == 0 and int(a["actual"]["marker"]) == 1, "walked with the new quote, waymark used")
	t.eq(int(a["actual"]["time"]), int(nx["quote"]["steps"][0]["time"]), "charged the new quote's time")
	t.eq(m0 - p.markers().size(), 1, "waymark settled once")
	t.eq(int(R.go(st, p, cfg, "d2")["actual"]["marker"]), 1, "replay returns the same receipt")
	t.eq(m0 - p.markers().size(), 1, "replay does not settle again")
	var b := R.go(st, p, cfg, "d3")
	t.check(bool(b["ok"]) and p.here() == 1, "last step walked (changed node: %s)" % str(b["paused"]))
	if bool(b["paused"]):
		t.check(bool(R.fight_done(st, p, cfg).get("arrived", false)), "after the fight at the end: arrived")
	t.check((st["plan"] as Dictionary).is_empty(), "plan closed at the destination")
	# 换章
	var c := _base()
	var sc := R.fresh("T1")
	R.plan(sc, c, cfg, [2, 4])
	Mod67Route.next_chapter(c, cfg)
	t.eq(String(R.go(sc, c, cfg, "c1")["why"]), R.X_CHAPTER, "next chapter: rest dropped")
	t.eq(c.here(), 0, "no move")
	t.eq(String(R.next(sc, c, cfg)["why"]), R.X_NONE, "plan gone")


static func run_quote_off_and_moved(t: TestCase) -> void:
	var off := Mod67Config.from({"route.quote": false})
	var p := _base()
	var st := R.fresh("T1")
	t.eq(String(R.plan(st, p, off, [2, 4])["why"]), R.X_QUOTE, "quote off: no plan")
	t.check(bool(R.walk(st, p, off, "w1", 2)["ok"]) and p.here() == 2, "quote off: plain walk still works")
	var on := Mod67Config.from({})
	var q := _base()
	var sq := R.fresh("T1")
	R.plan(sq, q, on, [2, 4, 8])
	var side := G.quote(sq["m85"], q, on, [3])
	t.check(bool(G.step(sq["m85"], q, on, {"req": "side", "ticket": side["ticket"], "path": [3]})["ok"]), "walked elsewhere by hand")
	t.eq(String(R.go(sq, q, on, "m1")["why"]), R.X_MOVED, "stale rest does not override current position")
	t.eq(q.here(), 3, "stays where the player went")
	R.plan(sq, q, on, [0])
	t.eq(String(R.go(sq, q, on, "side")["why"]), R.X_OTHER, "request id used elsewhere: refused")
