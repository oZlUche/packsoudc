## MOD-64 预查后的搜索风险与换装共用记录（[Mod64SearchGear]）：一份 Mod43Desk 状态，查槽、换装走原意图，
## 遇敌率只读同一份预查记录（MOD-35 预览与结算），不再调一次 check。
## A1：本章查过 / 在身 / 在身未加工三组分开；关预查留已查事实；关修正只回基础率；盾与直伤互不代关；缺 35 基础搜索照走；缺 22 不伪造。
## A2：T32 甲乙丙（第一章查锁甲，第二章查甲乙）：10 → 8 → 重看乙 8 → 加工甲 8 → 换丙 8 → 查丙 7；盾与直伤 9/6、9/4、6/4、9/6；
## 三套牌组分路；7% 掷 6 遇敌、7 不遇；预览不耗掷点，重复确认与读档不补抽；确认前改配置、布局、章节刷新报价，错单不写。
## MOD-22（#1857）与 MOD-35（#1864）是临时配测：缺 22 时只核“不伪造”，缺 35 时只核基础率。
extends RefCounted

const G := preload("res://core/run/mod_64/mod64_search_gear.gd")
const DECK: Array[String] = ["08P1", "08P3", "08P4"]


static func _fresh(save: String = "S1", deck: Array = DECK) -> Dictionary:
	return G.fresh(save, deck, {"cat": "numeric"})


static func _uid(st: Dictionary, key: String) -> int:
	return (st["p"] as P07AppraiserCheckPractice).uid_of(key)


static func _now(st: Dictionary, cfg: Dictionary) -> int:
	return int(round(float(G.risk(st, cfg)["now"])))


static func _sp(st: Dictionary, cfg: Dictionary) -> Array:
	var l := G.look(st, cfg)
	return [int(l["shield"]), int(l["pct"])]


## 第一章查锁甲，第二章从头
static func _ch2(st: Dictionary, cfg: Dictionary) -> void:
	G.act(st, cfg, "check", [_uid(st, "mail"), [0]])
	(st["p"] as P07AppraiserCheckPractice).next_chapter()


## 走到“查丙后”
static func _walk(st: Dictionary, cfg: Dictionary) -> void:
	_ch2(st, cfg)
	for k in ["sw_a", "sw_b"]:
		G.act(st, cfg, "check", [_uid(st, k), [0]])
	G.act(st, cfg, "check", [_uid(st, "sw_b"), [0]])
	(st["p"] as P07AppraiserCheckPractice).process(_uid(st, "sw_a"))
	G.act(st, cfg, "unwear", [_uid(st, "sw_a")])
	G.act(st, cfg, "wear", [_uid(st, "sw_c")])
	G.act(st, cfg, "check", [_uid(st, "sw_c"), [0]])


static func _full(t: TestCase) -> bool:
	if not G.have22() or not G.have35():
		t.skip("MOD-22 / MOD-35 not present (temporary test files from #1857, #1864)")
		return false
	return true


static func run_path(t: TestCase) -> void:
	if not _full(t):
		return
	var cfg := G.config({})
	var st := _fresh()
	var p: P07AppraiserCheckPractice = st["p"]
	_ch2(st, cfg)
	var got: Array = [[_now(st, cfg)] + _sp(st, cfg)]
	for k in ["sw_a", "sw_b"]:
		t.eq(G.act(st, cfg, "check", [_uid(st, k), [0]]), "", "check " + k)
	got.append([_now(st, cfg)] + _sp(st, cfg))
	var n0 := (p.record["checks"] as Array).size()
	t.eq(G.act(st, cfg, "check", [_uid(st, "sw_b"), [0]]), "", "look at sw_b again")
	got.append([_now(st, cfg)] + _sp(st, cfg))
	t.eq(p.left(), 1, "the look again spends nothing")
	p.process(_uid(st, "sw_a"))
	got.append([_now(st, cfg)] + _sp(st, cfg))
	G.act(st, cfg, "unwear", [_uid(st, "sw_a")])
	G.act(st, cfg, "wear", [_uid(st, "sw_c")])
	got.append([_now(st, cfg)] + _sp(st, cfg))
	G.act(st, cfg, "check", [_uid(st, "sw_c"), [0]])
	got.append([_now(st, cfg)] + _sp(st, cfg))
	t.eq(got, [[10, 3, 2], [8, 9, 6], [8, 9, 6], [8, 9, 4], [8, 6, 4], [7, 9, 6]],
		"10 / 8 / look again 8 / process sw_a 8 / swap sw_c 8 / check sw_c 7; shield and direct 9/6, 9/4, 6/4, 9/6")
	t.eq((p.record["checks"] as Array).size(), n0 + 2, "risk reads the record: no extra check written")
	var pc := G.pieces(st)
	t.eq([pc["keys"]["checked"], (pc["keys"]["on"] as Array).has("sw_a"), (pc["keys"]["raw"] as Array).has("sw_c")],
		[["sw_a", "sw_b", "sw_c"], false, true], "checked this chapter vs on now vs on and unprocessed")
	var f := G.fight(st, cfg)
	t.eq([int(f["granted"]), int(f["pct"])], [9, 6], "the fight uses the same state")


static func run_decks(t: TestCase) -> void:
	if not _full(t):
		return
	var cfg := G.config({})
	var rows: Array = []
	for deck in [DECK, ["08P1", "08P3"], ["08P4"]]:
		var st := _fresh("S1", deck)
		_walk(st, cfg)
		rows.append([_now(st, cfg)] + _sp(st, cfg) + [bool(G.risk(st, cfg)["held"])])
	t.eq(rows, [[7, 9, 6, true], [10, 9, 6, false], [7, 0, 0, true]], "08P4 held: 7%; without 08P4 the curve stays 10; gear only with 08P1/08P3")


static func run_keys(t: TestCase) -> void:
	if not _full(t):
		return
	var on := G.config({})
	var st := _fresh()
	_ch2(st, on)
	for k in ["sw_a", "sw_b"]:
		G.act(st, on, "check", [_uid(st, k), [0]])
	var no_check := G.config({"appraiser.check": false})
	t.eq([_now(st, no_check), G.act(st, no_check, "check", [_uid(st, "sw_c"), [0]]) != ""], [8, true],
		"check off: new checks refused, the checked facts still cut 8")
	var no_cut := G.config({"search.p4_cut": false})
	t.eq([_now(st, no_cut), _sp(st, no_cut), (G.look(st, no_cut)["keys_off"] as Dictionary).has("search.p4_cut")], [10, [9, 6], true],
		"cut off: back to base 10, gear untouched")
	t.eq([_now(st, G.config({"gear.shield": false})), _sp(st, G.config({"gear.shield": false}))], [8, [0, 6]], "shield off: only the shield")
	t.eq([_now(st, G.config({"gear.hit": false})), _sp(st, G.config({"gear.hit": false}))], [8, [9, 0]], "hit off: only the direct damage")
	t.eq([_now(st, G.config({"search.p4_cut": 3})), String(G.risk(st, G.config({"search.p4_cut": 3}))["off"])], [10, "invalid"],
		"bad value stops only the cut")
	t.eq(_now(st, on), 8, "back on: the same record gives 8 again")


static func run_rolls(t: TestCase) -> void:
	if not _full(t):
		return
	var cfg := G.config({})
	for c in [[6, true], [7, false]]:
		var st := _fresh("R%d" % int(c[0]))
		_walk(st, cfg)
		seed(4242)
		var want := randi()
		seed(4242)
		var q := G.quote(st, cfg)
		G.quote(st, cfg)
		G.look(st, cfg)
		t.eq([int(round(float(q["pct"]))), (st["risk"]["searches"] as Dictionary).size(), randi() == want], [7, 0, true],
			"7%%: preview writes nothing and draws nothing (roll %d)" % int(c[0]))
		var r := G.confirm(st, cfg, q, int(c[0]))
		t.eq([r["ok"], r["replay"], r["res"]["met"], int(r["res"]["roll"])], [true, false, c[1], c[0]], "roll %d at 7%%" % int(c[0]))
		var again := G.confirm(st, cfg, q, 99)
		var back := G.round_trip(G.round_trip(st))
		var after := G.confirm(back, G.config({"search.p4_cut": false}), q, 0)
		t.eq([again["replay"], again["res"], after["replay"], after["res"], (back["risk"]["searches"] as Dictionary).size()],
			[true, r["res"], true, r["res"], 1], "same search again, after two read-backs and a key change: the first result, no new draw")
		t.eq([G.search_no(back), int(round(float(G.quote(back, cfg)["pct"])))], [1, 22], "next search is a new number (k 1: 25 - 3)")
	var sid := G.search_id(_fresh("X"), 0)
	t.eq(G.roll_of(sid), G.roll_of(sid), "the bound roll depends only on save, trip, chapter and search number")


static func run_stale(t: TestCase) -> void:
	if not _full(t):
		return
	var cfg := G.config({})
	for what in ["config", "layout", "chapter", "wear"]:
		var st := _fresh()
		_walk(st, cfg)
		var q := G.quote(st, cfg)
		var c2 := cfg
		var p: P07AppraiserCheckPractice = st["p"]
		match what:
			"config":
				c2 = G.config({"search.p4_cut": false})
			"layout":
				t.eq(p.set_layout("inner" if p.layout() != "inner" else "edge"), "", "layout set")
			"chapter":
				p.next_chapter()
			"wear":
				G.act(st, cfg, "unwear", [_uid(st, "sw_c")])
		var r := G.confirm(st, c2, q, 0)
		t.eq([r["ok"], r["why"], (st["risk"]["searches"] as Dictionary).size(), (r["fresh"] as Dictionary).has("sid")],
			[false, G.X_STALE, 0, true], what + " changed before confirm: quote refreshed, nothing written")
		var ok := G.confirm(st, c2, r["fresh"], 50)
		t.eq([ok["ok"], (st["risk"]["searches"] as Dictionary).size()], [true, 1], what + ": the refreshed quote settles once")


## 缺件：缺 22 不伪造预查；缺 35 基础搜索照走
static func run_missing(t: TestCase) -> void:
	var cfg := G.config({})
	var st := _fresh()
	if not G.have22():
		var why := G.act(st, cfg, "check", [_uid(st, "sw_a"), [0]])
		t.eq([why, ((st["p"] as P07AppraiserCheckPractice).record["checks"] as Array).size(), int(G.risk(st, cfg)["counted"])],
			[Mod43Keys.WHY_ABSENT, 0, 0], "no MOD-22: check refused, no precheck made up")
	if not G.have35():
		var q := G.quote(st, cfg)
		var r := G.confirm(st, cfg, q, 5)
		t.eq([int(round(float(q["pct"]))), String(G.risk(st, cfg)["off"]), r["ok"], r["res"]["met"]], [10, G.WHY_NO35, true, true],
			"no MOD-35: base search still runs at 10")
	if G.have22() and G.have35():
		t.eq(G.config({})["c35"] != null, true, "both present")
