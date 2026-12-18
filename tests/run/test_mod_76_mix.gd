## MOD-76 06P1 百草囊首笔有效治疗加成（[Mod76Config] [Mod76Mix] [Mod76Run]），全部在 L2-11 原演练、原战斗与 MOD-36 上跑：
## 1 / 2 / 3 / 4 种（搜 n2 / n1 / n4 / n4 + n2）额外治疗档 0 / 4 / 8 / 12，关项仍有 3 / 6 / 9 / 12 盾；开着 = MOD-36 逐字；
## 关着只 p1 = 0，扣料、留籽、用牌、场次照旧；a1_mix_full、a1_soup_mix 对照满血、第一笔实回、后续治疗、上限、汤与加成
## 各自来源；MOD-36 关汤仍可由普通治疗触发；战中不弹窗；确认号、旧预览、两次存读。
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const F := preload("res://core/run/faith/p07_gardener_seed_fight.gd")
const ROUTES := {1: ["n2"], 2: ["n1"], 3: ["n4"], 4: ["n4", "n2"]}
const HARD := {"foe": [{"dmg": 60.0, "cd": 1.0}], "seconds": 4.5}
const OFF := {"pouch.mix_heal": false}


static func _cfg(raw := {}) -> Mod76Config:
	return Mod76Config.from(raw)


static func _p(cards: Array, at: Array) -> P07GardenerSeedPractice:
	var p := P.open(cards)
	for k in at:
		p.search(String(k))
	return p


static func _rec(p: P07GardenerSeedPractice) -> String:
	return JSON.stringify(p.record)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-76 · 配置：没写开；false 关；坏值只停本项；未知键留；MOD-36 两键交它")
	t.check(Mod76Keys.present(), "L2-11 原演练、原战斗与 MOD-36 在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认全开")
	var bad := _cfg({"pouch.mix_heal": "x", "soup.new": false, "zz": 1})
	t.eq([bad.why_off(Mod76Keys.MIX), bad.c36.on(Mod36Keys.SOUP), bad.c36.on(Mod36Keys.SEED), bad.unknown], ["invalid", false, true, {"zz": 1}], "坏值只停本项；soup.new 交 MOD-36；未知键原样")
	t.eq(Mod76Config.from({}, false).why_off(Mod76Keys.MIX), "absent", "原演练不在：absent")
	t.eq(Mod76Config.from_dict(JSON.parse_string(JSON.stringify(_cfg({"pouch.mix_heal": false, "seed.new": false}).to_dict()))).off_keys(),
		["pouch.mix_heal", "seed.new"] as Array[String], "JSON 读回一致")


static func run_tiers(t: TestCase) -> void:
	t.begin("MOD-76 · 1 / 2 / 3 / 4 种：加成 0 / 4 / 8 / 12；关项只 p1 = 0，盾 3 / 6 / 9 / 12 照有")
	var on_rows: Array = []
	var off_rows: Array = []
	for n in [1, 2, 3, 4]:
		var a := _p(["06P1"], ROUTES[n])
		var b := _p(["06P1"], ROUTES[n])
		var la: Dictionary = Mod76Mix.look(a, _cfg())["effects"]
		var lb: Dictionary = Mod76Mix.look(b, _cfg(OFF))["effects"]
		var ra := Mod76Mix.fight(a, _cfg(), Mod36Soup.fresh_rec(), {"row": HARD})
		var rb := Mod76Mix.fight(b, _cfg(OFF), Mod36Soup.fresh_rec(), {"row": HARD})
		on_rows.append([la["kinds"], la["shield"], la["p1"], ra["plan"]["p1"]])
		off_rows.append([lb["kinds"], lb["shield"], lb["p1"], lb["p1_tier"], lb["p1_why"], rb["plan"]["p1"], rb["plan"]["shield"]])
		t.eq([F.shield_total(ra["out"]), (rb["out"]["mix"] as Dictionary).is_empty(), a.event().is_empty(), b.event().is_empty()],
			[F.shield_total(rb["out"]), true, true, true], "%d 种：两边盾吸收相同；关着无加成行；战后无弹出事件" % n)
	t.eq(on_rows, [[1, 3, 0, 0], [2, 6, 4, 4], [3, 9, 8, 8], [4, 12, 12, 12]], "开：预览与本场 plan 的 p1 = 0 / 4 / 8 / 12")
	t.eq(off_rows, [[1, 3, 0, 0, "disabled", 0, 3], [2, 6, 0, 4, "disabled", 0, 6], [3, 9, 0, 8, "disabled", 0, 9], [4, 12, 0, 12, "disabled", 0, 12]],
		"关：p1 = 0（原档另记），盾 3 / 6 / 9 / 12")


static func run_same_as_36(t: TestCase) -> void:
	t.begin("MOD-76 · 开着 = MOD-36 逐字；关着只改 p1，扣料、留籽、用牌、场次照旧")
	var cards := ["06S1", "06P1", "06P2"]
	var a := _p(cards, ["n4"])
	var b := _p(cards, ["n4"])
	Mod76Mix.fight(a, _cfg(), Mod36Soup.fresh_rec(), {"soup": [6, 5]})
	Mod36Soup.fight(b, Mod36Config.from({}), Mod36Soup.fresh_rec(), {"soup": [6, 5]})
	t.eq(_rec(a), _rec(b), "开：记录逐字同 MOD-36")
	var c := _p(cards, ["n4"])
	var r := Mod76Mix.fight(c, _cfg(OFF), Mod36Soup.fresh_rec(), {"soup": [6, 5]})
	var fa: Dictionary = (a.record["fights"] as Array)[0]
	var fc: Dictionary = (c.record["fights"] as Array)[0]
	t.eq([JSON.stringify(c.record["uses"]), JSON.stringify(c.record["p2"]), JSON.stringify(c.pieces()), c.acts.size(), (c.record["fights"] as Array).size()],
		[JSON.stringify(a.record["uses"]), JSON.stringify(a.record["p2"]), JSON.stringify(a.pieces()), a.acts.size(), 1], "关：扣料、留籽、用牌、件、动作数、场次同开着")
	t.eq([fc["kinds"], fc["shield"], fc["soup"], fc["p1"], fc["mix"], fa["p1"], int(fa["mix"]) > 0, String((c.record["log"] as Array).back()["mod76"])],
		[fa["kinds"], fa["shield"], fa["soup"], 0, 0, 8, true, "p1_off"], "关：只 p1 与加成实回为 0，日志记 p1_off")
	t.eq([r["brief"]["mix"], r["brief"]["ready"], c.event().is_empty()], [-1, true, true], "关：汤照备，战后无弹出")


static func run_scenes(t: TestCase) -> void:
	t.begin("MOD-76 · a1_mix_full / a1_soup_mix：满血、第一笔实回、后续治疗、上限、汤与加成各自来源")
	var full_on := Mod76Mix.play_scene("a1_mix_full", _cfg())
	var full_off := Mod76Mix.play_scene("a1_mix_full", _cfg(OFF))
	var orig := F.play("a1_mix_full")
	t.eq([JSON.stringify(full_on["heals"]), full_on["my_hp"]], [JSON.stringify(orig["heals"]), orig["my_hp"]], "开 = 原战斗")
	var h := Mod76Mix.heals(full_on)
	var mx: Dictionary = full_on["mix"]
	t.eq([String(h["first"]["by"]), int(mx["after"]) == int(h["first"]["amount"]), int(mx["t"]) == int(h["first"]["t"])], ["item", true, true],
		"满血那次没算（不是实回）；加成跟在第一笔实回（物品）之后")
	t.check(int(h["mix"]) <= int(h["mix_want"]) and int(mx["hp"]) <= int(h["max"]), "加成实回不超上限")
	var hoff := Mod76Mix.heals(full_off)
	t.eq([hoff["mix"], hoff["first"]["amount"], hoff["item"] >= h["first"]["amount"], (full_off["mix"] as Dictionary).is_empty()], [0, h["first"]["amount"], true, true],
		"关：第一笔实回同、无加成行")
	t.eq(full_on["fired"], full_off["fired"], "物品出手时刻两边相同（满血那次也照出手）")
	var soup_on := Mod76Mix.play_scene("a1_soup_mix", _cfg())
	var soup_off := Mod76Mix.play_scene("a1_soup_mix", _cfg(OFF))
	var so := Mod76Mix.heals(soup_on)
	var sf := Mod76Mix.heals(soup_off)
	t.eq(JSON.stringify(soup_on["heals"]), JSON.stringify(F.play("a1_soup_mix")["heals"]), "开 = 原战斗")
	t.eq([so["soup"] > 0, so["mix"] > 0, so["soup"] == sf["soup"], sf["mix"], String(so["first"]["by"])], [true, true, true, 0, "soup"], "汤与加成各记各的来源；关着汤照回")
	t.eq([soup_on["effects"]["shield"], soup_off["effects"]["shield"], soup_off["effects"]["soup"]], [9, 9, 24], "盾 9、汤 24 不随本键")


static func run_soup_off(t: TestCase) -> void:
	t.begin("MOD-76 · MOD-36 关汤：带汤请求拒、不扣料；普通开战仍由物品治疗触发加成")
	var cards := ["06S1", "06P1"]
	var p := _p(cards, ["n4", "n2"])
	var before := _rec(p)
	var cfg := _cfg({"soup.new": false})
	var r := Mod76Mix.fight(p, cfg, Mod36Soup.fresh_rec(), {"soup": [6, 5]})
	t.eq([r["why"], _rec(p) == before], ["soup_off", true], "带汤拒（soup_off），记录不变")
	var r2 := Mod76Mix.fight(p, cfg, Mod36Soup.fresh_rec(), {"row": HARD})
	var h := Mod76Mix.heals(r2["out"])
	t.eq([r2["plan"]["p1"], r2["plan"]["soup"], String(h["first"]["by"]), h["mix"] > 0, p.event().is_empty()], [12, 0, "item", true, true], "无汤：12 档由物品治疗触发；无弹出")
	var q := _p(cards, ["n4", "n2"])
	var r3 := Mod76Mix.fight(q, _cfg({"soup.new": false, "pouch.mix_heal": false}), Mod36Soup.fresh_rec(), {"soup": [6, 5]})
	t.eq(r3["why"], "soup_off", "两项都关：仍先按 MOD-36 拒带汤")


static func run_seed_off(t: TestCase) -> void:
	t.begin("MOD-76 · 交叉：MOD-36 留籽关 + 本键关 = 留籽照 MOD-36 还原，p1 = 0")
	var cards := ["06S1", "06P1", "06P2"]
	var a := _p(cards, ["n4"])
	var b := _p(cards, ["n4"])
	var ra := Mod76Mix.fight(a, _cfg({"seed.new": false}), Mod36Soup.fresh_rec(), {"soup": [6, 5]})
	var rb := Mod76Mix.fight(b, _cfg({"seed.new": false, "pouch.mix_heal": false}), Mod36Soup.fresh_rec(), {"soup": [6, 5]})
	t.eq([JSON.stringify(b.record["p2"]), rb["dropped"], rb["kept"], rb["plan"]["shield"], rb["plan"]["p1"]],
		[JSON.stringify(a.record["p2"]), ra["dropped"], [], ra["plan"]["shield"], 0], "留籽、没记的种类同 MOD-36；盾同；p1 = 0")


static func run_confirm(t: TestCase) -> void:
	t.begin("MOD-76 · 确认号去重、旧预览 stale、没持 06P1 关着也无事")
	var p := _p(["06P1"], ["n4"])
	var rec := Mod36Soup.fresh_rec()
	var lk := Mod76Mix.look(p, _cfg(OFF))
	var r1 := Mod76Mix.fight(p, _cfg(OFF), rec, {"row": HARD, "id": "f1", "look": lk})
	var r2 := Mod76Mix.fight(p, _cfg(OFF), rec, {"row": HARD, "id": "f1", "look": lk})
	t.eq([r1["why"], r2["replay"], (p.record["fights"] as Array).size()], ["", true, 1], "同号再来：回第一次，不多开一场")
	var r3 := Mod76Mix.fight(p, _cfg(), rec, {"row": HARD, "id": "f2", "look": lk})
	t.eq([r3["why"], (p.record["fights"] as Array).size(), int(r3["fresh"]["effects"]["p1"])], ["stale", 1, 8], "预览后开关变了：stale，附新预览")
	var q := _p([], ["n4"])
	var rq := Mod76Mix.fight(q, _cfg(OFF), Mod36Soup.fresh_rec(), {"row": HARD})
	t.eq([rq["effects"]["p1_why"], rq["plan"]["p1"], rq["plan"]["shield"]], ["no_card", 0, 9], "没持 06P1：no_card，盾照 9")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-76 · 两次存读：开关、MOD-36 开关、演练记录与确认号一致；旧档无 mod76 = 开")
	var p := _p(["06S1", "06P1", "06P2"], ["n4"])
	var cfg := _cfg({"pouch.mix_heal": false, "seed.new": false})
	var rec := Mod36Soup.fresh_rec()
	Mod76Mix.fight(p, cfg, rec, {"soup": [6, 5], "id": "a"})
	var a := Mod76Run.round_trip(p, cfg, rec)
	var b := Mod76Run.round_trip(a[0], a[1], a[2])
	t.eq([(b[1] as Mod76Config).off_keys(), _rec(b[0]), (b[2]["confirms"] as Dictionary).has("a")], [cfg.off_keys(), _rec(p), true], "两次读回一致")
	t.eq(Mod76Mix.fight(b[0], b[1], b[2], {"soup": [6, 5], "id": "a"})["replay"], true, "读回后同号：回第一次")
	var old := Mod76Run.restore(Mod36Run.save(p, Mod36Config.from({}), Mod36Soup.fresh_rec()))
	t.eq((old[1] as Mod76Config).off_keys(), [] as Array[String], "旧档：全开")
