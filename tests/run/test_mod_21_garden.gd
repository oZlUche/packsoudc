## MOD-21 花匠四个开关（[Mod21Config] [Mod21Garden] [Mod21Run]），全部在 L2-11 原规则与原演练（真服务，含 #1823）上跑：
## 默认全开与直接调原演练逐字一致；06P3 / 06P4 关着按没持算（不入囊、不发新经验，历史不删不补）；
## 06S3 / 06S4 预览后关再提交不耗实物、不动事件、不换旧目标、不写用牌；已成交的当章目标留到原失效点，关着不能续期；
## 无牌、同种、旧回调、换章照原服务；同一起点七种开关组合对照（逐件来源、入囊原因、亲采、经验、用牌、金、下战盾）；两次存读。
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const G := preload("res://core/run/mod_21/mod21_garden.gd")

const ALL4 := ["06P3", "06P4", "06S3", "06S4"]
const OFF_PASSIVE := {"gather.transplant": false, "gather.taste": false}


static func _cfg(raw: Dictionary) -> Mod21Config:
	return Mod21Config.from(raw)


## 同原 run_route，但每一步经开关层
static func _route(key: String, variant: String, cfg: Mod21Config, cards: Array) -> P07GardenerSeedPractice:
	var p := P.open([] if variant == P.NONE else cards)
	var start: Array = []
	for q in p.pieces():
		start.append(int(q["uid"]))
	var found: Array = []
	for step in P.ROUTES.get(key, []):
		var st: Dictionary = step
		if st.has("card") and variant != P.USE:
			if String(st["do"]) == "end":
				G.end_chapter(p, cfg, 0)
			continue
		var n0 := p.pieces().size()
		match String(st["do"]):
			"search":
				G.search(p, cfg, String(st["at"]))
			"buy":
				G.buy(p, cfg, String(st["at"]), st["ids"])
			"eat":
				G.eat(p, cfg, P._ref(st["ref"], start, found))
			"cook":
				G.cook(p, cfg, P._ref(st["ref"], start, found))
			"soil":
				G.soil(p, cfg, P._ref(st["ref"], start, found))
			"graft":
				G.graft(p, cfg, P._ref(st["give"], start, found), P._ref(st["keep"], start, found))
			"end":
				G.end_chapter(p, cfg, P._ref(st["ref"], start, found))
		for i in range(n0, p.pieces().size()):
			found.append(int(p.pieces()[i]["uid"]))
	return p


static func _rec(p: P07GardenerSeedPractice) -> String:
	return JSON.stringify(p.to_dict())


static func run_config(t: TestCase) -> void:
	t.begin("MOD-21 · 配置：未设置 = 原版全开；写 false 关；坏值只停本项；服务不在 = absent；资格还要持牌；只有被动牌从持牌表拿掉")
	t.check(Mod21Keys.present(), "L2-11：花匠演练与规则在")
	var c := _cfg({})
	t.eq([c.off_cards(), c.filter(ALL4)], [[] as Array[String], ALL4], "默认全开：不拿掉任何牌")
	c = _cfg({"gather.taste": false, "deal.soil": false, "harvest.graft": "x", "zz": 1})
	t.eq([c.on(Mod21Keys.TASTE), c.on(Mod21Keys.SOIL), c.on(Mod21Keys.GRAFT), c.sources[Mod21Keys.GRAFT], c.off_cards(), c.unknown],
		[false, false, true, "invalid", ["06P4"] as Array[String], {"zz": 1}], "关尝鲜、借地：只拿掉 06P4；接枝坏值仍开；未知键留")
	t.eq(Mod21Config.from({}, false).off_cards(), ["06P3", "06P4"] as Array[String], "服务不在：四项全关（被动两张拿掉）")
	t.eq(Mod21Config.from({}, false).reasons[Mod21Keys.SOIL], "absent", "服务不在：absent")
	var p := P.open(["06P4"])
	var el := G.eligibility(p, c)
	t.eq([el["gather.transplant"]["reason"], el["gather.taste"]["reason"], el["deal.soil"]["reason"], el["harvest.graft"]["reason"]],
		["not_held", "disabled", "disabled", "not_held"], "资格：开着也不补牌（not_held）；关着 disabled")
	t.eq(p.held(), ["06P4"] as Array[String], "持牌事实不动")


static func run_default_parity(t: TestCase) -> void:
	t.begin("MOD-21 · 默认全开：七条样本路线、三种用法，经开关层与原演练逐字一致")
	var on := _cfg({})
	var cards := ["06P2", "06P3", "06P4", "06S2", "06S3"]
	for key in P.ROUTE_KEYS:
		for v in P.VARIANTS:
			var use: Array = ["06P4", "06S4", "06P3", "06S2", "06P2"] if key == "graft" else cards
			var raw := P.run_route(key, v, {"cards": use})
			var mine := _route(key, v, on, use)
			t.eq(_rec(mine), _rec(raw), "%s / %s：逐字一致" % [key, v])


static func run_soil_preview_off(t: TestCase) -> void:
	t.begin("MOD-21 A1 · 06S3 借地：预览后关再提交 = 拒绝，不动件、事件、用牌、金、旧目标；重开照原服务；借地只看本笔购买")
	var on := _cfg({})
	var off := _cfg({"deal.soil": false})
	var p := P.open(ALL4)
	G.buy(p, on, "m1", ["honey_pomelo", "cabbage"])
	var bought: Array = p.event()["uids"]
	var look := G.soil_look(p, on, int(bought[0]))
	t.eq([String(look["why"]), int(look["after"]["kinds"]) > int(look["before"]["kinds"])], ["", true], "开着预览：可借，入囊种类变多")
	var snap := _rec(p)
	t.eq(G.soil(p, off, int(bought[0])), "disabled", "预览后关再提交：disabled")
	t.eq(_rec(p), snap, "记录逐字不变（不耗、不收、不写用牌、事件未用）")
	t.eq(String(G.soil_look(p, off, int(bought[0]))["why"]), "disabled", "关着预览：disabled，什么都不变")
	t.eq(G.soil(p, on, int(p.pieces()[1]["uid"])), R.X_NOT_HERE, "重开：自带件不是本笔购买（原服务 not_here）")
	t.eq(G.soil(p, on, int(bought[0])), "", "重开：本笔购买照原服务借地")
	t.eq(G.soil(p, on, int(bought[1])), R.X_USED, "同一笔再借：原服务 used（旧回调）")
	t.eq([p.gold(), p.record["uses"].size()], [P.PT.GOLD - 2 * P.PT.PRICE, 1], "只收买价一次，用牌一次")
	var q := P.open(["06P4"])
	G.buy(q, on, "m1", ["cabbage"])
	t.eq(G.soil(q, on, int(q.event()["uids"][0])), R.X_NOT_HELD, "无牌：原服务 not_held")


static func run_graft_preview_off(t: TestCase) -> void:
	t.begin("MOD-21 A1 · 06S4 接枝：预览后关再提交 = 拒绝，舍弃件仍在手、旧件不入囊；重开照原服务；接枝只看本次收获；同种照原服务")
	var on := _cfg({})
	var off := _cfg({"harvest.graft": false})
	var p := P.open(ALL4)
	var gift := int(p.pieces()[2]["uid"])
	G.search(p, on, "n2")
	var fresh: Array = p.event()["uids"]
	t.eq(String(G.graft_look(p, on, int(fresh[0]), gift)["why"]), "", "开着预览：可接")
	var snap := _rec(p)
	t.eq(G.graft(p, off, int(fresh[0]), gift), "disabled", "预览后关再提交：disabled")
	t.eq([_rec(p), bool(p.piece(int(fresh[0]))["held"]), G.reason_of(p, on, gift)], [snap, true, ""], "不耗舍弃件、不换目标、赠品仍不入囊")
	t.eq(G.graft(p, on, gift, int(fresh[0])), R.X_NOT_HERE, "舍弃件不是本次收获：原服务 not_here")
	t.eq(G.graft(p, on, int(fresh[0]), int(p.pieces()[0]["uid"])), R.X_SAME, "同种（黑豆换黑豆）：原服务 same")
	t.eq(G.graft(p, on, int(fresh[0]), gift), "", "重开：照原服务接枝")
	t.eq([G.reason_of(p, on, gift), p.record["uses"].size()], [R.R_S4, 1], "赠品经接枝入囊，用牌一次")
	t.eq(G.graft(p, on, int(fresh[1]), int(p.pieces()[1]["uid"])), R.X_USED, "同一收获再接：原服务 used")


static func run_target_kept(t: TestCase) -> void:
	t.begin("MOD-21 A1 · 已成交的当章目标关着照算，到原失效点（换章）为止；关着不能续期、不能换新目标；未关项照常")
	var on := _cfg({})
	var no_s := _cfg({"deal.soil": false, "harvest.graft": false})
	var p := P.open(ALL4)
	var gift := int(p.pieces()[2]["uid"])
	G.buy(p, on, "m1", ["honey_pomelo"])
	var pom := int(p.event()["uids"][0])
	G.soil(p, on, pom)
	G.search(p, on, "n2")
	G.graft(p, on, int(p.event()["uids"][0]), gift)
	t.eq([G.reason_of(p, no_s, pom), G.reason_of(p, no_s, gift)], [R.R_S3, R.R_S4], "两项关掉：已借地、已接枝的目标照算")
	G.buy(p, no_s, "m1", ["cabbage"])
	var cab := int(p.event()["uids"][0])
	t.eq(G.soil(p, no_s, cab), "disabled", "关着：新一笔不能借地（不能换目标）")
	t.eq(int(p.record["s3"]["uid"]), pom, "旧目标不换")
	G.search(p, no_s, "n4")
	t.eq(G.graft(p, no_s, int(p.event()["uids"][0]), int(p.pieces()[0]["uid"])), "disabled", "关着：新收获不能接枝")
	t.eq(G.eat(p, no_s, int(p.event()["uids"][2]))["xp"], 3, "未关项照常：自然山梨尝鲜 3")
	G.end_chapter(p, no_s)
	t.eq([G.reason_of(p, no_s, pom), G.reason_of(p, no_s, gift)], ["", ""], "换章：两个目标照原规则失效")
	t.eq(G.end_chapter(p, on), "", "第二章照常结束")
	t.eq(p.record["uses"].size(), 2, "关着没有写用牌")


static func run_taste_off(t: TestCase) -> void:
	t.begin("MOD-21 A2 · 关尝鲜：不发新经验，旧经验与尝鲜历史不删、不补发；重开后只认之后合法的一口；生吃本身照常")
	var on := _cfg({})
	var off := _cfg({"gather.taste": false})
	var p := P.open(["06P4"])
	G.search(p, on, "n3")
	var honey := int(p.event()["uids"][2])
	G.search(p, on, "n4")
	var berry := int(p.event()["uids"][1])
	var pear := int(p.event()["uids"][2])
	t.eq(G.eat(p, on, honey), {"why": "", "xp": 3, "counted": true}, "开着：自然蜜瓜 3")
	t.eq(G.taste_look(p, off, berry), 0, "关着预览：0")
	t.eq(G.eat(p, off, berry), {"why": "", "xp": 0, "counted": true}, "关着：照样生吃、计入，经验 0")
	t.eq([int(p.record["xp"]), R.tasted(p.record, 1)], [3, ["honeydew"]], "历史不删、不添")
	t.eq(G.eat(p, on, pear)["xp"], 3, "重开：之后合法的一口照发")
	t.eq([int(p.record["xp"]), R.tasted(p.record, 1)], [6, ["honeydew", "mountain_pear"]], "关着吃掉的莓果不补发")


static func run_transplant_off(t: TestCase) -> void:
	t.begin("MOD-21 A2 · 关移种：普通点件不入囊、无亲采身份（生吃 0）；前两种记录照记；普通点仅靠接枝进囊仍是 0；重开即按原资格")
	var on := _cfg({})
	var off := _cfg({"gather.transplant": false})
	var p := P.open(["06P3", "06P4", "06S4"])
	G.search(p, off, "o1")
	var turnip := int(p.pieces()[3]["uid"])
	t.eq(R.plain_first(p.record, 1), ["turnip"], "前两种记录照记（原演练的事实）")
	t.eq([G.reason_of(p, off, turnip), G.reason_of(p, on, turnip)], ["", R.R_P3], "关着不入囊；重开按原资格入囊")
	var u := P._add_piece(p.record, "honeydew", R.SRC_PLAIN, "o1")     # 构造：普通点可生吃件（同 test_qa_gardener_taste）
	R.note_plain(p.record, "honeydew")
	t.eq([G.own_pick(p, off, u), G.own_pick(p, on, u), G.taste_look(p, off, u), G.taste_look(p, on, u)], [false, true, 0, 3],
		"亲采依据：关着无、开着有；经验 0 / 3")
	G.search(p, off, "n2")
	t.eq(G.graft(p, off, int(p.event()["uids"][0]), u), "", "关移种：普通蜜瓜不入囊，可被接枝")
	t.eq([G.reason_of(p, off, u), G.eat(p, off, u)], [R.R_S4, {"why": "", "xp": 0, "counted": true}], "仅靠接枝进囊：生吃 0")


static func run_a2_sample(t: TestCase) -> void:
	t.begin("MOD-21 A2 · 同一起点七种组合：经验、计入、用牌、金、两场下战盾（含两次存读）")
	# [raw, xp, 计入 {uid: counted}, uses, shield, kinds]
	var rows := [
		[{}, 6, [false, true, true, true, true], ["06S4", "06S3"], [9, 3], [3, 1]],
		[{"gather.taste": false}, 0, [false, true, true, true, true], ["06S4", "06S3"], [9, 3], [3, 1]],
		[{"gather.transplant": false}, 3, [false, true, false, true, true], ["06S4", "06S3"], [9, 3], [3, 1]],
		[OFF_PASSIVE.merged({"harvest.graft": false}), 0, [false, false, false, true, true], ["06S3"], [9, 6], [3, 2]],
		[OFF_PASSIVE.merged({"deal.soil": false}), 0, [false, true, false, true, false], ["06S4"], [6, 3], [2, 1]],
		[OFF_PASSIVE.merged({"deal.soil": false, "harvest.graft": false}), 0, [false, false, false, true, false], [], [6, 6], [2, 2]],
	]
	for row in rows:
		var s := Mod21Run.sample(_cfg(row[0]))
		var counted: Array = []
		for u in ["2", "3", "4", "7", "8"]:
			counted.append(bool(s["eats"][u]["counted"]))
		t.eq([s["xp"], counted, s["uses"], s["shield"], s["kinds"], s["gold"], s["p3"]],
			[row[1], row[2], row[3], row[4], row[5], P.PT.GOLD - P.PT.PRICE, [Mod21Run.PLAIN_FRUIT]], "%s" % JSON.stringify(row[0]))
	var all := Mod21Run.sample(_cfg({}))
	var e: Dictionary = all["eats"]
	t.eq([e["7"]["xp"], e["4"]["xp"], e["3"]["xp"], e["8"]["xp"], e["2"]["xp"]], [3, 3, 0, 0, 0],
		"全开：自然收种 3、合格移种 3、赠品（接枝）0、购买（借地）0、自带 0")
	t.eq([e["8"]["id"], e["8"]["src"], e["2"]["id"], e["2"]["src"]], ["honey_pomelo", "shop", "honey_pomelo", "own"], "同名不同来源：购买计入、自带不计")
	t.eq(all["at_graft"]["3"]["why"], R.R_S4, "接枝后赠品按 s4 入囊")
	t.eq([all["at_soil"]["8"]["why"], all["at_soil"]["8"]["own"]], [R.R_S3, false], "借地后购买件按 s3 入囊，无亲采")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-21 · 存读：开关快照随演练存读两轮不变；旧档无快照 = 原版全开（missing）；关着的项读回仍关")
	var cfg := _cfg({"gather.taste": false, "deal.soil": false})
	var p := P.open(ALL4)
	G.search(p, cfg, "n3")
	var a := Mod21Run.round_trip(p, cfg)
	var b := Mod21Run.round_trip(a[0], a[1])
	t.eq([_rec(b[0]), JSON.stringify((b[1] as Mod21Config).to_dict())], [_rec(p), JSON.stringify(cfg.to_dict())], "两轮逐字一致")
	t.eq([(b[1] as Mod21Config).on(Mod21Keys.TASTE), (b[1] as Mod21Config).on(Mod21Keys.GRAFT)], [false, true], "关着读回仍关")
	var old := Mod21Run.restore(p.to_dict())
	t.eq([(old[1] as Mod21Config).sources[Mod21Keys.SOIL], (old[1] as Mod21Config).off_cards()], ["missing", [] as Array[String]], "旧档：missing，全开")
	t.eq(_rec(old[0]), _rec(p), "旧档演练原样")
