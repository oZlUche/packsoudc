## MOD-70 花匠持牌查询与事件提交分离（[Mod70Garden] [Mod70Run]），在 L2-11 原演练 + MOD-21 开关上跑：
## 同一串动作与 MOD-21 逐项一致而真实槽位从不改动；回调里读存档看到完整槽位；同名自带 / 购买 / 亲采三件在移种、尝鲜
## 各自关闭时的入囊、经验与盾；借地 / 接枝预览后关不扣钱不耗材料、旧凭据拒、当章目标照常到期；两次读回与重发只结一次。
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const G := preload("res://core/run/mod_70/mod70_garden.gd")
const G21 := preload("res://core/run/mod_21/mod21_garden.gd")

const ALL4 := ["06P3", "06P4", "06S3", "06S4"]


static func _cfg(raw: Dictionary) -> Mod21Config:
	return Mod21Config.from(raw)


static func run_parity(t: TestCase) -> void:
	t.begin("MOD-70 · 同一串动作与 MOD-21 逐项一致，真实槽位不动")
	var cases := [{}, {"gather.transplant": false}, {"gather.taste": false}, {"gather.transplant": false, "gather.taste": false},
		{"deal.soil": false}, {"harvest.graft": false},
		{"gather.transplant": false, "gather.taste": false, "deal.soil": false, "harvest.graft": false}, {"gather.taste": "x"}]
	for raw in cases:
		var a := Mod21Run.sample(_cfg(raw))
		var b := Mod70Run.sample(_cfg(raw))
		t.check(bool(b["slots_ok"]), "槽位原样 %s" % str(raw))
		b.erase("slots_ok")
		t.eq(b, a, "与 MOD-21 一致 %s" % str(raw))


static func run_probe(t: TestCase) -> void:
	t.begin("MOD-70 · 回调里读存档：本层见完整槽位，MOD-21 见临时拿掉后的")
	var cfg := _cfg({"gather.transplant": false, "gather.taste": false})
	var p := P.open(ALL4)
	var full := p.picks.duplicate(true)
	var own := int(p.pieces()[1]["uid"])
	var seen: Array = []
	var r := G.eat(p, cfg, own, {"probe": func(q: P07GardenerSeedPractice) -> void: seen.append(Mod21Run.save(q, cfg)["picks"].size())})
	t.eq([r["why"], r["xp"], seen, p.picks == full], [R.X_OK, 0, [4], true], "本层：尝鲜关着不给经验，回调里 4 张，槽位原样")
	var p2 := P.open(ALL4)
	var seen2: Array = []
	G21._with(p2, cfg, func() -> String:
		seen2.append(Mod21Run.save(p2, cfg)["picks"].size())
		return p2.eat(own))
	t.eq([seen2, p2.picks == full], [[2], true], "MOD-21：回调里只剩 2 张（走完放回）")
	var v := G.view(p, cfg)
	t.eq([v["cards"], v["effective"], v["off"], (v["slots"] as Array).size()], [ALL4, ["06S3", "06S4"], ["06P3", "06P4"], 4], "只读视图：完整 / 有效 / 拿掉 / 槽位")


## 三件同名蜜柚：自带、m1 买、普通点亲采（构造，同 Mod21Run.sample）
static func _three(cfg: Mod21Config) -> Array:
	var p := P.open(ALL4)
	var own := int(p.pieces()[1]["uid"])
	var plain := P._add_piece(p.record, "honey_pomelo", R.SRC_PLAIN, "o1")
	R.note_plain(p.record, "honey_pomelo")
	G.buy(p, cfg, "m1", ["honey_pomelo"])
	var bought := int(p.event()["uids"][0])
	return [p, own, bought, plain]


static func run_same_name(t: TestCase) -> void:
	t.begin("MOD-70 · 同名自带 / 购买 / 亲采：移种、尝鲜各自关闭")
	var rows := {}
	for name in ["on", "p3_off", "p4_off"]:
		var raw: Dictionary = {"on": {}, "p3_off": {"gather.transplant": false}, "p4_off": {"gather.taste": false}}[name]
		var cfg := _cfg(raw)
		var s := _three(cfg)
		var p: P07GardenerSeedPractice = s[0]
		var why: Array = []
		var own: Array = []
		var xp: Array = []
		for u in [s[1], s[2], s[3]]:
			why.append(G.reason_of(p, cfg, int(u)))
			own.append(G.own_pick(p, cfg, int(u)))
			var c := P.from_dict(p.to_dict())
			xp.append(int(G.eat(c, cfg, int(u))["xp"]))
		var b := G.pouch(p, cfg)
		rows[name] = {"why": why, "own": own, "xp": xp, "kinds": int(b["kinds"]), "shield": int(b["shield"])}
		var s21 := _three(cfg)
		var q: P07GardenerSeedPractice = s21[0]
		var xp21: Array = []
		for u in [s21[1], s21[2], s21[3]]:
			var c2 := P.from_dict(q.to_dict())
			xp21.append(int(G21.eat(c2, cfg, int(u))["xp"]))
		t.eq(xp21, xp, "%s：经验与 MOD-21 一致" % name)
	print("MOD70_SAME ", JSON.stringify(rows))
	t.eq(rows["p3_off"]["own"], [false, false, false], "移种关：三件都不算亲采")
	t.check(rows["on"]["own"][2], "全开：普通点那件算亲采")
	t.eq(rows["p4_off"]["xp"], [0, 0, 0], "尝鲜关：三件都不给经验")
	t.eq(rows["p4_off"]["why"], rows["on"]["why"], "尝鲜关不改入囊")
	t.eq([rows["p4_off"]["kinds"], rows["p4_off"]["shield"]], [rows["on"]["kinds"], rows["on"]["shield"]], "尝鲜关不改种类与盾")


static func run_soil_gate(t: TestCase) -> void:
	t.begin("MOD-70 · 借地 / 接枝：预览后关不扣钱不耗材料，旧凭据拒，当章目标照常到期")
	var on := _cfg({})
	var off := _cfg({"deal.soil": false})
	var st := G.new_state()
	var p := P.open(ALL4)
	G.buy(p, on, "m1", ["black_bean"])
	var bean := int(p.event()["uids"][0])
	var look := G.soil_look(p, on, bean)
	var gold := p.gold()
	var r := G.soil(p, off, st, "s1", look["ticket"])
	t.eq([r["why"], p.gold(), bool(p.event()["used"]), (p.record["uses"] as Array).size(), bool(p.piece(bean)["held"])],
		["disabled", gold, false, 0, true], "预览后关借地：拒，金不变，普通购物不撤，事件未用")
	G.buy(p, on, "m1", ["cabbage"])
	var r2 := G.soil(p, on, st, "s1", look["ticket"])
	t.eq([r2["why"], p.gold(), (p.record["uses"] as Array).size()], [G.X_STALE, gold - P07GardenerSeedPoints.PRICE, 0], "又买一笔后旧凭据：拒（交易号变了）")
	var cab := int(p.event()["uids"][0])
	var look2 := G.soil_look(p, on, cab)
	var r3 := G.soil(p, on, st, "s2", look2["ticket"])
	t.eq([r3["why"], G.reason_of(p, on, cab)], [R.X_OK, R.R_S3], "新凭据：借地成交，计入")
	t.eq(G.reason_of(p, off, cab), R.R_S3, "成交后关借地：当章目标照常计入")
	G.end_chapter(p, off)
	t.eq(G.reason_of(p, off, cab) == R.R_S3, false, "换章：目标到期")
	var q := P.open(ALL4)
	var gift := int(q.pieces()[2]["uid"])
	G.search(q, on, "n2")
	var fresh := int(q.event()["uids"][0])
	var gl := G.graft_look(q, on, fresh, gift)
	var g := G.graft(q, _cfg({"harvest.graft": false}), st, "g1", gl["ticket"])
	t.eq([g["why"], bool(q.piece(fresh)["held"]), bool(q.event()["used"])], ["disabled", true, false], "预览后关接枝：拒，舍的那件还在")
	var bad := G.graft(q, on, st, "g1", look2["ticket"])
	t.eq(bad["why"], G.X_TICKET, "借地的凭据交接枝：拒")
	var g2 := G.graft(q, on, st, "g1", gl["ticket"])
	t.eq([g2["why"], bool(q.piece(fresh)["held"]), G.reason_of(q, on, gift)], [R.X_OK, false, R.R_S4], "重开：接枝成交")


static func run_once(t: TestCase) -> void:
	t.begin("MOD-70 · 写失败零改动；两次读回与重发只结一次；旧档无请求簿")
	var cfg := _cfg({})
	var st := G.new_state()
	var p := P.open(ALL4)
	G.buy(p, cfg, "m1", ["black_bean"])
	var bean := int(p.event()["uids"][0])
	var look := G.soil_look(p, cfg, bean)
	var before := JSON.stringify(p.to_dict())
	var f := G.soil(p, cfg, st, "s1", look["ticket"], {"fail": true})
	t.eq([f["why"], JSON.stringify(p.to_dict()) == before, (st["done"] as Dictionary).size()], [G.X_WRITE, true, 0], "写失败：零改动，不记号")
	var ok := G.soil(p, cfg, st, "s1", look["ticket"])
	t.eq(ok["why"], R.X_OK, "同号重试成交")
	var rt := Mod70Run.round_trip(p, cfg, st)
	rt = Mod70Run.round_trip(rt[0], rt[1], rt[2])
	var p2: P07GardenerSeedPractice = rt[0]
	var again := G.soil(p2, rt[1], rt[2], "s1", look["ticket"])
	var n := 0
	for u in p2.record["uses"]:
		n += 1 if String(u["card"]) == "06S3" else 0
	t.eq([again["why"], again["replay"], again["to"], n, p2.gold()], [R.X_OK, true, ok["to"], 1, p.gold()], "两轮读回后重发：回首次回执，只结一次")
	t.eq(G.soil(p2, rt[1], rt[2], "s9", look["ticket"])["why"], R.X_USED, "换号再交：原服务回已用")
	t.eq(G.soil(p2, rt[1], rt[2], "", look["ticket"])["why"], G.X_NO_REQ, "无请求号：拒")
	var old := Mod70Run.restore(Mod21Run.save(p, cfg))
	t.eq([(old[2]["done"] as Dictionary).size(), (old[0] as P07GardenerSeedPractice).picks.size()], [0, 4], "MOD-21 旧档：请求簿为空，槽位原样")
	var view := G.view(p2, _cfg({"gather.taste": 3}))
	t.eq([view["allowed"]["gather.taste"]["enabled"], view["effective"].has("06P4")], [true, true], "坏值：沿用 MOD-21（按原版开，原因 invalid）")
