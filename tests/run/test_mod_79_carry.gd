## MOD-79 06S2 章末移交开关（[Mod79Config] [Mod79Carry] [Mod79Run]），全部在 L2-11 原演练上跑：
## 同种亲采与购买、放下后拾回、只靠留籽计入、预览后出售、跨章旧请求；关后带件请求拒且不换章，不带件照换；
## 已交的同件不能连传、次章计入、再下一章到期不续、关后不撤回；借地、接枝不受影响；确认号与两次存读。
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const OFF := {"crop.hand_on": false}


static func _cfg(raw := {}) -> Mod79Config:
	return Mod79Config.from(raw)


static func _p(cards: Array, at: Array = []) -> P07GardenerSeedPractice:
	var p := P.open(cards)
	for k in at:
		p.search(String(k))
	return p


## 某种类、某来源的第 [param n] 件（1 起）
static func _uid(p: P07GardenerSeedPractice, id: String, src: String = "", n: int = 1) -> int:
	var k := 0
	for pc in p.pieces():
		if String(pc["id"]) == id and (src == "" or String(pc["src"]) == src):
			k += 1
			if k == n:
				return int(pc["uid"])
	return 0


static func _end(p: P07GardenerSeedPractice, cfg: Mod79Config, rec: Dictionary, uid: int, req := "") -> Dictionary:
	return Mod79Carry.end(p, cfg, rec, {"req": req if req != "" else "e%d_%d" % [p.chapter(), rec["done"].size()], "stamp": Mod79Carry.stamp(p), "uid": uid})


static func run_config(t: TestCase) -> void:
	t.begin("MOD-79 · 配置：没写开；false 关；坏值只停本项；原演练不在 = absent；未知键留")
	t.check(Mod79Keys.present(), "L2-11 原演练在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认全开")
	var bad := _cfg({"crop.hand_on": 1, "zz": 2})
	t.eq([bad.why_off(Mod79Keys.HAND_ON), bad.unknown], ["invalid", {"zz": 2}], "坏值只停本项，未知键原样")
	t.eq(Mod79Config.from({}, false).why_off(Mod79Keys.HAND_ON), "absent", "原演练不在")
	t.eq(Mod79Config.from_dict(JSON.parse_string(JSON.stringify(_cfg(OFF).to_dict()))).off_keys(), ["crop.hand_on"] as Array[String], "读回一致")


static func run_sources(t: TestCase) -> void:
	t.begin("MOD-79 · 同种亲采与购买、放下后拾回、只靠留籽计入：开着 = 原 hand_on_look")
	var p := _p(["06S2", "06P2"], ["n2", "n3"])
	p.buy("m1", ["black_bean"])
	var nat := _uid(p, "black_bean", R.SRC_NATURAL)
	var shop := _uid(p, "black_bean", R.SRC_SHOP)
	var own := _uid(p, "black_bean", "own")
	var rows := []
	for u in [nat, shop, own]:
		rows.append([Mod79Carry.look(p, _cfg(), u)["why"], p.hand_on_look(u)["why"]])
	t.eq(rows, [["", ""], ["not_this", "not_this"], ["not_this", "not_this"]], "亲采能交；同种购买、自带不能（与原服务同）")
	p.go("n2")
	p.drop(nat)
	t.eq(Mod79Carry.look(p, _cfg(), nat)["why"], "gone", "放下：不在手")
	p.pick(nat)
	t.eq(Mod79Carry.look(p, _cfg(), nat)["why"], "", "拾回同一件：能交")
	var dew := _uid(p, "honeydew")
	p.eat(dew)
	var counted := false
	for row in p.pouch()["rows"]:
		counted = counted or String(row["id"]) == "honeydew"
	t.eq([counted, Mod79Carry.look(p, _cfg(), dew)["why"]], [true, "gone"], "蜜瓜只靠留籽计入：没有这件，不能交")


static func run_sell(t: TestCase) -> void:
	t.begin("MOD-79 · 预览后出售、跨章旧请求：提交时复核，不换章")
	var p := _p(["06S2"], ["n2"])
	var rec := Mod79Carry.fresh_rec()
	var u := _uid(p, "black_bean", R.SRC_NATURAL)
	var lk := Mod79Carry.look(p, _cfg(), u)
	t.eq(lk["why"], "", "预览能交")
	p.sell(u)
	var r := Mod79Carry.end(p, _cfg(), rec, {"req": "a", "stamp": lk["stamp"], "uid": u})
	t.eq([r["why"], p.chapter()], ["stale", 1], "预览后又出售：旧页 stale，不换章")
	var r2 := _end(p, _cfg(), rec, u)
	t.eq([r2["why"], p.chapter()], ["gone", 1], "新页带已售的件：gone，不换章")
	var q := _p(["06S2"], ["n2"])
	var rq := Mod79Carry.fresh_rec()
	var v := _uid(q, "black_bean", R.SRC_NATURAL)
	var old := Mod79Carry.look(q, _cfg(), v)
	_end(q, _cfg(), rq, 0)
	var r3 := Mod79Carry.end(q, _cfg(), rq, {"req": "late", "stamp": old["stamp"], "uid": v})
	t.eq([r3["why"], q.chapter(), (q.record.get("s2", {}) as Dictionary).is_empty()], ["stale", 2, true], "跨章旧请求：stale，不再换章、不记移交")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-79 · 关：带件请求拒且不暗中换章；不带件照换；没持 06S2 = not_held")
	var p := _p(["06S2"], ["n2"])
	var rec := Mod79Carry.fresh_rec()
	var u := _uid(p, "black_bean", R.SRC_NATURAL)
	var before := JSON.stringify(p.record)
	for raw in [OFF, {"crop.hand_on": "x"}]:
		var r := _end(p, _cfg(raw), rec, u)
		t.eq([r["ok"], r["why"], p.chapter(), JSON.stringify(p.record) == before], [false, "disabled" if raw == OFF else "invalid", 1, true], "带件拒（%s），记录一字不变" % r["why"])
	t.eq(Mod79Carry.look(p, _cfg(OFF), u)["why"], "disabled", "预览同一原因")
	var r0 := _end(p, _cfg(OFF), rec, 0)
	t.eq([r0["ok"], p.chapter(), (p.record.get("s2", {}) as Dictionary).is_empty(), int((p.record["uses"] as Array).size())], [true, 2, true, 0], "不带件：照换章，不记移交、不用牌")
	var q := _p([], ["n2"])
	t.eq(_end(q, _cfg(), Mod79Carry.fresh_rec(), _uid(q, "black_bean", R.SRC_NATURAL))["why"], "not_held", "没持 06S2：not_held（开着也不补牌）")


static func run_carry(t: TestCase) -> void:
	t.begin("MOD-79 · 交成后：下一章计入、同件不能连传、再下一章到期不续；之后关也不撤回")
	var p := _p(["06S2"], ["n2"])
	var rec := Mod79Carry.fresh_rec()
	var u := _uid(p, "black_bean", R.SRC_NATURAL)
	var lk := Mod79Carry.look(p, _cfg(), u)
	var r := Mod79Carry.end(p, _cfg(), rec, {"req": "c1", "stamp": lk["stamp"], "uid": u})
	t.eq([r["ok"], r["to"], r["s2"], int(lk["next"]["kinds"])], [true, 2, {"uid": u, "from": 1}, 1], "第 1 章末交黑豆：记 s2，预览的下一章 1 种")
	var c2 := Mod79Carry.carried(p)
	t.eq([c2["counts"], c2["expired"], int(p.pouch()["kinds"])], [true, false, 1], "第 2 章：计入")
	t.eq([Mod79Carry.carried(p)["counts"], Mod79Carry.look(p, _cfg(OFF), u)["why"]], [true, "disabled"], "本章关：已交的照算；新交拒")
	t.eq(Mod79Carry.look(p, _cfg(), u)["why"], "again", "同一件再交：again（不能连传）")
	t.eq(_end(p, _cfg(), rec, u)["why"], "again", "提交同样拒，不换章")
	t.eq(p.chapter(), 2, "仍在第 2 章")
	_end(p, _cfg(), rec, 0)
	var c3 := Mod79Carry.carried(p)
	t.eq([p.chapter(), c3["counts"], c3["expired"], int(p.pouch()["kinds"])], [3, false, true, 0], "第 3 章：到期不续")
	t.eq(Mod79Carry.look(p, _cfg(), 0)["why"], "last_chapter", "末章：不能换章")


static func run_others(t: TestCase) -> void:
	t.begin("MOD-79 · 关移交不影响借地（06S3）与接枝（06S4）")
	var a := _p(["06S2", "06S3"])
	a.buy("m1", ["black_bean"])
	var b := _p(["06S2", "06S3"])
	b.buy("m1", ["black_bean"])
	var ua := _uid(a, "black_bean", R.SRC_SHOP)
	t.eq([a.soil(ua), b.soil(_uid(b, "black_bean", R.SRC_SHOP)), Mod79Carry.look(a, _cfg(OFF), ua)["why"]], ["", "", "disabled"], "借地照常（关不关一样）")
	t.eq(JSON.stringify(a.record), JSON.stringify(b.record), "借地记录一致")
	var g := _p(["06S2", "06S4"], ["n2"])
	t.eq(g.graft(_uid(g, "black_bean", R.SRC_NATURAL, 2), 3), "", "接枝照常")
	var r := _end(g, _cfg(OFF), Mod79Carry.fresh_rec(), 0)
	t.eq([r["ok"], g.chapter()], [true, 2], "关着不带件换章")


static func run_confirm_save(t: TestCase) -> void:
	t.begin("MOD-79 · 同号再来回第一次；两次存读后旧请求仍回第一次；旧档 = 开")
	var p := _p(["06S2"], ["n2"])
	var rec := Mod79Carry.fresh_rec()
	var u := _uid(p, "black_bean", R.SRC_NATURAL)
	var st := Mod79Carry.stamp(p)
	var r1 := Mod79Carry.end(p, _cfg(), rec, {"req": "x", "stamp": st, "uid": u})
	var r2 := Mod79Carry.end(p, _cfg(), rec, {"req": "x", "stamp": st, "uid": u})
	t.eq([r1["ok"], r2["replay"], p.chapter()], [true, true, 2], "连按：只换一次章")
	t.eq(Mod79Carry.end(p, _cfg(), rec, {"uid": u})["why"], "no_request", "没有请求号：拒")
	var cfg := _cfg(OFF)
	var a := Mod79Run.round_trip(p, cfg, rec)
	var b := Mod79Run.round_trip(a[0], a[1], a[2])
	t.eq([(b[1] as Mod79Config).off_keys(), JSON.stringify((b[0] as P07GardenerSeedPractice).record) == JSON.stringify(P.ints(JSON.parse_string(JSON.stringify(p.record)))),
		Mod79Carry.carried(b[0])], [["crop.hand_on"] as Array[String], true, Mod79Carry.carried(p)], "两次读回：开关、记录、移交一致")
	var again := Mod79Carry.end(b[0], b[1], b[2], {"req": "x", "stamp": st, "uid": u})
	t.eq([again["replay"], (b[0] as P07GardenerSeedPractice).chapter()], [true, 2], "读回后同号：回第一次，不再换章")
	t.eq((Mod79Run.restore({"practice": p.to_dict()})[1] as Mod79Config).off_keys(), [] as Array[String], "旧档：开")
