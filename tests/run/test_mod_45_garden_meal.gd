## MOD-45 采集到熬汤共用物品记录（[Mod45Config] [Mod45Meal] [Mod45Run]），全部在一份 L2-11 花匠演练上走（含 #1823 的 MOD-21 记载）。
## 本支不含 MOD-36：只核熬汤三步不在时只拒不写；配套副本（#1868 cf6611a32 的 core/run/mod_36/ 与 p07_trial_soup*）在时跑全部：
## 移交行（自然 / 移种 / 借地 / 接枝 / 赠送 / 自带的来源、章、UID、入囊、消耗）；章一 n4 亲采梨 + 红果串：单持熬汤 1 种 3 盾、
## 可留籽 3 种 9 盾、无历史关留籽 3 盾、直接开战 9 盾不算汤；赠梨、重复 UID、同名换件、已耗、跨章旧单、预览后关项都拒且钱物用牌经验不动；
## 自然 / 移种 / 仅接枝的经验，尝鲜满额，旧籽与留籽满额；半血不喝、首次低于一半喝一次、致死不喝；同号重发与两轮读回。
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const G := preload("res://core/run/mod_21/mod21_garden.gd")

const DRINK := "res://core/run/faith/p07_trial_soup_drink.gd"

const S1 := "06S1"
const P2 := "06P2"
const ROWS := ["06S1", "06P2", "06P3", "06S3", "06S4"]   # 五个牌位
const TASTE := ["06P3", "06P4", "06S4"]
## n4 的三件（演练固定）
const PUMPKIN := 4
const BERRY := 5
const PEAR := 6
const GIFT := 3     # 起手赠送山梨
const OWN := 2      # 起手自带蜜柚


static func _cfg(off: Array = []) -> Mod45Config:
	return Mod45Config.without(off)


static func _n4(cards: Array, cfg: Mod45Config) -> P07GardenerSeedPractice:
	var p := P.open(cards)
	G.search(p, cfg.c21, "n4")
	return p


## 钱、物品、用牌、经验、留籽、战斗数的快照
static func _snap(p: P07GardenerSeedPractice) -> String:
	var r := p.record
	return JSON.stringify([p.gold(), r["pieces"], r["uses"], int(r.get("xp", 0)), r.get("p2", {}), (r["fights"] as Array).size()])


static func _absent(t: TestCase) -> bool:
	if Mod45Keys.present36():
		return false
	var p := _n4([S1, P2], _cfg())
	t.eq(Mod45Meal.look(p, _cfg(), BERRY, PEAR)["why"], Mod45Keys.WHY_ABSENT, "MOD-36 不在：熬汤拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-45 · MOD-36 不在：预览、开战、生吃都拒，什么都不写；采集四键照常")
	if Mod45Keys.present36():
		t.check(_cfg().ready36(), "配套副本：MOD-36 在，本项只在不含 MOD-36 的分支上核")
		return
	var cfg := _cfg()
	var p := _n4([S1, P2, "06P4"], cfg)
	var before := _snap(p)
	var rec := Mod45Meal.fresh_rec()
	t.eq(Mod45Meal.look(p, cfg, BERRY, PEAR)["why"], Mod45Keys.WHY_ABSENT, "预览拒")
	t.eq(Mod45Meal.fight(p, cfg, rec, {"soup": [BERRY, PEAR], "id": "c1"})["why"], Mod45Keys.WHY_ABSENT, "带汤开战拒")
	t.eq(Mod45Meal.fight(p, cfg, rec, {})["why"], Mod45Keys.WHY_ABSENT, "普通开战也拒（本层不接管）")
	t.eq(Mod45Meal.eat(p, cfg, rec, PEAR)["why"], Mod45Keys.WHY_ABSENT, "生吃拒")
	t.eq(_snap(p), before, "钱、物品、用牌、经验、留籽、战斗数不动")
	t.eq((rec["confirms"] as Dictionary).size(), 0, "不记确认号")
	t.eq(cfg.reason(Mod45Keys.SOUP), "absent", "熬汤键 absent")
	t.check(cfg.on(Mod21Keys.TASTE), "采集键照 MOD-21 开着")
	t.eq(Mod45Meal.row(p, cfg, PEAR)["reason"], "natural", "移交行照读")


static func run_config(t: TestCase) -> void:
	t.begin("MOD-45 · 配置：一份表拆两边；缺键 = 开；false 关；坏值只停本项；未知键留着不启用；两次读回")
	var c := _cfg()
	for key in Mod45Keys.ORDER:
		if Mod45Keys.of36(key) and not c.ready36():
			continue
		t.check(c.on(key), "默认开：%s" % key)
	var raw := {"gather.taste": "yes", "seed.new": 1, "harvest.graft": false, "zz.future": true}
	var d := Mod45Config.from(raw)
	t.check(not d.on(Mod21Keys.TASTE), "采集坏值只停本项")
	t.eq(d.reason(Mod21Keys.TASTE), "invalid", "原因 invalid")
	t.check(d.on(Mod21Keys.TRANSPLANT), "其它采集键不受连累")
	t.check(not d.on(Mod21Keys.GRAFT), "显式关")
	t.eq(d.unknown.get("zz.future"), true, "未知键原样留")
	t.check(not Mod45Keys.has(&"zz.future"), "未知键不启用")
	if d.ready36():
		t.check(not d.on(Mod45Keys.SEED), "熬汤坏值只停本项")
		t.eq(d.reason(Mod45Keys.SEED), "invalid", "原因 invalid")
		t.check(d.on(Mod45Keys.SOUP), "熬汤键不受连累")
	var p := P.open([S1])
	var once := Mod45Run.round_trip(p, d, Mod45Meal.fresh_rec())
	var twice := Mod45Run.round_trip(once[0], once[1], once[2])
	t.eq(JSON.stringify((twice[1] as Mod45Config).table()), JSON.stringify(d.table()), "两次读回开关与原因不变")
	t.eq((twice[1] as Mod45Config).unknown.get("zz.future"), true, "两次读回未知键还在")
	var old := Mod45Run.restore({"practice": p.to_dict()})
	t.eq(JSON.stringify((old[1] as Mod45Config).table()), JSON.stringify(_cfg().table()), "旧档没有 mod45 = 原版全开")


static func run_rows(t: TestCase) -> void:
	t.begin("MOD-45 A1 · 移交行：自然、移种、借地、接枝、赠送、自带各按记载交来源 / 章 / UID / 入囊 / 消耗")
	var cfg := _cfg()
	var p := P.open(ROWS)
	var plain := P._add_piece(p.record, "red_berry_cluster", R.SRC_PLAIN, "o1")   # 构造：普通点可生吃件，同 MOD-21 样本
	R.note_plain(p.record, "red_berry_cluster")
	G.search(p, cfg.c21, "n2")
	var fresh: Array = p.event()["uids"]
	t.eq(G.graft(p, cfg.c21, int(fresh[0]), GIFT), R.X_OK, "n2 接枝：舍一件黑豆换赠梨入囊")
	G.buy(p, cfg.c21, "m1", ["honey_pomelo"])
	var bought := int(p.event()["uids"][0])
	t.eq(G.soil(p, cfg.c21, bought), R.X_OK, "借地：买的蜜柚入囊")
	var by := {}
	for r in Mod45Meal.rows(p, cfg):
		by[int(r["uid"])] = r
	t.eq([by[GIFT]["src"], by[GIFT]["reason"], by[GIFT]["own"]], ["gift", "s4", false], "赠梨：来源 gift，接枝入囊，不算亲采")
	t.eq([by[plain]["src"], by[plain]["reason"], by[plain]["own"]], ["plain", "p3", true], "普通点红果：移种入囊，亲采")
	t.eq([by[bought]["src"], by[bought]["reason"], by[bought]["own"]], ["shop", "s3", false], "借地蜜柚：来源 shop，借地入囊")
	t.eq([by[int(fresh[1])]["src"], by[int(fresh[1])]["reason"]], ["natural", "natural"], "自然黑豆")
	t.eq([by[int(fresh[0])]["held"], by[int(fresh[0])]["gone"]], [false, "given"], "接枝舍掉的那件：不在手、记 given")
	t.eq([by[OWN]["src"], by[OWN]["reason"]], ["own", ""], "自带蜜柚不入囊（同种已借地入囊也只算一份）")
	t.eq(int(by[GIFT]["ch"]), 1, "章号照记")
	var cfg3 := _cfg([Mod21Keys.TRANSPLANT])
	t.eq([Mod45Meal.row(p, cfg3, plain)["reason"], Mod45Meal.row(p, cfg3, plain)["own"]], ["", false], "06P3 关：普通点件不入囊、不算亲采（按没持）")
	if _absent(t):
		return
	var rec := Mod45Meal.fresh_rec()
	var lk := Mod45Meal.look(p, cfg, GIFT, int(fresh[1]))
	t.eq(lk["why"], R.X_OK, "接枝换进囊的赠梨按原规则可下锅（问题 1）")
	t.eq([lk["rows"][0]["src"], lk["rows"][0]["reason"]], ["gift", "s4"], "预览带移交行")
	var before := _snap(p)
	var bad := Mod45Meal.fight(p, cfg3, rec, {"soup": [plain, int(fresh[1])], "id": "x1"})
	t.eq(bad["why"], R.X_NOT_COUNTED, "06P3 关：普通点件不能下锅（不入囊）")
	t.eq(_snap(p), before, "拒：什么都不动")


## 章一 n4 + 红果串与梨下锅（或不下）开战：{why, kinds, shield, ready, verdict, xp, uses, dropped}
static func _a2(cards: Array, off: Array, soup: bool) -> Dictionary:
	var cfg := _cfg(off)
	var p := _n4(cards, cfg)
	var rec := Mod45Meal.fresh_rec()
	var opts := {"id": "c1", "row": {"kit": "bare", "foe": [{"dmg": 10.0, "cd": 1.0}], "seconds": 0.5}}
	if soup:
		opts["soup"] = [BERRY, PEAR]
		opts["look"] = Mod45Meal.look(p, cfg, BERRY, PEAR)
	var r := Mod45Meal.fight(p, cfg, rec, opts)
	var uses: Array = []
	for u in p.record["uses"]:
		uses.append(String(u["card"]))
	return {"why": r["why"], "kinds": int(r["plan"].get("kinds", -1)), "shield": int(r["plan"].get("shield", -1)),
		"ready": bool(r["brief"].get("ready", false)), "met": bool(Mod45Meal.verdict(r["brief"])["met"]), "xp": int(r["xp"]),
		"uses": uses, "dropped": r["dropped"], "held": [p.piece(BERRY)["held"], p.piece(PEAR)["held"]]}


static func run_shield(t: TestCase) -> void:
	t.begin("MOD-45 A2 · 章一 n4 亲采梨 + 红果串：熬汤 1 种 3 盾 / 留籽 3 种 9 盾 / 无历史关留籽 3 盾 / 直接开战 9 盾不算汤")
	if _absent(t):
		return
	var one := _a2([S1], [], true)
	t.eq([one["why"], one["kinds"], one["shield"], one["ready"], one["met"]], [R.X_OK, 1, 3, true, false], "单持熬汤：1 种 3 盾，汤备好，不达标")
	t.eq(one["held"], [false, false], "两件实扣")
	t.eq(one["uses"], [S1], "记一次 06S1")
	var keep := _a2([S1, P2], [], true)
	t.eq([keep["kinds"], keep["shield"], keep["ready"], keep["met"]], [3, 9, true, true], "可留籽：3 种 9 盾，达标")
	var off := _a2([S1, P2], [Mod45Keys.SEED], true)
	t.eq([off["kinds"], off["shield"], off["met"]], [1, 3, false], "无历史关留籽：1 种 3 盾")
	t.eq((off["dropped"] as Array).size(), 2, "没记下的两种列明")
	var bare := _a2([S1], [], false)
	t.eq([bare["kinds"], bare["shield"], bare["ready"], bare["met"]], [3, 9, false, false], "直接开战：9 盾但没做汤，不算")
	t.eq(bare["uses"], [], "不记用牌")
	t.eq(bare["held"], [true, true], "不扣料")
	for r in [one, keep, off, bare]:
		t.eq(r["xp"], 0, "下锅 / 开战不发采集经验")


static func run_refuse(t: TestCase) -> void:
	t.begin("MOD-45 A1 · 拒：赠梨、重复 UID、同名换件、已耗原料、跨章旧单；钱、物品、用牌、经验、留籽、战斗数都不动")
	if _absent(t):
		return
	var cfg := _cfg()
	var p := _n4([S1, P2, "06P4"], cfg)
	var rec := Mod45Meal.fresh_rec()
	var before := _snap(p)
	t.eq(Mod45Meal.look(p, cfg, GIFT, BERRY)["why"], R.X_NOT_COUNTED, "赠梨预览：不入囊")
	t.eq(Mod45Meal.fight(p, cfg, rec, {"soup": [GIFT, BERRY], "id": "g"})["why"], R.X_NOT_COUNTED, "赠梨入汤拒")
	t.eq(Mod45Meal.look(p, cfg, BERRY, BERRY)["why"], Mod45Meal.X_DUP, "重复 UID 预览")
	t.eq(Mod45Meal.fight(p, cfg, rec, {"soup": [BERRY, BERRY], "id": "d"})["why"], Mod45Meal.X_DUP, "重复 UID 提交拒")
	var lk := Mod45Meal.look(p, cfg, BERRY, PEAR)
	var sw := Mod45Meal.fight(p, cfg, rec, {"soup": [BERRY, GIFT], "id": "s", "look": lk})
	t.eq(sw["why"], Mod45Meal.X_SWAP, "同名换件（预览的亲采梨换成赠梨）拒")
	t.eq(sw["fresh"]["why"], R.X_NOT_COUNTED, "附新预览：赠梨不入囊")
	t.eq(_snap(p), before, "以上都不动")
	t.eq((rec["confirms"] as Dictionary).size(), 0, "拒的不占确认号")
	# 已耗：预览后生吃梨
	var ate := Mod45Meal.eat(p, cfg, rec, PEAR)
	t.eq([ate["why"], ate["xp"], ate["counted"]], [R.X_OK, 3, true], "生吃亲采梨：照原规则 3 经验")
	var mid := _snap(p)
	t.eq(Mod45Meal.fight(p, cfg, rec, {"soup": [BERRY, PEAR], "id": "u", "look": lk})["why"], Mod45Meal.X_STALE, "已耗：旧单拒")
	t.eq(Mod45Meal.fight(p, cfg, rec, {"soup": [BERRY, PEAR], "id": "u2"})["why"], R.X_GONE, "已耗：不带预览直接提交也拒")
	t.eq(_snap(p), mid, "不动")
	# 跨章
	var q := _n4([S1, P2], cfg)
	var lk2 := Mod45Meal.look(q, cfg, BERRY, PEAR)
	t.eq(lk2["why"], R.X_OK, "章一预览可熬")
	G.end_chapter(q, cfg.c21, 0)
	var q0 := _snap(q)
	var cross := Mod45Meal.fight(q, cfg, rec, {"soup": [BERRY, PEAR], "id": "x", "look": lk2})
	t.eq(cross["why"], Mod45Meal.X_STALE, "跨章旧单拒")
	t.eq(cross["fresh"]["why"], R.X_NOT_COUNTED, "新预览：上章自然件这章不入囊")
	t.eq(_snap(q), q0, "不动")


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-45 A1 · 预览后关项拒旧单；尝鲜关不挡备料；熬汤关仍可生吃；新留籽关保留历史（旧籽照算、满额照原规则）")
	if _absent(t):
		return
	var on := _cfg()
	var p := _n4([S1, P2, "06P4"], on)
	var rec := Mod45Meal.fresh_rec()
	var lk := Mod45Meal.look(p, on, BERRY, PEAR)
	var notaste := _cfg([Mod21Keys.TASTE])
	var before := _snap(p)
	var st := Mod45Meal.fight(p, notaste, rec, {"soup": [BERRY, PEAR], "id": "k1", "look": lk})
	t.eq(st["why"], Mod45Meal.X_STALE, "预览后关尝鲜：旧单拒")
	t.eq(st["fresh"]["why"], R.X_OK, "新预览：尝鲜关着照样能熬")
	t.eq(_snap(p), before, "不动")
	var ok := Mod45Meal.fight(p, notaste, rec, {"soup": [BERRY, PEAR], "id": "k2", "look": st["fresh"]})
	t.eq([ok["why"], int(ok["plan"]["shield"]), ok["xp"]], [R.X_OK, 9, 0], "按新预览提交：9 盾，不发经验")
	# 熬汤关
	var nosoup := _cfg([Mod45Keys.SOUP])
	var q := _n4([S1, P2, "06P4"], nosoup)
	var r2 := Mod45Meal.fresh_rec()
	t.eq(Mod45Meal.look(q, nosoup, BERRY, PEAR)["why"], "soup_off", "熬汤关：预览 soup_off")
	var q0 := _snap(q)
	t.eq(Mod45Meal.fight(q, nosoup, r2, {"soup": [BERRY, PEAR], "id": "n1"})["why"], "soup_off", "带汤开战拒")
	t.eq(_snap(q), q0, "不动")
	var raw := Mod45Meal.eat(q, nosoup, r2, PEAR)
	t.eq([raw["why"], raw["xp"]], [R.X_OK, 3, ], "仍可生吃，尝鲜照给 3 经验")
	t.eq(R.kept(q.record, 1), ["mountain_pear"], "留籽开着：梨记下")
	# 旧籽：吃梨记下后关留籽，再熬南瓜 + 红果
	var noseed := _cfg([Mod45Keys.SEED])
	var hist := _n4([S1, P2], on)
	var r3 := Mod45Meal.fresh_rec()
	Mod45Meal.eat(hist, on, r3, PEAR)
	var f3 := Mod45Meal.fight(hist, noseed, r3, {"soup": [PUMPKIN, BERRY], "id": "h1"})
	t.eq([f3["why"], int(f3["plan"]["kinds"]), int(f3["plan"]["shield"])], [R.X_OK, 1, 3], "关留籽：旧籽（梨）照算 1 种 3 盾，新的两种不记")
	t.eq(R.kept(hist.record, 1), ["mountain_pear"], "历史保留")
	# 留籽满额：开着时梨 + 南瓜记满两格，红果不记
	var full := _n4([S1, P2], on)
	var r4 := Mod45Meal.fresh_rec()
	Mod45Meal.eat(full, on, r4, PEAR)
	var f4 := Mod45Meal.fight(full, on, r4, {"soup": [PUMPKIN, BERRY], "id": "f1"})
	t.eq([int(f4["plan"]["kinds"]), int(f4["plan"]["shield"])], [2, 6], "留籽满额：2 种 6 盾")
	t.eq(R.kept(full.record, 1), ["mountain_pear", "big_pumpkin"], "满额后红果不再记")


static func run_xp(t: TestCase) -> void:
	t.begin("MOD-45 A1 · 经验：自然亲采 3、移种 3（06P3 关 0）、仅靠接枝 0、尝鲜满额 0；下锅与读回都不发")
	if _absent(t):
		return
	var cfg := _cfg()
	var p := P.open(TASTE)
	var plain := P._add_piece(p.record, "honeydew", R.SRC_PLAIN, "o1")   # 构造：普通点可生吃件
	R.note_plain(p.record, "honeydew")
	G.search(p, cfg.c21, "n4")
	var fresh: Array = p.event()["uids"]
	var rec := Mod45Meal.fresh_rec()
	t.eq(Mod45Meal.eat(p, cfg, rec, int(fresh[2]))["xp"], 3, "自然亲采梨 3")
	t.eq(Mod45Meal.eat(p, cfg, rec, plain)["xp"], 3, "移种普通点蜜瓜 3")
	var g := P.open(TASTE)
	G.search(g, cfg.c21, "n2")
	G.graft(g, cfg.c21, int(g.event()["uids"][0]), GIFT)
	var rg := Mod45Meal.fresh_rec()
	var eg := Mod45Meal.eat(g, cfg, rg, GIFT)
	t.eq([eg["why"], eg["counted"], eg["xp"]], [R.X_OK, true, 0], "仅靠接枝入囊的赠梨：算数但 0 经验")
	var n := P.open(TASTE)
	var pl2 := P._add_piece(n.record, "honeydew", R.SRC_PLAIN, "o1")
	R.note_plain(n.record, "honeydew")
	t.eq(Mod45Meal.eat(n, _cfg([Mod21Keys.TRANSPLANT]), Mod45Meal.fresh_rec(), pl2)["xp"], 0, "06P3 关：移种件 0")
	var m := _n4(TASTE, cfg)
	(m.record["p4"] as Dictionary)["1"] = ["a", "b", "c", "d"]   # 构造：本章尝鲜四种已满
	t.eq(Mod45Meal.eat(m, cfg, Mod45Meal.fresh_rec(), PEAR)["xp"], 0, "尝鲜满额：0")
	var s := _n4([S1, P2, "06P4"], cfg)
	var rs := Mod45Meal.fresh_rec()
	var f := Mod45Meal.fight(s, cfg, rs, {"soup": [BERRY, PEAR], "id": "c1"})
	t.eq(f["xp"], 0, "下锅不发经验（梨与红果都没尝过）")
	var back := Mod45Run.round_trip(s, cfg, rs)
	back = Mod45Run.round_trip(back[0], back[1], back[2])
	t.eq(int((back[0] as P07GardenerSeedPractice).record["xp"]), 0, "两轮读回不发经验")
	t.eq(R.tasted((back[0] as P07GardenerSeedPractice).record, 1), [], "尝鲜历史没被下锅写入")


static func run_drink(t: TestCase) -> void:
	t.begin("MOD-45 A2 · 战中喝汤：正好半血不喝；首次低于一半喝一次；致死不喝；重复确认不扣料不开战；两轮读回")
	if _absent(t):
		return
	t.check(ResourceLoader.exists(DRINK), "T36 喝汤用例脚本在（配套）")
	var cases: Dictionary = load(DRINK).CASES
	var got := {}
	for key in ["half", "below", "lethal"]:
		var cfg := _cfg()
		var p := _n4([S1, P2], cfg)
		var rec := Mod45Meal.fresh_rec()
		var row: Dictionary = (cases[key] as Dictionary).duplicate(true)
		row["kit"] = "bare"
		var lk := Mod45Meal.look(p, cfg, BERRY, PEAR)
		var f := Mod45Meal.fight(p, cfg, rec, {"soup": [BERRY, PEAR], "row": row, "id": "c-" + key, "look": lk})
		t.eq([f["why"], int(f["plan"]["shield"])], [R.X_OK, 9], "%s：实战 9 盾带汤" % key)
		got[key] = f["brief"]
		var mid := _snap(p)
		var again := Mod45Meal.fight(p, cfg, rec, {"soup": [BERRY, PEAR], "row": row, "id": "c-" + key, "look": lk})
		t.check(bool(again["replay"]), "%s：同号重发只回第一次" % key)
		t.eq(JSON.stringify(again["brief"]), JSON.stringify(f["brief"]), "%s：结果同第一次" % key)
		t.eq(_snap(p), mid, "%s：不再扣料、不再开战" % key)
		var back := Mod45Run.round_trip(p, cfg, rec)
		back = Mod45Run.round_trip(back[0], back[1], back[2])
		var p2: P07GardenerSeedPractice = back[0]
		var re := Mod45Meal.fight(p2, back[1], back[2], {"soup": [BERRY, PEAR], "row": row, "id": "c-" + key})
		t.check(bool(re["replay"]), "%s：两轮读回后同号仍只回第一次" % key)
		t.eq(_snap(p2), mid, "%s：读回后重发也不动" % key)
	t.eq(int(got["half"]["soup"]), -1, "正好半血：不喝")
	t.check(int(got["below"]["soup"]) > 0, "首次低于一半：喝一次")
	t.eq(int(got["lethal"]["soup"]), -1, "致死：不喝")
	t.check(int(got["lethal"]["end"]) <= 0, "致死这场确实倒下")


static func run_original(t: TestCase) -> void:
	t.begin("MOD-45 · 全开与直接调 MOD-36（同一份演练）逐字一致")
	if _absent(t):
		return
	var cfg := _cfg()
	var a := _n4([S1, P2, "06P4"], cfg)
	var b := _n4([S1, P2, "06P4"], cfg)
	var s: Variant = load(Mod45Keys.M36_SOUP)
	var ra := Mod45Meal.fresh_rec()
	var rb: Dictionary = s.fresh_rec()
	Mod45Meal.eat(a, cfg, ra, PUMPKIN)
	s.eat(b, cfg.c36, rb, PUMPKIN)
	var fa := Mod45Meal.fight(a, cfg, ra, {"soup": [BERRY, PEAR], "id": "c1"})
	var fb: Dictionary = s.fight(b, cfg.c36, rb, {"soup": [BERRY, PEAR], "id": "c1"})
	t.eq(JSON.stringify(fa["brief"]), JSON.stringify(fb["brief"]), "开场与战斗摘要一致")
	t.eq(JSON.stringify(a.to_dict()), JSON.stringify(b.to_dict()), "演练记录逐字一致")
