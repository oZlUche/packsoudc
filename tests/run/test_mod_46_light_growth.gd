## MOD-46 升级持牌到轻步开场：[Mod46LightGrowth] 用 MOD-31 升级真拿到的轻步份数 + T24 真实背包算开场。
## A1：供选只看 card.light_step，开场额外层只看 dodge.light_step，常驻只看 dodge.hide；关供选后旧选项拒、可改选或跳过；
## 关效果仍可选牌加份；同一请求重发不加份；T24 固定四份只作对照。
## A2：换轻、持躲藏、常驻 20，三份到四份 40 → 45；只关轻步 25（一层）、只关躲藏 25（五层），掷 0 后下一击 20 / 10；
## 零份、七份封顶不再供选、无躲藏、三键八组；确认前换货、换趟、份数、有效战斗键变化拒旧单，单改供选不拒；
## 开战后只重放快照；锁着时升级新开、选择、跳过都拒、已成交只读重放，战后领第四份下场 45；新场次重读，逐击不碰账本。
## MOD-31 与原账本是临时配测（#1859），不在时整组跳过。
extends RefCounted

const G := preload("res://core/run/mod_46/mod46_light_growth.gd")
const K := preload("res://core/run/mod_33/mod33_dodge_keys.gd")
const T := preload("res://core/run/faith/p07_trial_loadhide.gd")

const OFFER := "card.light_step"


static func _res(hide: bool = true, light: bool = true) -> Dictionary:
	return K.resolve({K.HIDE_KEY: hide, K.LIGHT_KEY: light})


static func _cfg(offer: bool = true) -> Variant:
	return G.config31({} if offer else {OFFER: false})


## 连开 n 次升级，每次都拿轻步
static func _grow(s0: Dictionary, n: int, tag: String = "up") -> Dictionary:
	var s: Dictionary = s0
	for i in n:
		var id := "%s%d" % [tag, i]
		s = G.open_up(s, _cfg(), id)["state"]
		s = G.pick(s, _cfg(), id, G.CARD, "req:" + id)["state"]
	return s


static func _swapped(n: int) -> Dictionary:
	return _grow(G.swap_light(G.fresh("run1", "trip1"))["state"], n)


static func _ready(t: TestCase) -> bool:
	if not G.present():
		t.skip("MOD-31 / action ledger not present (temporary test files from #1859)")
		return false
	return true


static func run_offer(t: TestCase) -> void:
	if not _ready(t):
		return
	var s := G.fresh("run1", "trip1")
	t.eq(G.copies(s), 0, "fresh: zero copies")
	var o := G.open_up(s, _cfg(), "u0")
	t.check((o["res"]["offer"] as Array).has(G.CARD), "offer on: light step offered")
	var p := G.pick(o["state"], _cfg(), "u0", G.CARD, "r0")
	t.eq([bool(p["ok"]), G.copies(p["state"])], [true, 1], "pick: one copy")
	var again := G.pick(p["state"], _cfg(), "u0", G.CARD, "r0")
	t.eq([bool(again["ok"]), G.copies(again["state"]), again["state"]["ledger"]], [true, 1, p["state"]["ledger"]], "same request again: same result, no copy added")
	var other := G.pick(p["state"], _cfg(), "u0", G.CARD, "r0b")
	t.eq([bool(other["ok"]), G.copies(other["state"])], [false, 1], "another request on a done upgrade: refused")
	# 关供选：新开的不给，已持不动
	var off := G.open_up(p["state"], _cfg(false), "u1")
	t.eq([(off["res"]["offer"] as Array).has(G.CARD), (off["res"]["off"] as Dictionary).has(G.CARD), G.copies(off["state"])], [false, true, 1], "offer off: not offered, held copy kept")
	# 开着时开的升级，关供选后旧选项拒，可改选或跳过
	var u2 := G.open_up(p["state"], _cfg(), "u2")
	var refused := G.pick(u2["state"], _cfg(false), "u2", G.CARD, "r2")
	t.eq([bool(refused["ok"]), refused["state"]["ledger"] == u2["state"]["ledger"]], [false, true], "offer turned off: old option refused, nothing changed")
	var alt := G.pick(u2["state"], _cfg(false), "u2", "momentum", "r2b")
	t.eq([bool(alt["ok"]), G.copies(alt["state"])], [true, 1], "pick another card instead")
	t.eq(bool(G.skip(u2["state"], "u2")["ok"]), true, "or skip")
	# 关效果：仍可选、份数照加，开场无额外层
	var res := _res(true, false)
	var u3 := G.open_up(p["state"], _cfg(), "u3")
	var p3 := G.pick(u3["state"], _cfg(), "u3", G.CARD, "r3")
	t.eq([bool(p3["ok"]), G.copies(p3["state"]), int(G.start(res, p3["state"])["layers"])], [true, 2, 1], "effect off: card still taken, copies 2, only the own layer")


static func run_start(t: TestCase) -> void:
	if not _ready(t):
		return
	var s3 := _swapped(3)
	var s4 := _grow(s3, 1, "more")
	var on := _res()
	var a := G.start(on, s3)
	var b := G.start(on, s4)
	t.eq([int(a["hide"]), int(a["layers"]), int(a["pct"])], [20, 4, 40], "swapped, hide 20, three copies: 40")
	t.eq([int(b["hide"]), int(b["layers"]), int(b["pct"])], [20, 5, 45], "four copies: 45")
	var lo := G.start(_res(true, false), s4)
	var ho := G.start(_res(false, true), s4)
	t.eq([int(lo["pct"]), int(lo["layers"]), int(lo["extra_layers"])], [25, 1, 0], "light effect off: 25, own layer only")
	t.eq([int(ho["pct"]), int(ho["layers"]), int(ho["hide"])], [25, 5, 0], "hide off: 25 with five layers")
	t.eq(int(G.start(_res(false, false), s4)["pct"]), 5, "both off: 5")
	# T24 固定四份只作对照：零份的账本仍按零份算
	var s0: Dictionary = G.swap_light(G.fresh("run1", "trip1"))["state"]
	t.eq([int(G.start(on, s0)["layers"]), int(G.compare(on, s0)["layers"])], [1, 5], "zero copies: 1 layer; the fixed four is comparison only")
	# 无躲藏
	var nh := _grow(G.swap_light(G.fresh("run1", "trip1", T.S_BASE, false))["state"], 4)
	t.eq([int(G.start(on, nh)["hide"]), int(G.start(on, nh)["pct"])], [0, 25], "no hide card: 0 standing")
	# 七份封顶，不再供选
	var s7 := _swapped(7)
	t.eq([G.copies(s7), int(G.start(on, s7)["layers"]), int(G.start(on, s7)["pct"])], [7, 8, 60], "seven copies: 8 layers, 60")
	var o8 := G.open_up(s7, _cfg(), "cap")
	t.eq((o8["res"]["offer"] as Array).has(G.CARD), false, "seven copies: no longer offered")


static func run_next_hit(t: TestCase) -> void:
	if not _ready(t):
		return
	var s4 := _swapped(4)
	var cases := [[_res(true, false), 25, 20, 0], [_res(false, true), 25, 10, 2]]
	for c in cases:
		var res: Dictionary = c[0]
		var lk := G.confirm(res, s4, G.ticket(res, s4))
		t.eq(bool(lk["ok"]), true, "confirm")
		var h := G.hit(lk["state"], "foe1", 0, 6)
		t.eq([bool(h["res"]["dodged"]), int(h["res"]["pct"]), int(h["res"]["next"]), int(h["res"]["layers_after"])], [true, c[1], c[2], c[3]], "roll 0 dodges, next hit")
		var rep := G.hit(h["state"], "foe1", 99, 6)
		t.eq(int(rep["res"]["next"]), c[2], "same hit again: first result")
		t.eq(h["state"]["ledger"], s4["ledger"], "hits leave the ledger alone (no new action)")


static func run_combos(t: TestCase) -> void:
	if not _ready(t):
		return
	var s3 := _swapped(3)
	var want := {
		"111": [true, 45], "110": [true, 25], "101": [true, 25], "100": [true, 5],
		"011": [false, 45], "010": [false, 25], "001": [false, 25], "000": [false, 5]}
	for code in want:
		var offer: bool = code[0] == "1"
		var light: bool = code[1] == "1"
		var hide: bool = code[2] == "1"
		var o := G.open_up(s3, _cfg(offer), "k")
		var offered := (o["res"]["offer"] as Array).has(G.CARD)
		var p := G.pick(o["state"], _cfg(offer), "k", G.CARD, "rk")
		var after: Dictionary = p["state"] if bool(p["ok"]) else o["state"]
		t.eq([offered, bool(p["ok"]), G.copies(after), int(G.start(_res(hide, light), after)["pct"])],
			[want[code][0], want[code][0], 4 if offer else 3, want[code][1] if offer else _three(light, hide)], "combo " + code)


static func _three(light: bool, hide: bool) -> int:
	return (20 if hide else 0) + (20 if light else 5)


static func run_stale(t: TestCase) -> void:
	if not _ready(t):
		return
	var res := _res()
	var s := _swapped(3)
	var tk := G.ticket(res, s)
	t.eq(String(G.confirm(res, G.swap_light(s)["state"], tk)["why"]), G.WHY_STALE, "goods change: old ticket refused")
	t.eq(String(G.confirm(res, G.toggle(s, T.U_A)["state"], tk)["why"]), G.WHY_STALE, "goods unloaded: refused")
	t.eq(String(G.confirm(res, G.new_trip(s, "trip2")["state"], tk)["why"]), G.WHY_STALE, "trip change: refused")
	t.eq(String(G.confirm(res, _grow(s, 1, "x"), tk)["why"]), G.WHY_STALE, "copies change: refused")
	t.eq(String(G.confirm(_res(true, false), s, tk)["why"]), G.WHY_STALE, "light effect key change: refused")
	t.eq(String(G.confirm(_res(false, true), s, tk)["why"]), G.WHY_STALE, "hide key change: refused")
	# 单改供选：不影响已持牌，旧单照用
	var off := G.open_up(s, _cfg(false), "y")
	t.eq([G.copies(off["state"]), bool(G.confirm(res, off["state"], tk)["ok"])], [3, true], "offer key alone: held copies and ticket stand")


static func run_snapshot(t: TestCase) -> void:
	if not _ready(t):
		return
	var res := _res()
	var s := _swapped(3)
	var lk := G.confirm(res, s, G.ticket(res, s))
	var st: Dictionary = lk["state"]
	t.eq([int(lk["res"]["pct"]), int(lk["res"]["fight_no"])], [40, 1], "locked at 40, fight 1")
	t.eq(String(G.swap_light(st)["why"]), G.WHY_LOCKED, "goods locked in fight")
	t.eq(String(G.confirm(res, st, G.ticket(res, st))["why"]), G.WHY_LOCKED, "no second confirm")
	# 开战后新升级拒（QA-Entrust-Coverage#light-lock）：份数不变，本场 40
	var mid := G.open_up(st, _cfg(), "mid0")
	t.eq([String(mid["why"]), G.copies(mid["state"])], [G.WHY_LOCKED, 3], "mid-fight new upgrade refused, still 3")
	var h := G.hit(st, "f1", 99, 3)
	t.eq([int(h["res"]["pct"]), G.copies(h["state"])], [40, 3], "this fight stays 40 with 3 copies")
	var e := G.end_fight(h["state"])
	# 战后在背包领取第四份，下场 45
	var next := _grow(e["state"], 1, "after")
	t.eq(G.copies(next), 4, "after the fight: the fourth copy is taken")
	t.eq(int(G.ticket(_res(), next)["pct"]), 45, "new fight rereads: 45")
	var lk2 := G.confirm(_res(true, false), next, G.ticket(_res(true, false), next))
	t.eq([int(lk2["res"]["pct"]), int(lk2["res"]["fight_no"])], [25, 2], "new fight rereads keys: 25, fight 2")
	t.eq(String(G.hit(G.fresh("r", "t"), "f", 0)["why"]), G.WHY_NOT_LOCKED, "hit before confirm: refused")


## 锁定期的状态指纹：账本、待领、快照、开场状态、记录（逐字）
static func _print(s: Dictionary) -> String:
	return JSON.stringify(s)


static func _locked_tries(t: TestCase, st: Dictionary, pending: String, tag: String) -> void:
	var before := _print(st)
	var rows := [["open new", G.open_up(st, _cfg(), "new1")], ["pick new", G.pick(st, _cfg(), "new1", G.CARD, "rq-new")]]
	if pending != "":
		rows.append(["pick pending", G.pick(st, _cfg(), pending, G.CARD, "rq-pend")])
		rows.append(["pick pending other card", G.pick(st, _cfg(), pending, "momentum", "rq-pend2")])
		rows.append(["skip pending", G.skip(st, pending)])
	rows.append(["skip new", G.skip(st, "new1")])
	for row in rows:
		var r: Dictionary = row[1]
		t.eq([bool(r["ok"]), String(r["why"]), _print(r["state"]) == before], [false, G.WHY_LOCKED, true],
			"%s · locked %s: refused, state unchanged" % [tag, row[0]])
	t.eq(_print(st), before, tag + " · input state untouched")


static func run_lock(t: TestCase) -> void:
	if not _ready(t):
		return
	var res := _res()
	for pend in [false, true]:
		var tag := "pending" if pend else "no pending"
		var s := _swapped(3)
		if pend:
			s = G.open_up(s, _cfg(), "pre")["state"]
		var lk := G.confirm(res, s, G.ticket(res, s))
		var st: Dictionary = lk["state"]
		t.eq(int(lk["res"]["pct"]), 40, tag + " · locked at 40")
		_locked_tries(t, st, "pre" if pend else "", tag)
		# 两轮存读后再试
		var back: Variant = str_to_var(var_to_str(str_to_var(var_to_str(st))))
		t.eq(_print(back), _print(st), tag + " · two round trips")
		_locked_tries(t, back, "pre" if pend else "", tag + " · reloaded")
		# 已成交重放：同号重开、同请求重发 = 原结果，只读
		var re_open := G.open_up(st, _cfg(), "up0")
		t.eq([bool(re_open["ok"]), bool((re_open["res"] as Dictionary).get("replay", false)), _print(re_open["state"]) == _print(st)], [true, true, true], tag + " · reopen settled id: read-only replay")
		var re_pick := G.pick(st, _cfg(), "up0", G.CARD, "req:up0")
		t.eq([bool(re_pick["ok"]), bool((re_pick["res"] as Dictionary).get("replay", false)), G.copies(re_pick["state"]), _print(re_pick["state"]) == _print(st)], [true, true, 3, true], tag + " · resend settled pick: read-only replay")
		if pend:
			var re_pre := G.open_up(st, _cfg(), "pre")
			t.eq([bool(re_pre["ok"]), _print(re_pre["state"]) == _print(st)], [true, true], "pending offer still shown read-only")
		var h := G.hit(st, "f1", 99, 0)
		t.eq([int(h["res"]["pct"]), G.copies(h["state"])], [40, 3], tag + " · hit on the snapshot: 40")
		# 解锁后合法选一次（战前已开的待选照常可选，不被吞）
		var free: Dictionary = G.end_fight(h["state"])["state"]
		var up := "pre" if pend else "post"
		if not pend:
			free = G.open_up(free, _cfg(), up)["state"]
		var got := G.pick(free, _cfg(), up, G.CARD, "rq-after")
		t.eq([bool(got["ok"]), G.copies(got["state"])], [true, 4], tag + " · after the fight: one legal pick, 4 copies")
		var again := G.pick(got["state"], _cfg(), up, G.CARD, "rq-after")
		t.eq([bool(again["ok"]), G.copies(again["state"])], [true, 4], tag + " · resend: still 4")
		var lk2 := G.confirm(res, got["state"], G.ticket(res, got["state"]))
		t.eq([int(lk2["res"]["pct"]), int(lk2["res"]["fight_no"])], [45, 2], tag + " · next fight 45")
