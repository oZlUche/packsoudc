## MOD-55 轻步实持与假退共用背包开场：[Mod55PackFeint] 从 MOD-46 的一份背包与账本构造 MOD-49 输入，固定方案与逐击只走 49。
## A1：额外轻步只交一次、固有层不重复；趟号字符串 → 整数（不同非数字趟号不并成一个）；49 路径不调 46 的 confirm / hit；
## 无 MOD-34 保留 46 普通开战，假退明确不可用、不改成普通。
## A2：开战后升级、选牌、跳过、换包、换趟都拒且账本不动；战中新到的升级机会留到回背包，重发不重复；T24 换轻 3 → 4 份 40 → 45；
## T22 必闪 B、D 后 E 掷 44 闪、45 中；只关躲藏 25（5 层）、只关轻步 25（1 层）；改供选不撤旧份数；同重换件、改键、换趟拒旧单。
## MOD-31 / 34 / 49 是临时配测，不在时整组跳过。
extends RefCounted

const P := preload("res://core/run/mod_55/mod55_pack_feint.gd")
const G := preload("res://core/run/mod_46/mod46_light_growth.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const T := preload("res://core/run/faith/p07_trial_loadhide.gd")

const BASE := {"stamina": 4, "stamina_max": 10}


static func _ready(t: TestCase) -> bool:
	if not (P.has49() and G.present() and ResourceLoader.exists("res://core/run/mod_34/mod34_feint_rules.gd")):
		t.skip("MOD-31 / MOD-34 / MOD-49 not present (temporary test files)")
		return false
	return true


static func _grow(s0: Dictionary, n: int, tag: String = "up") -> Dictionary:
	var s: Dictionary = s0
	for i in n:
		var id := "%s%d" % [tag, i]
		s = P.open_up(s, G.config31({}), id)["state"]
		s = P.pick(s, G.config31({}), id, G.CARD, "req:" + id)["state"]
	return s


static func _swapped(n: int) -> Dictionary:
	return _grow(P.swap_light(P.fresh("sv1", "run1", "trip-a", true, BASE))["state"], n)


## T22 四事件（B、D 可闪，原取样 99）+ E（可闪，取样给定）
static func _events(e_roll: int) -> Array:
	return [{"id": "T22-A", "kind": D.F_DOT, "segments": 1, "loss": 2}, {"id": "T22-B", "kind": D.F_HIT, "segments": 3, "loss": 9, "roll": 99},
		{"id": "T22-C", "kind": D.F_UNDODGEABLE, "segments": 1, "loss": 4}, {"id": "T22-D", "kind": D.F_HIT, "segments": 1, "loss": 6, "roll": 99},
		{"id": "T22-E", "kind": D.F_HIT, "segments": 1, "loss": 6, "roll": e_roll}]


static func _locked(s0: Dictionary, cfg: Variant, choice: String) -> Dictionary:
	var s: Dictionary = P.choose(s0, cfg, choice)["state"]
	return P.fix(s, cfg, P.ticket(s, cfg))


## 没有 MOD-34 时的配置（49 在，34 当作不在）
static func _cfg_no34() -> Variant:
	var c: Variant = P.config({})
	c.ready34 = false
	c.res34 = {}
	return c


static func run_input(t: TestCase) -> void:
	if not _ready(t):
		return
	var cfg: Variant = P.config({})
	var s3 := _swapped(3)
	var s4 := _grow(s3, 1, "more")
	t.eq([P.held(s4)["light"], P.held(s4)["hide"], P.held(s4)["feint"]], [4, true, true], "held from the one ledger and bag")
	var a := P.start_of(s3, cfg)
	var b := P.start_of(s4, cfg)
	t.eq([int(a["pct"]), int(b["pct"]), int(b["layers"]), int(b["extra_layers"])], [40, 45, 5, 4], "T24 swapped: 3 copies 40, 4 copies 45 (own layer once)")
	var lk := _locked(s4, cfg, P.FEINT)
	t.eq([bool(lk["ok"]), int(lk["res"]["layers"]), int(lk["res"]["pct"]), int(lk["res"]["sure"])], [true, 5, 45, 2], "feint fixed through 49: 5 layers, 45, two sure")
	t.eq([String(lk["state"]["path"]), (lk["state"]["s46"]["locked"] as Dictionary).is_empty()], ["49", true], "49 is the only entry: 46 confirm not called")
	# 趟号
	var tb: Dictionary = P.new_trip(s4, "trip-b")["state"]
	var tc: Dictionary = P.new_trip(tb, "trip-c")["state"]
	t.eq(tc["trips"], {"trip-a": 1, "trip-b": 2, "trip-c": 3}, "non-numeric trips get different numbers")
	t.eq(int(P.ticket(tc, cfg)["t49"]["trip"]), 3, "the ticket carries the trip number")
	t.eq(String(P.ticket(tc, cfg)["trip_raw"]), "trip-c", "and the original trip id")


static func run_no34(t: TestCase) -> void:
	if not _ready(t):
		return
	var c: Variant = _cfg_no34()
	var s := _swapped(4)
	t.eq(P.options(s, c), [P.PLAIN], "no MOD-34: only the plain fight")
	var f := P.choose(s, c, P.FEINT)
	t.eq([bool(f["ok"]), String(f["why"]), String(f["state"]["choice"])], [false, P.WHY_NO_FEINT, P.PLAIN], "feint refused as unavailable, not turned into plain")
	var forced := s.duplicate(true)
	forced["choice"] = P.FEINT
	t.eq(String(P.fix(forced, c, P.ticket(forced, c))["why"]), P.WHY_NO_FEINT, "a feint plan reaching fix without MOD-34: refused")
	var lk := _locked(s, c, P.PLAIN)
	t.eq([bool(lk["ok"]), String(lk["state"]["path"]), int(lk["res"]["pct"])], [true, "46", 45], "plain fight kept on 46")
	var h := P.send(lk["state"], {"id": "e1", "roll": 44, "loss": 6})
	t.eq([bool(h["res"]["dodged"]), int(h["res"]["next"])], [true, 30], "46 hit: 44 dodges at 45, next 30")


static func run_events(t: TestCase) -> void:
	if not _ready(t):
		return
	var cfg: Variant = P.config({})
	for c in [[44, true], [45, false]]:
		var lk := _locked(_swapped(4), cfg, P.FEINT)
		var s: Dictionary = lk["state"]
		var srcs: Array = []
		var last: Dictionary = {}
		for ev in _events(int(c[0])):
			var r := P.send(s, ev)
			s = r["state"]
			last = r["res"]
			srcs.append(String(last["src"]))
		t.eq(srcs, [D.SRC_SKIP, D.SRC_SURE, D.SRC_SKIP, D.SRC_SURE, D.SRC_CHANCE if c[1] else D.SRC_ROLL_MISS], "E roll %d: B, D sure" % int(c[0]))
		t.eq([bool(last["dodged"]), int(last["pct"]), int(last["loss"])], [c[1], 45, 0 if c[1] else 6], "E roll %d at 45" % int(c[0]))
	var lo := P.start_of(_swapped(4), P.config({G.K.HIDE_KEY: false}))
	var ll := P.start_of(_swapped(4), P.config({G.K.LIGHT_KEY: false}))
	t.eq([int(lo["pct"]), int(lo["layers"]), int(ll["pct"]), int(ll["layers"])], [25, 5, 25, 1], "hide off 25 with 5 layers; light off 25 with 1")


static func run_lock(t: TestCase) -> void:
	if not _ready(t):
		return
	var cfg: Variant = P.config({})
	var s0 := _swapped(3)
	var s1: Dictionary = P.open_up(s0, G.config31({}), "open1")["state"]
	var lk := _locked(s1, cfg, P.FEINT)
	var st: Dictionary = lk["state"]
	var ledger: Dictionary = st["s46"]["ledger"]
	var whys := [String(P.open_up(st, G.config31({}), "x")["why"]), String(P.pick(st, G.config31({}), "open1", G.CARD, "r")["why"]),
		String(P.skip(st, "open1")["why"]), String(P.toggle(st, T.U_B)["why"]), String(P.swap_light(st)["why"]), String(P.switch(st, T.S_SWAPPED)["why"]),
		String(P.new_trip(st, "trip-b")["why"]), String(P.choose(st, cfg, P.PLAIN)["why"])]
	t.eq(whys, [P.WHY_IN_FIGHT, P.WHY_IN_FIGHT, P.WHY_IN_FIGHT, P.WHY_IN_FIGHT, P.WHY_IN_FIGHT, P.WHY_IN_FIGHT, P.WHY_IN_FIGHT, P.WHY_IN_FIGHT], "in a fight: upgrade, pick, skip, bag, trip, plan all refused")
	t.eq(st["s46"]["ledger"], ledger, "ledger untouched")
	var o1: Dictionary = P.offer(st, "late1")["state"]
	var o2 := P.offer(o1, "late1")
	t.eq([o2["state"]["pending"], bool(o2["res"]["kept"])], [["late1"], false], "a new upgrade chance kept once, a resent receipt adds nothing")
	var back := P.end_fight(o2["state"])
	t.eq([back["res"]["ready"], int(back["state"]["scene"])], [["late1"], 2], "back in the bag: the chance is ready, next scene")
	var opened := P.open_up(back["state"], G.config31({}), "late1")
	t.eq([bool(opened["ok"]), opened["state"]["ready_ups"]], [true, []], "and opens now")
	var p1 := P.pick(opened["state"], G.config31({}), "late1", G.CARD, "rl")
	t.eq(P.light(p1["state"]), 4, "picked after the fight: 4 copies")


static func run_stale(t: TestCase) -> void:
	if not _ready(t):
		return
	var cfg: Variant = P.config({})
	var s: Dictionary = P.choose(_swapped(3), cfg, P.FEINT)["state"]
	var tk := P.ticket(s, cfg)
	var sw: Dictionary = P.swap_light(P.switch(s, T.S_SWAPPED)["state"])["state"]
	t.eq([T.weight(sw["s46"]["trial"]) == T.weight(s["s46"]["trial"]), String(P.fix(sw, cfg, tk)["why"])], [true, "mod49:stale"], "same weight, other piece: stale")
	t.eq(String(P.fix(s, P.config({G.K.HIDE_KEY: false}), tk)["why"]), "mod49:stale", "fight key changed: stale")
	t.eq(String(P.fix(P.new_trip(s, "trip-b")["state"], cfg, tk)["why"]), P.WHY_STALE, "trip changed: stale")
	var off: Dictionary = P.open_up(s, G.config31({"card.light_step": false}), "y")["state"]
	t.eq([P.light(off), bool(P.fix(off, cfg, tk)["ok"])], [3, true], "offer key alone: copies kept, ticket stands")
	t.eq(String(P.fix(_grow(s, 1, "z"), cfg, tk)["why"]), "mod49:stale", "copies changed: stale")
