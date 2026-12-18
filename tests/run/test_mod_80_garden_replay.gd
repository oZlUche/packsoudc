## MOD-80 花匠按动作还原当时的持牌效果（[Mod80Book] [Mod80Garden] [Mod80Run]），在 L2-11 原演练与 MOD-70 隔离副本上：
## 关被动时买入、开后采收、关借地再撤销与重做逐笔快照对照（材料、钱、种类盾、真实槽位、接枝资格）；原 undone() 用今天的牌重跑会走样；
## 坏键只停该项；失败不写半笔；簿外动作 / 旧档起点之前拒绝撤销并保留现状；撤销后同号拒收、重做后同号只回首次回执；存读两轮。
extends RefCounted

const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const G := preload("res://core/run/mod_70/mod70_garden.gd")
const B := preload("res://core/run/mod_80/mod80_book.gd")
const U := preload("res://core/run/mod_80/mod80_garden.gd")

const CARDS := ["06P3", "06P4", "06S3", "06S4"]


static func _cut(f: Dictionary) -> Dictionary:
	return {"pieces": f["pieces"], "gold": f["gold"], "xp": f["xp"], "digest": f["digest"], "slots": f["slots"]}


## 走一遍样例：[p, st, snaps（每步后用当步配置的快照，0 = 起点）, cfgs, uids]
static func _walk() -> Array:
	var p := P.open(CARDS)
	var st := B.open(p)
	var c_off := B.config({"gather.transplant": false, "gather.taste": false})
	var c_on := B.config({})
	var snaps: Array = [U.facts(p, c_off, st)]
	var cfgs: Array = [c_off]
	U.search(p, c_off, st, "o1")
	snaps.append(U.facts(p, c_off, st)); cfgs.append(c_off)
	U.buy(p, c_off, st, "m1", ["black_bean"])
	var bean := int(p.event()["uids"][0])
	snaps.append(U.facts(p, c_off, st)); cfgs.append(c_off)
	var sl := G.soil_look(p, c_off, bean)
	U.soil(p, c_off, st, "d1", sl["ticket"])
	snaps.append(U.facts(p, c_off, st)); cfgs.append(c_off)
	U.search(p, c_on, st, "n2")
	var fresh: Array = p.event()["uids"]
	snaps.append(U.facts(p, c_on, st)); cfgs.append(c_on)
	var gift := int(p.pieces()[2]["uid"])
	var gl := G.graft_look(p, c_on, int(fresh[1]), gift)
	U.graft(p, c_on, st, "g1", gl["ticket"])
	snaps.append(U.facts(p, c_on, st)); cfgs.append(c_on)
	U.eat(p, c_on, st, int(p.pieces()[1]["uid"]))
	snaps.append(U.facts(p, c_on, st)); cfgs.append(c_on)
	return [p, st, snaps, cfgs, {"bean": bean, "gift": gift, "fresh": fresh}]


static func run_config(t: TestCase) -> void:
	t.begin("MOD-80 · 配置：坏键只停该项（invalid），其余同 MOD-21")
	var c := B.config({"gather.transplant": "x", "zz": 2})
	t.eq([c.on(Mod21Keys.TRANSPLANT), c.reasons[Mod21Keys.TRANSPLANT], c.sources[Mod21Keys.TRANSPLANT], c.on(Mod21Keys.TASTE), c.unknown],
		[false, "invalid", "invalid", true, {"zz": 2}], "06P3 坏值停，06P4 照开，未知键留")
	t.eq(Array(B.config({"deal.soil": 1}).off_cards()), [], "借地坏值：关新用（事件项不去持牌）")
	t.eq(B.config({"deal.soil": 1}).on(Mod21Keys.SOIL), false, "借地坏值 = 关")
	t.eq([B.config({}, false).on(Mod21Keys.GRAFT), B.config({}, false).reasons[Mod21Keys.GRAFT]], [false, "absent"], "服务不在")


static func run_book(t: TestCase) -> void:
	t.begin("MOD-80 · 动作簿：每笔写入一行（趟:章:修订:序号、参数、当次资格、结果、成交号、写后摘要）；拒绝不记")
	var w := _walk()
	var p: P07GardenerSeedPractice = w[0]
	var st: Dictionary = w[1]
	var rows: Array = st["rows"]
	t.eq(rows.map(func(r: Dictionary) -> String: return String(r["act"][0])), ["search", "buy", "soil", "search", "graft", "eat"], "六笔")
	t.eq(rows.map(func(r: Dictionary) -> String: return String(r["id"])), ["t1:1:0:1", "t1:1:0:2", "t1:1:0:3", "t1:1:0:4", "t1:1:0:5", "t1:1:0:6"], "索引")
	t.eq([rows[0]["elig"]["off"], rows[3]["elig"]["off"], rows[2]["deal"], rows[4]["deal"]], [["06P3", "06P4"], [], "d1", "g1"], "当次被拿掉的牌与成交号")
	t.eq(B.covers(p, st), true, "动作表 = 起点 + 簿")
	var before := JSON.stringify(st)
	t.eq(U.search(p, B.config({}), st, "o1"), P.X_SEARCHED, "原演练拒绝（已搜过）")
	t.eq(JSON.stringify(st), before, "拒绝不记")
	t.eq(p.picks, P.open(CARDS).picks, "真实槽位始终原样")


static func run_undo_redo(t: TestCase) -> void:
	t.begin("MOD-80 · 关借地后逐笔撤销与重做：每步与当时快照逐项一致；原 undone() 用今天的牌重跑会走样")
	var w := _walk()
	var p: P07GardenerSeedPractice = w[0]
	var st: Dictionary = w[1]
	var snaps: Array = w[2]
	var cfgs: Array = w[3]
	var naive := p.undone()
	t.check(B.digest(naive.record) != String(snaps[5]["digest"]), "原 undone()：今天的真实持牌重跑，关 06P3 时那次普通点被算成移种，记录走样")
	var c_soil := B.config({"deal.soil": false})
	for k in range(6, 0, -1):
		var r := U.undo(p, st)
		t.eq(r["why"], "", "撤第 %d 笔" % k)
		var now := U.facts(p, cfgs[k - 1], st)
		t.eq(_cut(now), _cut(snaps[k - 1]), "撤到第 %d 笔前：材料、钱、经验、摘要、真实槽位同当时" % k)
		t.eq([now["shield"], now["graft"]], [snaps[k - 1]["shield"], snaps[k - 1]["graft"]], "种类盾、接枝资格同当时")
		if k == 3:
			var sl := G.soil_look(p, B.config({}), int(w[4]["bean"]))
			t.eq(U.soil(p, B.config({}), st, "d1", sl.get("ticket", {}))["why"], U.X_UNDONE, "撤掉借地后：同号 d1 拒收（只能重做）")
	t.eq(U.undo(p, st)["why"], U.X_NOTHING, "起点：没有可撤的")
	for k in range(1, 7):
		var r := U.redo(p, st)
		t.eq(r["why"], "", "重做第 %d 笔（当时资格，不看当前关着的借地）" % k)
		t.eq(_cut(U.facts(p, cfgs[k], st)), _cut(snaps[k]), "重做到第 %d 笔：同当时" % k)
	t.eq(U.redo(p, st)["why"], U.X_NO_REDO, "redo 空")
	var d0 := B.digest(p.record)
	var again := U.soil(p, c_soil, st, "d1", {})
	t.eq([again["replay"], again["why"], B.digest(p.record)], [true, R.X_OK, d0], "重做后同号 d1：只回首次回执，不再收一次")
	t.eq((st["undone"] as Dictionary).keys(), [], "撤销簿清空")


static func run_failures(t: TestCase) -> void:
	t.begin("MOD-80 · 失败不写半笔：写失败、记录走样、簿外动作、新动作清空重做")
	var w := _walk()
	var p: P07GardenerSeedPractice = w[0]
	var st: Dictionary = w[1]
	var keep := [JSON.stringify(p.to_dict()), JSON.stringify(st)]
	t.eq(U.undo(p, st, {"fail": true})["why"], U.X_WRITE, "撤销写失败")
	t.eq([JSON.stringify(p.to_dict()), JSON.stringify(st)], keep, "零改动")
	var bad: Dictionary = st.duplicate(true)
	(bad["rows"] as Array)[1]["after"] = "x"
	t.eq(U.undo(p, bad)["why"], "mod80:diverged", "簿里一行的摘要对不上：拒")
	t.eq([JSON.stringify(p.to_dict())], [keep[0]], "现状保留")
	U.undo(p, st)
	keep = [JSON.stringify(p.to_dict()), JSON.stringify(st)]
	t.eq(U.redo(p, st, {"fail": true})["why"], U.X_WRITE, "重做写失败")
	t.eq([JSON.stringify(p.to_dict()), JSON.stringify(st)], keep, "零改动")
	U.go(p, B.config({}), st, "start")
	t.eq([(st["redo"] as Array).size(), U.redo(p, st)["why"]], [0, U.X_NO_REDO], "新动作清空重做")
	p.go("n2")
	keep = [JSON.stringify(p.to_dict()), JSON.stringify(st)]
	t.eq(U.undo(p, st)["why"], U.X_NO_EVIDENCE, "簿外动作（直接调原演练）：有歧义，拒")
	t.eq([JSON.stringify(p.to_dict()), JSON.stringify(st)], keep, "现状保留")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-80 · 存读两轮：簿、修订号、坏值原样；读回后撤销 / 重做照样对上；旧档起点之前拒绝")
	var w := _walk()
	var p: P07GardenerSeedPractice = w[0]
	var st: Dictionary = w[1]
	var snaps: Array = w[2]
	var cfg := B.config({"gather.taste": "bad"})
	for i in 2:
		var got := Mod80Run.round_trip(p, cfg, st)
		p = got[0]
		cfg = got[1]
		st = got[2]
	t.eq([int(st["rev"]), (st["rows"] as Array).size(), cfg.reasons[Mod21Keys.TASTE], cfg.on(Mod21Keys.TASTE)], [2, 6, "invalid", false], "修订 2、六行、坏值照存")
	U.undo(p, st)
	U.undo(p, st)
	t.eq(_cut(U.facts(p, cfg, st)), _cut(snaps[4]), "读回后撤两笔：同当时")
	U.redo(p, st)
	t.eq(_cut(U.facts(p, cfg, st)), _cut(snaps[5]), "重做一笔：同当时")
	U.go(p, cfg, st, "start")
	t.eq(String((st["rows"] as Array).back()["id"]), "t1:1:2:6", "新动作记新修订")
	var old := Mod80Run.restore(JSON.parse_string(JSON.stringify(Mod70Run.save(w[0], B.config({}), {"done": {"d1": {"why": ""}}}))))
	var op: P07GardenerSeedPractice = old[0]
	var ost: Dictionary = old[2]
	var d0 := JSON.stringify(op.to_dict())
	t.eq([U.undo(op, ost)["why"], JSON.stringify(op.to_dict()), (old[1] as Mod21Config).sources[Mod21Keys.SOIL], (ost["done"] as Dictionary).keys()],
		[U.X_NO_EVIDENCE, d0, "key", ["d1"]], "旧档（MOD-70 存的）：起点之前无依据，拒并保留；开关与请求簿沿用")
	U.go(op, old[1], ost, "start")
	t.eq([U.undo(op, ost)["why"], JSON.stringify(op.to_dict()), U.undo(op, ost)["why"]], ["", d0, U.X_NO_EVIDENCE], "读入后的新动作可撤，撤到起点再撤仍拒")
