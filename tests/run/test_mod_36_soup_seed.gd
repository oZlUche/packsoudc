## MOD-36 06S1 新熬汤 / 06P2 新留籽两个开关（[Mod36Config] [Mod36Soup] [Mod36Run]），全部在 L2-11 原演练与原战斗上跑：
## 默认全开与原 soup_look / eat / fight 逐字一致；n4 亲采梨 + 红果串：单持熬汤开场 3、加留籽 9、关新留籽无历史回 3；
## 未熬汤的 9 不算做汤成功；赠梨、同种、名额已满；熬汤关着拒带汤请求不扣料，普通开战与生吃照常；留籽关着旧留籽照算、
## 新的不记；预览后关闭 = 拒并给新预览；重复确认只回第一次；汤按本场快照结算（半血、致死不喝，低于一半只喝一次，
## 24 基础 + 06P1 额外档，不过上限）；两次存读。
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const D := preload("res://core/run/faith/p07_trial_soup_drink.gd")

const S1 := "06S1"
const P2 := "06P2"
const P1 := "06P1"


static func _cfg(off: Array) -> Mod36Config:
	return Mod36Config.without(off)


## 开局 + 搜 [param at]；起手 1 黑豆 2 蜜柚 3 赠梨；n4 → 4 南瓜 5 红果串 6 亲采梨；再搜 n2 → 7 8 9 黑豆
static func _p(cards: Array, at: Array = ["n4"]) -> P07GardenerSeedPractice:
	var p := P.open(cards)
	for k in at:
		p.search(String(k))
	return p


static func _rec_of(p: P07GardenerSeedPractice) -> String:
	return JSON.stringify(p.record)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-36 · 配置：未设置开；false 关；非布尔只停本项；原演练不在 = absent")
	t.check(Mod36Keys.present(), "L2-11：花匠演练在")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认全开")
	var c := Mod36Config.from({"soup.new": "no", "zz": 1})
	t.eq([c.reasons[Mod36Keys.SOUP], c.on(Mod36Keys.SEED), c.unknown.has("zz")], ["invalid", true, true], "坏值只停本项，未知键留着不启用")
	t.eq(Mod36Config.from({}, false).reasons[Mod36Keys.SEED], "absent", "原演练不在")
	t.eq(Mod36Config.from_dict(Mod36Config.from({"seed.new": false}).to_dict()).off_keys(), ["seed.new"] as Array[String], "读回一致")


static func run_all_on_same(t: TestCase) -> void:
	t.begin("MOD-36 · 全开 = 原服务：预览、生吃、带汤开战逐字一致")
	var a := _p([S1, P2])
	var b := _p([S1, P2])
	var lk := Mod36Soup.look(a, _cfg([]), 6, 5)
	var orig := b.soup_look(6, 5)
	t.eq([lk["why"], JSON.stringify(lk["after"]), JSON.stringify(lk["diff"])], [orig["why"], JSON.stringify(orig["after"]), JSON.stringify(orig["diff"])], "预览同原")
	var rec := Mod36Soup.fresh_rec()
	Mod36Soup.eat(a, _cfg([]), rec, 2)
	b.eat(2)
	var r := Mod36Soup.fight(a, _cfg([]), rec, {"soup": [6, 5]})
	b.fight({"soup": [6, 5]})
	t.eq(_rec_of(a), _rec_of(b), "记录逐字同原（扣料、留籽、用牌、开场、战斗）")
	t.eq([r["why"], int(r["plan"]["shield"])], ["", 9], "开场 9 盾")


static func run_n4_shields(t: TestCase) -> void:
	t.begin("MOD-36 · A2 n4 亲采梨 + 红果串：3 / 9 / 关新留籽回 3；未熬汤的 9 不算")
	var rows := [[[S1], [], 3, "shield"], [[S1, P2], [], 9, ""], [[S1, P2], [Mod36Keys.SEED], 3, "shield"]]
	for row in rows:
		var p := _p(row[0])
		var rec := Mod36Soup.fresh_rec()
		var r := Mod36Soup.fight(p, _cfg(row[1]), rec, {"soup": [6, 5]})
		var b: Dictionary = r["brief"]
		var v := Mod36Soup.verdict(b)
		t.eq([int(b["shield"]), b["ready"], v["why"]], [row[2], true, row[3]], "%s 关 %s：开场 %d" % [str(row[0]), str(row[1]), row[2]])
		t.eq([p.piece(6)["gone"], p.piece(5)["gone"], p.piece(4)["held"]], ["soup", "soup", true], "梨、红果串进汤，南瓜在手")
	var p0 := _p([S1, P2])
	var r0 := Mod36Soup.fight(p0, _cfg([]), Mod36Soup.fresh_rec(), {})
	t.eq([int(r0["brief"]["shield"]), r0["brief"]["ready"], Mod36Soup.verdict(r0["brief"])["why"]], [9, false, "soup"], "不熬汤开场也 9，但判没做汤")
	var p1 := _p([S1, P2])
	var r1 := Mod36Soup.fight(p1, _cfg([Mod36Keys.SEED]), Mod36Soup.fresh_rec(), {"soup": [6, 5]})
	t.eq(r1["dropped"], ["mountain_pear", "red_berry_cluster"], "关新留籽：两种没记")
	t.eq(R_kept(p1), [], "本章留籽仍空")


static func R_kept(p: P07GardenerSeedPractice) -> Array:
	return (p.record["p2"] as Dictionary).get(str(p.chapter()), [])


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-36 · 赠梨、同种、名额已满")
	var p := _p([S1, P2])
	t.eq(Mod36Soup.look(p, _cfg([]), 3, 5)["why"], "not_counted", "赠梨不计种类：拒")
	t.eq(Mod36Soup.look(p, _cfg([]), 3, 6)["why"], "same", "赠梨 + 亲采梨同种：拒")
	t.eq(Mod36Soup.look(p, _cfg([Mod36Keys.SEED]), 3, 6)["why"], "same", "留籽关着同样拒")
	var before := _rec_of(p)
	t.eq(Mod36Soup.fight(p, _cfg([Mod36Keys.SEED]), Mod36Soup.fresh_rec(), {"soup": [3, 5]})["why"], "not_counted", "确认也拒")
	t.eq(_rec_of(p), before, "拒 = 一字不动")
	# 名额：先生吃梨、红果串（两种记满），再熬南瓜 + 黑豆
	for off in [[], [Mod36Keys.SEED]]:
		var a := _p([S1, P2], ["n4", "n2"])
		var b := _p([S1, P2], ["n4", "n2"])
		var rec := Mod36Soup.fresh_rec()
		for u in [6, 5]:
			Mod36Soup.eat(a, _cfg([]), rec, u)
			b.eat(u)
		var r := Mod36Soup.fight(a, _cfg(off), rec, {"soup": [4, 7]})
		b.fight({"soup": [4, 7]})
		t.eq([r["kept"], r["dropped"], int(r["brief"]["shield"])], [[], [], 9], "名额已满（关 %s）：不再记，开场 9" % str(off))
		t.eq(JSON.stringify([a.record["pieces"], a.record["p2"], a.record["uses"], a.record["fights"]]), JSON.stringify([b.record["pieces"], b.record["p2"], b.record["uses"], b.record["fights"]]), "关 %s：与原 fight 同（本层自走一场也同）" % str(off))


static func run_soup_off(t: TestCase) -> void:
	t.begin("MOD-36 · 熬汤关着：拒带汤请求，不扣料不开战；普通开战、生吃照常")
	var p := _p([S1, P2])
	var rec := Mod36Soup.fresh_rec()
	var off := _cfg([Mod36Keys.SOUP])
	t.eq(Mod36Soup.look(p, off, 6, 5)["why"], "soup_off", "预览给原因")
	var before := _rec_of(p)
	t.eq(Mod36Soup.fight(p, off, rec, {"soup": [6, 5], "id": "c1"})["why"], "soup_off", "旧备料请求拒")
	t.eq([_rec_of(p), (rec["confirms"] as Dictionary).size()], [before, 0], "不扣料、不开战、不记确认")
	t.eq(Mod36Soup.eat(p, off, rec, 2)["why"], "", "生吃照常")
	var r := Mod36Soup.fight(p, off, rec, {})
	t.eq([r["why"], int(r["brief"]["shield"]), r["brief"]["ready"]], ["", 9, false], "普通开战照常（9 盾，没汤）")


static func run_seed_off_history(t: TestCase) -> void:
	t.begin("MOD-36 · 留籽关着：此前合法留籽照算，新的不记，不替玩家换料")
	var shields: Array = []
	for off in [[], [Mod36Keys.SEED]]:
		var p := _p([S1, P2])
		var rec := Mod36Soup.fresh_rec()
		Mod36Soup.eat(p, _cfg([]), rec, 6)
		var r := Mod36Soup.fight(p, _cfg(off), rec, {"soup": [5, 4]})
		shields.append([int(r["brief"]["shield"]), R_kept(p)])
	t.eq(shields, [[6, ["mountain_pear", "red_berry_cluster"]], [3, ["mountain_pear"]]], "开着：梨 + 红果串 6；关着：旧梨照算 3")
	var q := _p([S1, P2])
	var rq := Mod36Soup.fresh_rec()
	var e := Mod36Soup.eat(q, _cfg([Mod36Keys.SEED]), rq, 6)
	t.eq([e["why"], e["dropped"], R_kept(q), q.piece(6)["gone"]], ["", ["mountain_pear"], [], "eaten"], "关着生吃：照吃，不记留籽")
	t.eq(int(Mod36Soup.look(q, _cfg([Mod36Keys.SEED]), 5, 4)["after"]["shield"]), 0, "预览照关着的规则算（0）")


static func run_stale_and_replay(t: TestCase) -> void:
	t.begin("MOD-36 · 预览后关闭 = 拒并刷新；重复确认只回第一次")
	var p := _p([S1, P2])
	var rec := Mod36Soup.fresh_rec()
	var lk := Mod36Soup.look(p, _cfg([]), 6, 5)
	t.eq(int(lk["after"]["shield"]), 9, "开着预览 9")
	var before := _rec_of(p)
	var r := Mod36Soup.fight(p, _cfg([Mod36Keys.SEED]), rec, {"soup": [6, 5], "look": lk, "id": "c1"})
	t.eq([r["why"], int(r["fresh"]["after"]["shield"]), _rec_of(p) == before], ["stale", 3, true], "关留籽后拿旧预览确认：拒，新预览 3，一字不动")
	t.eq(Mod36Soup.fight(p, _cfg([Mod36Keys.SOUP]), rec, {"soup": [6, 5], "look": lk})["why"], "soup_off", "关熬汤后：拒")
	var r1 := Mod36Soup.fight(p, _cfg([Mod36Keys.SEED]), rec, {"soup": [6, 5], "look": r["fresh"], "id": "c1"})
	var r2 := Mod36Soup.fight(p, _cfg([]), rec, {"soup": [6, 5], "id": "c1"})
	t.eq([r1["why"], r2["replay"], int(r2["brief"]["shield"]), (p.record["fights"] as Array).size()], ["", true, 3, 1], "按新预览确认 3；同号再来回第一次，不再开战")


static func run_drink(t: TestCase) -> void:
	t.begin("MOD-36 · 汤按本场快照结算：同原战斗（半血 / 致死不喝，低于一半只喝一次，24 + 06P1 档，不过上限）")
	for key in D.ORDER:
		for with_p1 in [false, true]:
			var cards: Array = [S1, P2, P1] if with_p1 else [S1, P2]
			var p := _p(cards)
			var row: Dictionary = (D.CASES[key] as Dictionary).duplicate(true)
			row["kit"] = "bare"
			var b: Dictionary = Mod36Soup.fight(p, _cfg([]), Mod36Soup.fresh_rec(), {"soup": [6, 5], "row": row})["brief"]
			var o := D.play(key, with_p1)
			t.eq([b["shield"], b["soup"], b["mix"], b["end"], b["max"]], [o["shield"], o["soup"], o["mix"], o["end"], o["max"]], "%s %s：同原" % [key, "06P1" if with_p1 else "无 06P1"])
			t.check(int(b["end"]) <= int(b["max"]), "%s：不过上限" % key)
			if key == "half" or key == "lethal" or key == "full":
				t.eq(b["soup"], -1, "%s：不喝" % key)
			else:
				t.eq(b["soup"], StatMath.from_float(24.0), "%s：喝一次 24（定点）" % key)


static func run_save(t: TestCase) -> void:
	t.begin("MOD-36 · 两次存读：演练、开关、确认号、没记下的留籽")
	var p := _p([S1, P2])
	var cfg := Mod36Config.from({"seed.new": false, "soup.new": 3})
	var rec := Mod36Soup.fresh_rec()
	Mod36Soup.eat(p, cfg, rec, 6)
	var got := Mod36Run.round_trip(p, cfg, rec)
	got = Mod36Run.round_trip(got[0], got[1], got[2])
	t.eq([JSON.stringify((got[0] as P07GardenerSeedPractice).to_dict()) == JSON.stringify(p.to_dict()), (got[1] as Mod36Config).off_keys(), (got[1] as Mod36Config).reasons[Mod36Keys.SOUP]], [true, cfg.off_keys(), "invalid"], "演练与开关（含坏值）读回")
	t.eq(JSON.stringify(got[2]["dropped"]), JSON.stringify(rec["dropped"]), "没记下的留籽读回")
	var on := _cfg([])
	Mod36Soup.fight(p, on, rec, {"soup": [5, 4], "id": "c9"})
	got = Mod36Run.round_trip(p, on, rec)
	got = Mod36Run.round_trip(got[0], got[1], got[2])
	var again := Mod36Soup.fight(got[0], got[1], got[2], {"soup": [5, 4], "id": "c9"})
	t.eq([again["replay"], ((got[0] as P07GardenerSeedPractice).record["fights"] as Array).size()], [true, 1], "读回后同号：回第一次，不再开战")
	t.eq((Mod36Run.restore({"practice": p.to_dict()})[1] as Mod36Config).off_keys(), [] as Array[String], "旧档：全开")
