## MOD-25 安德烈乌斯侦察三个开关（[Mod25Config] [Mod25Scout] [Mod25Run]），全部在 L2-17 原侦察状态与原规则（真偷袭技能比例、原首动）上跑：
## 默认全开与原规则逐字一致；暗记关着照常行走与探头、不积新层、重开不补走过的点；探头关着预览与提交都拒、不扣、取消无消耗，
## 已付凭据与洞察按原记录结清；抢先一步关着回基础偷袭与原首动，侦察记录不动；三键八组合；缺服务；按敌两次存读。
extends RefCounted

const S := preload("res://core/run/faith/p07_andreus_combos_scout.gd")
const C := preload("res://core/run/faith/p07_andreus_combos.gd")

const COMBOS := [[], ["scout.mark"], ["scout.probe"], ["opening.rush"], ["scout.mark", "scout.probe"], ["scout.mark", "opening.rush"],
	["scout.probe", "opening.rush"], ["scout.mark", "scout.probe", "opening.rush"]]


static func _cfg(off: Array) -> Mod25Config:
	var raw := {}
	for k in off:
		raw[String(k)] = false
	return Mod25Config.from(raw)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-25 · 配置：未设置 = 原版全开；写 false 关；坏值只停本项；服务不在 = absent；资格要持牌")
	t.check(Mod25Keys.present(), "L2-17：侦察状态与规则在")
	t.eq(_cfg([]).off_cards(), [] as Array[String], "默认全开")
	var c := Mod25Config.from({"scout.probe": false, "opening.rush": 1, "zz": true})
	t.eq([c.off_cards(), c.sources[Mod25Keys.RUSH], c.reasons[Mod25Keys.RUSH], c.reasons[Mod25Keys.MARK], c.unknown],
		[["01S3", "01S1"] as Array[String], "invalid", "invalid", "", {"zz": true}], "关探头；抢先坏值只停抢先（原因 invalid）；暗记照开；未知键留")
	t.eq(Mod25Config.from({}, false).off_cards(), ["01P4", "01S3", "01S1"] as Array[String], "服务不在：三项全关")
	t.eq([c.allowed(["01P4"], Mod25Keys.MARK)["reason"], c.allowed(["01P4"], Mod25Keys.RUSH)["reason"], c.allowed(["01S3"], Mod25Keys.PROBE)["reason"]],
		["", "invalid", "disabled"], "资格：坏值关着 invalid；关着 disabled")
	t.eq(_cfg([]).allowed(["01P4"], Mod25Keys.RUSH)["reason"], "not_held", "资格：开着也不补牌")


static func run_default_parity(t: TestCase) -> void:
	t.begin("MOD-25 · 默认全开：设计表八行与五张样本地图的路线，经开关层与原规则逐字一致")
	var on := _cfg([])
	for row in S.ROWS:
		var a := Mod25Scout.run("two_ways", row[1], row[2], on)
		var b := S.run("two_ways", row[1], row[2])
		t.eq(JSON.stringify(a["state"]), JSON.stringify(b["state"]), String(row[0]))
		var st: Dictionary = a["state"]
		var o := Mod25Scout.opening(Mod25Scout.lock(st, on, false), 200, 12, 24)
		var raw := S.compare("two_ways", row[1], row[2], 200, 12, 24)
		t.eq([o["left"], o["foe"], o["me"], o["insight"]], [raw["left"], raw["foe"], raw["me"], raw["insight"]], "%s：开场同原对照" % row[0])
	for m in S.MAP_ORDER:
		var route: Array = S.map_of(m)["direct"]
		var a := Mod25Scout.run(m, {"mark": true, "probe": true}, route, on)
		var b := S.run(m, {"mark": true, "probe": true}, route)
		t.eq([bool(a["ok"]), JSON.stringify(a["state"])], [bool(b["ok"]), JSON.stringify(b["state"])], "%s：直达同原规则" % m)


static func run_mark_off(t: TestCase) -> void:
	t.begin("MOD-25 A1 · 01P4 关着：照常行走、接敌、探头；首达的点记已访问但不给层；重开后走过的点不补；重复到达不重复；持牌事实不动")
	var off := _cfg(["scout.mark"])
	var on := _cfg([])
	var s := S.fresh("two_ways", {"mark": true, "probe": true})
	var r := Mod25Scout.walk(s, "A", off)
	s = r["state"]
	t.eq([bool(r["ok"]), (s["marks"] as Array).size(), s["visited"], bool(s["mark"]), r["off"]], [true, 0, ["S", "A"], true, {"01P4": "disabled"}],
		"关着到 A：不给层，记已访问，仍持暗记")
	s = Mod25Scout.walk(s, "C", on)["state"]
	s = Mod25Scout.walk(s, "A", on)["state"]
	t.eq((s["marks"] as Array).size(), 0, "重开后回到 A：不是首达，不补")
	s = Mod25Scout.walk(s, "C", on)["state"]
	s = Mod25Scout.walk(s, "B", on)["state"]
	t.eq(s["marks"], ["B"], "重开后首达 B：一层")
	s = Mod25Scout.walk(s, "C", on)["state"]
	s = Mod25Scout.walk(s, "B", on)["state"]
	t.eq(s["marks"], ["B"], "重复到达 B：不重复")
	var p := Mod25Scout.probe(s, 2, off)
	t.eq([bool(p["ok"]), int(p["state"]["probe"])], [true, 2], "关暗记时仍能探头")
	var late := S.fresh("two_ways", {"probe": true})
	late = Mod25Scout.walk(late, "A", on)["state"]
	late = S.take_mark(late)["state"]
	late = Mod25Scout.walk(late, "C", off)["state"]
	late = Mod25Scout.walk(late, "B", off)["state"]
	t.eq([(late["marks"] as Array).size(), int(late["steps"])], [0, 3], "中途拿牌后关着改道：不积层，步数照记（演练只报费用）")
	t.eq(String(Mod25Scout.walk(late, "S", off)["why"]), S.X_NOT_NEXT, "非相邻：原规则 not_next，记录不动")


static func run_probe_off(t: TestCase) -> void:
	t.begin("MOD-25 A1 · 01S3 关着：预览与提交都拒、不扣、不记；旧请求关后提交同样拒；取消无消耗；已付凭据与洞察按原记录结清")
	var off := _cfg(["scout.probe"])
	var on := _cfg([])
	var s := S.fresh("two_ways", {"mark": true, "probe": true})
	s = Mod25Scout.walk(s, "A", on)["state"]
	t.eq(Mod25Scout.probe_why(s, 3, on), "", "开着：可探 3")
	var before := JSON.stringify(s)
	var r := Mod25Scout.probe(s, 3, off)
	t.eq([bool(r["ok"]), String(r["why"]), JSON.stringify(r["state"])], [false, "disabled", before], "预览后关再提交：拒，记录逐字不变（不扣）")
	t.eq(Mod25Scout.probe_why(s, 1, off), "disabled", "关着预览：disabled")
	var paid := Mod25Scout.probe(s, 2, on)["state"] as Dictionary
	t.eq([int(paid["probe"]), int(paid["paid"]), S.insight(paid)], [2, 2, 3], "开着付 2：暗记 1 + 探头 2 = 洞察 3")
	t.eq([Mod25Scout.probe_why(paid, 1, off), Mod25Scout.probe_why(paid, 1, on)], ["disabled", S.X_PROBED], "已探过：关着 disabled，重开原规则 probed（不补买）")
	var snap := Mod25Scout.lock(paid, off, false)
	t.eq([int(snap["probe"]), int(snap["insight"])], [2, 3], "关掉探头后：已付的洞察按原记录结清")
	var esc := Mod25Scout.walk(paid, "E", on)["state"] as Dictionary
	esc = Mod25Scout.at_enemy(esc, S.AT_ESCAPE)["state"]
	t.eq([Mod25Scout.probe_why(esc, 1, on), S.insight(esc)], [S.X_ACTED, 3], "逃跑后：记录保留，不能再探")
	var fought := Mod25Scout.at_enemy(Mod25Scout.walk(paid, "E", on)["state"], S.AT_FIGHT)["state"] as Dictionary
	t.eq([S.insight(fought), bool(fought["cleared"])], [0, true], "正式战斗：整份记录清除")
	var none := S.fresh("no_way", {"probe": true})
	t.eq(Mod25Scout.probe_why(none, 1, on), S.X_NOT_BESIDE, "no_way：不在目标旁（原规则）")
	var bad := Mod25Scout.run("bad_entry", {"mark": true, "probe": true}, ["X", 2], on)
	t.eq([(bad["state"]["marks"] as Array).size(), int(bad["state"]["probe"])], [0, 2], "bad_entry：能探不能记")


static func run_rush(t: TestCase) -> void:
	t.begin("MOD-25 A2 · 01S1：200 生命两枚暗记普通偷袭剩 120，抢先剩 140；首动 2.4 → 0.9；关抢先回基础、侦察记录不动；探头不加偷袭伤害")
	var on := _cfg([])
	var off := _cfg(["opening.rush"])
	var s: Dictionary = Mod25Scout.run("two_ways", {"mark": true, "probe": true}, ["A", "C", "B", 3, "E"], on)["state"]
	var rec := JSON.stringify(s)
	var plain := Mod25Scout.opening(Mod25Scout.lock(s, on, false), 200, 12, 24)
	var rush := Mod25Scout.opening(Mod25Scout.lock(s, on, true), 200, 12, 24)
	var rush_off_snap := Mod25Scout.lock(s, off, true)
	var rush_off := Mod25Scout.opening(rush_off_snap, 200, 12, 24)
	t.eq([plain["left"], rush["left"], rush_off["left"]], [120, 140, 120], "偷袭后余血：普通 120、抢先 140、关抢先 120")
	t.eq([plain["me"], rush["me"], rush_off["me"]], [24, 9, 24], "己方首动 2.4 / 0.9 / 2.4")
	t.eq([rush_off_snap["off"], JSON.stringify(s)], [{"01S1": "disabled"}, rec], "关抢先：快照记原因，侦察记录不动")
	var two := Mod25Scout.run("two_ways", {"mark": true}, ["A", "C", "B", "E"], on)["state"] as Dictionary
	t.eq(Mod25Scout.opening(Mod25Scout.lock(two, on, false), 200, 12, 24)["left"], plain["left"], "探头 3 点不加偷袭伤害")
	t.eq([plain["foe"], plain["insight"]], [32, 5], "敌方首动 1.2 + 五层 × 0.4 = 3.2（至多五层）")
	var same := Mod25Scout.opening({"marks": 0, "probe": 3, "rush": false}, 200, 12, 24)
	t.eq([same["foe"], same["me"], same["same"]], [24, 24, true], "同秒：探头 3 → 敌 2.4 = 己 2.4")
	t.eq(Mod25Scout.opening({"marks": 0, "probe": 0, "rush": true}, 200, 12, 10)["me"], 0, "抢先提前到零为止")
	var snap := Mod25Scout.lock(s, on, true)
	var later := Mod25Scout.opening(snap, 200, 12, 24)
	t.eq(later["left"], 140, "开场快照：之后关掉抢先，这一场仍按快照（下一场重读）")


static func run_combos(t: TestCase) -> void:
	t.begin("MOD-25 · 三键八组合 × 设计表八行：关暗记 = 原规则不持暗记；关探头 = 不持探头（取消，不扣）；关抢先 = 基础偷袭")
	for off in COMBOS:
		var cfg := _cfg(off)
		for row in S.ROWS:
			var cards: Dictionary = (row[1] as Dictionary).duplicate()
			var mine := Mod25Scout.run("two_ways", cards, row[2], cfg)
			var plain_cards := cards.duplicate()
			var route: Array = (row[2] as Array).duplicate()
			if off.has("scout.mark"):
				plain_cards["mark"] = false
			if off.has("scout.probe"):
				plain_cards["probe"] = false
				route = route.filter(func(x: Variant) -> bool: return not (x is int))
			var raw := S.run("two_ways", plain_cards, route)
			var a: Dictionary = mine["state"]
			var b: Dictionary = raw["state"]
			t.eq([(a["marks"] as Array).size(), int(a["probe"]), int(a["paid"]), int(a["steps"]), a["visited"]],
				[(b["marks"] as Array).size(), int(b["probe"]), int(b["paid"]), int(b["steps"]), b["visited"]], "%s / %s" % [JSON.stringify(off), row[0]])
			var o := Mod25Scout.opening(Mod25Scout.lock(a, cfg, true), 200, 12, 24)
			var r := S.compare("two_ways", plain_cards, route, 200, 12, 24, not off.has("opening.rush"))
			t.eq([o["left"], o["foe"], o["me"]], [r["left"], r["foe"], r["me"]], "%s / %s：开场" % [JSON.stringify(off), row[0]])
	var gone := Mod25Config.from({}, false)
	var g := Mod25Scout.run("two_ways", {"mark": true, "probe": true}, ["A", "C", "B", 3, "E"], gone)
	t.eq([(g["state"]["marks"] as Array).size(), int(g["state"]["probe"]), int(g["cancelled"])], [0, 0, 1], "缺服务：不记层、探头取消")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-25 · 按敌分开两次存读：各敌记录逐字不变（逃跑保留、战斗清除），开关快照随档；旧档 missing")
	var on := _cfg([])
	var cfg := _cfg(["scout.mark"])
	var e1: Dictionary = Mod25Scout.run("two_ways", {"mark": true, "probe": true}, ["A", 2, "E", "escape"], on)["state"]
	var e2: Dictionary = Mod25Scout.run("second_past", {"mark": true}, ["A", "E", "fight"], on)["state"]
	var recs := {"foe_a": e1, "foe_b": e2}
	var a := Mod25Run.round_trip(recs, cfg)
	var b := Mod25Run.round_trip(a[0], a[1])
	t.eq([JSON.stringify(b[0]), JSON.stringify((b[1] as Mod25Config).to_dict())], [JSON.stringify(recs), JSON.stringify(cfg.to_dict())], "两轮逐字一致")
	t.eq([S.insight(b[0]["foe_a"]), bool(b[0]["foe_a"]["escaped"]), S.insight(b[0]["foe_b"]), bool(b[0]["foe_b"]["cleared"])], [3, true, 0, true],
		"一敌一份：逃跑的留洞察 3，战斗的清除")
	t.eq(Mod25Scout.probe_why(b[0]["foe_a"], 1, on), S.X_ACTED, "读回后：已行动不能补探")
	var old := Mod25Run.restore({"records": recs})
	t.eq([(old[1] as Mod25Config).sources[Mod25Keys.MARK], (old[1] as Mod25Config).off_cards()], ["missing", [] as Array[String]], "旧档：missing，全开")


const BAD := [1, 0, "true", "", null, 1.0, [true], {"on": true}]
const FULL := ["01P4", "01S3", "01S1"]
const ROUTE := ["A", "C", "B", 3, "E"]


static func _effect(cfg: Mod25Config) -> String:
	var r := Mod25Scout.run("two_ways", {"mark": true, "probe": true}, ROUTE, cfg)
	var o := Mod25Scout.opening(Mod25Scout.lock(r["state"], cfg, true), 200, 12, 24)
	return JSON.stringify([r["state"], int(r["cancelled"]), o])


static func run_bad_values(t: TestCase) -> void:
	t.begin("MOD-25 · 坏值（QA formation-star-scout）：三键逐个给非布尔值 → 只停该项、原因 invalid；兄弟项与未知键照常；资格与实际效果同显式关；两轮读回不变；缺服务仍 absent")
	var all_on := _effect(_cfg([]))
	for key in Mod25Keys.ORDER:
		var card := Mod25Keys.card_of(key)
		var plain_off := _effect(_cfg([key]))
		for v in BAD:
			var tag := "%s = %s" % [key, JSON.stringify(v)]
			var c := Mod25Config.from({String(key): v, "zz": "keep"})
			var sibs: Array = []
			for k in Mod25Keys.ORDER:
				if k != key:
					sibs.append([c.on(k), c.reasons[k], c.sources[k], bool(c.allowed(FULL, k)["enabled"])])
			t.eq([c.off_cards(), c.on(key), c.reasons[key], c.sources[key], c.configured[key], c.unknown],
				[[card] as Array[String], false, "invalid", "invalid", false, {"zz": "keep"}], "%s：只停本项" % tag)
			t.eq(sibs, [[true, "", "default", true], [true, "", "default", true]], "%s：兄弟项默认开、可用" % tag)
			t.eq(c.allowed(FULL, key), {"enabled": false, "reason": "invalid"}, "%s：持牌也不给资格，原因 invalid" % tag)
			t.eq(_effect(c), plain_off, "%s：实际效果同显式关" % tag)
			var a := Mod25Run.round_trip({}, c)
			var b := Mod25Run.round_trip(a[0], a[1])
			var back: Mod25Config = b[1]
			t.eq([back.off_cards(), back.reasons[key], back.sources[key], back.unknown, JSON.stringify(back.to_dict())],
				[[card] as Array[String], "invalid", "invalid", {"zz": "keep"}, JSON.stringify(c.to_dict())], "%s：两轮读回仍只停本项" % tag)
			var gone := Mod25Config.from({String(key): v}, false)
			t.eq([gone.off_cards(), gone.reasons[key]], [FULL as Array[String], "absent"], "%s：缺服务三项全关，原因 absent" % tag)
		var c2 := Mod25Config.from({String(key): true})
		t.eq([c2.off_cards(), c2.sources[key], _effect(c2)], [[] as Array[String], "key", all_on], "%s = true：显式开同原版" % key)
	var walk_off := Mod25Scout.walk(S.fresh("two_ways", {"mark": true}), "A", Mod25Config.from({"scout.mark": "yes"}))
	t.eq(walk_off.get("off", {}), {"01P4": "invalid"}, "暗记坏值：行走记原因 invalid")
	var pr := Mod25Config.from({"scout.probe": null})
	var st := Mod25Scout.walk(S.fresh("two_ways", {"mark": true, "probe": true}), "A", pr)["state"] as Dictionary
	t.eq([Mod25Scout.probe_why(st, 1, pr), String(Mod25Scout.probe(st, 1, pr)["why"])], ["invalid", "invalid"], "探头坏值：预览与提交都拒，原因 invalid")
	var snap := Mod25Scout.lock(st, Mod25Config.from({"opening.rush": 1}), true)
	t.eq([bool(snap["rush"]), snap["off"]], [false, {"01S1": "invalid"}], "抢先坏值：开场快照回基础，记原因 invalid")
	var mix := Mod25Config.from({"scout.mark": false, "scout.probe": "x", "opening.rush": true})
	t.eq([mix.off_cards(), mix.reasons[Mod25Keys.MARK], mix.reasons[Mod25Keys.PROBE], mix.reasons[Mod25Keys.RUSH]],
		[["01P4", "01S3"] as Array[String], "disabled", "invalid", ""], "显式关 + 坏值 + 显式开：各按各的")
