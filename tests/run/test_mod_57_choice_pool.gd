## MOD-57 选单到真实偷取池的一次确认（[Mod57Config] [Mod57Menu] [Mod57Run]）：原选单只验资格，MOD-50 报价、判定、付款。
## 本支不含 MOD-30 / 原选单、账本、MOD-31、MOD-28：只核不在时只拒不写；配套副本（#1856 MOD-30 与原选单、#1859 MOD-31
## 与账本、#1866 MOD-28）在时跑全部：E1 余 3 两份踩点首手取 13 留 12、已付后关偷取仍可选物整理、回页关偷取新请求不扣不掷、
## 第二手 89 开踩点 90 中 / 关 70 失手强制应战余 1、显示与确认同一份报价、旧价、空池不泄露、同号重放、选物写失败重试、
## 换敌、关闭再恢复、无选单的演练不绕过关闭、两次读回。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_casework.gd")

const STEAL := "action.steal"
const CASE := "steal.case_bonus"
const EYE := "theft.eye_choice"
const PICKS := ["case_mark", "case_mark"]


static func _uid(k: String) -> int:
	return int(k.get_slice("#", 1))


static func _open(cfg: Mod57Config, sd: int = -1, entries: Variant = null) -> Dictionary:
	return Mod57Menu.open("slot1", "trip1", cfg, PICKS, true, true, 1, sd, entries)["state"]


static func _row(v: Dictionary, id: String) -> Dictionary:
	for r in v["rows"]:
		if String(r["id"]) == id:
			return r
	return {}


static func _ids(v: Dictionary) -> Array:
	return (v["rows"] as Array).map(func(r: Dictionary) -> String: return String(r["id"]))


static func _go(s: Dictionary, cfg: Mod57Config, act: String, req: String, write_ok := true) -> Dictionary:
	return Mod57Menu.go(s, cfg, Mod57Menu.look(s, cfg, act, req), req, {}, write_ok)


## 首手：显示、确认、取 13（若候选有）、整理完
static func _first(s: Dictionary, cfg: Mod57Config) -> Dictionary:
	var r := _go(s, cfg, "steal", "h1")
	var offer: Array = r["res"]["offer"]
	var want := 13 if offer.any(func(k: String) -> bool: return _uid(k) == 13) else _uid(String(offer[0]))
	var p := Mod57Menu.pick(r["state"], 1, want)
	return Mod57Menu.tidied(p["state"])["state"]


static func _absent(t: TestCase) -> bool:
	if Mod57Keys.has30() and Mod57Keys.has50():
		return false
	t.eq(Mod57Menu.go({"s50": {"ledger": {}}, "rec": {}}, Mod57Config.from({}), {}, "r1")["ok"], false, "配套不在：确认拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-57 · MOD-30 / 账本 / MOD-31 / MOD-28 不在：只拒不写")
	if Mod57Keys.has30() and Mod57Keys.has50():
		t.eq([Mod57Config.from({}).c30 != null, Mod57Config.from({}).c50.c31 != null], [true, true], "配套副本在：读到 MOD-30、MOD-31 配置")
		return
	var cfg := Mod57Config.from({})
	var o := Mod57Menu.open("slot1", "trip1", cfg, PICKS)
	var s: Dictionary = o["state"]
	t.eq([o["ok"], o["why"]], [false, Mod50Keys.WHY_ABSENT], "开局拒")
	var g := Mod57Menu.go(s, cfg, {"id": "steal", "req": "r1"}, "r1")
	t.eq([g["ok"], g["why"], g["res"]["pay"], g["state"] == s], [false, Mod57Keys.WHY_ABSENT, 0, true], "确认拒：不掷、不扣")
	t.eq([Mod57Menu.view(s, cfg)["why"], Mod57Menu.look(s, cfg, "steal", "r1")["why"]], [Mod57Keys.WHY_ABSENT, Mod57Keys.WHY_ABSENT], "选单拒")
	t.eq([cfg.c30 == null, cfg.steal_off(), Mod57Config.from({STEAL: false}).steal_off(), Mod57Config.from({STEAL: 1}).steal_off()],
		[true, "", "disabled", "invalid"], "MOD-30 不在：偷取键按原始值读，坏值只停本项")


static func run_walk(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-57 · A2 E1 余 3：两份踩点首手取 13 留 12；已付后关偷取仍可选物整理；回页关偷取新请求不扣不掷")
	var cfg := Mod57Config.from({})
	var off := Mod57Config.without([STEAL])
	var s := _open(cfg, T.seed_for_roll(89))
	var v := Mod57Menu.view(s, cfg)
	var row := _row(v, "steal")
	var plan := Mod57Menu.look(s, cfg, "steal", "h1")
	t.eq([row["why"], row["pct"], row["quote"]["pct"], plan["shown"]["pct"], plan["shown"]["left"], plan["cost"], plan["hand"]],
		["", 100, 100, 100, 3, 1, 1], "首手：选单一行与方案同一份报价 100%，余 3，费 1")
	for k in ["seed", "roll", "pool", "items", "order", "offer"]:
		t.check(not (plan["shown"] as Dictionary).has(k) and not (row["quote"] as Dictionary).has(k), "显示不露 " + k)
	var r1 := Mod57Menu.go(s, cfg, plan, "h1")
	var offer: Array = r1["res"]["offer"]
	var uids := offer.map(func(k: String) -> int: return _uid(k))
	uids.sort()
	t.eq([r1["ok"], r1["res"]["hit"], r1["res"]["pay"], r1["res"]["left"], r1["res"]["stage"], uids], [true, true, 1, 2, "pick", [12, 13]],
		"确认：命中、付 1、余 2、两件候选 12 / 13")
	var mid: Dictionary = r1["state"]
	t.eq([_row(Mod57Menu.view(mid, cfg), "steal")["why"], Mod57Menu.look(mid, cfg, "steal", "h2")["why"]], ["picking", "picking"],
		"选物中：偷取不可再开")
	var p := Mod57Menu.pick(mid, 1, 13)
	var f := Mod57Menu.facts(p["state"])
	t.eq([p["ok"], p["res"]["stage"], f["bag"], (f["pool"]["pool"] as Array).any(func(k: String) -> bool: return _uid(k) == 12)],
		[true, "tidy", [["E1", 1, 13]], true], "关偷取前已付：选 13 入包，12 留池（选物不看开关）")
	var b := Mod57Menu.tidied(p["state"])
	t.eq([b["ok"], b["res"]["stage"]], [true, "back"], "整理完回页面")
	var back: Dictionary = b["state"]
	var vo := Mod57Menu.view(back, off)
	t.eq([_ids(vo).has("steal"), _ids(vo).has("fight"), _row(vo, "fight")["why"], Mod57Menu.look(back, off, "steal", "h2")["why"]],
		[false, true, "", "disabled"], "回页关偷取：偷取不列，迎战照列可选")
	var stale_plan := Mod57Menu.look(back, cfg, "steal", "h2")
	var g := Mod57Menu.go(back, off, stale_plan, "h2")
	t.eq([g["ok"], g["why"], g["res"]["pay"], g["state"] == back], [false, "disabled", 0, true], "关后发开着时的方案：拒，不扣不掷")
	var on_again := Mod57Menu.go(back, cfg, stale_plan, "h2")
	t.eq([on_again["ok"], on_again["res"]["roll"], on_again["res"]["pct"], on_again["res"]["left"]], [true, 89, 90, 1],
		"再开：同一方案照交，随机流未被拒单动过（第二手仍掷 89），90% 中，余 1")


static func run_second(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-57 · A2 第二手取样 89：开踩点报 90% 命中，关踩点报 70% 失手强制应战，余量均 1")
	var rows: Array = []
	for o in [[], [CASE]]:
		var cfg := Mod57Config.without(o)
		var s := _first(_open(cfg, T.seed_for_roll(89)), cfg)
		var row := _row(Mod57Menu.view(s, cfg), "steal")
		var plan := Mod57Menu.look(s, cfg, "steal", "h2")
		var r := Mod57Menu.go(s, cfg, plan, "h2")
		var after: Dictionary = r["state"]
		var vf := Mod57Menu.view(after, cfg)
		rows.append([row["pct"], plan["shown"]["pct"], r["res"]["roll"], r["res"]["hit"], r["res"]["pay"], r["res"]["left"],
			r["res"]["outcome"], after["s50"]["theft"]["left"], vf["stage"]])
		if not bool(r["res"]["hit"]):
			t.eq([_row(vf, "fight")["why"], _row(vf, "slip").get("why", "absent"), Mod57Menu.look(after, cfg, "steal", "h3")["why"]],
				["", "forced", "forced"], "失手：只能应战，偷取与溜走拒")
			var fg := _go(after, cfg, "fight", "f1")
			t.eq([fg["ok"], fg["res"]["outcome"], fg["res"]["cost"], fg["res"]["left"]], [true, "battle", 0, 1], "应战：不扣")
	t.eq(rows, [[90, 90, 89, true, 1, 1, "pick", 1, "pick"], [70, 70, 89, false, 1, 1, "forced", 1, "forced"]],
		"选单与方案同一份报价、掷 89、中否、付、余量（账本 / 池）、结果、阶段")


static func run_quote(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-57 · 显示与确认同一份 50 报价：模板概率与实际池不同时以报价为准；旧价、换号、跨遭遇刷新")
	var cfg := Mod57Config.from({})
	var s := _first(_open(cfg, T.seed_for_roll(89)), cfg)
	var d := Mod57Menu.snap(s)
	var R: Variant = load(Mod57Keys.CHOICE)
	var tmpl := int(R.steal_pct(int(d["enemy_hands"]) + 1, 0, false))
	var row := _row(Mod57Menu.view(s, cfg), "steal")
	t.eq([tmpl, row["pct"], Mod57Menu.look(s, cfg, "steal", "x")["it30"]["pct"]], [70, 90, int(R.steal_pct(2, 2, true))],
		"模板（无踩点）70 不展示；行与方案都是 50 报价 90；原凭据只作资格复核")
	var plan := Mod57Menu.look(s, cfg, "steal", "h2")
	var cut := Mod57Config.without([CASE])
	var old := Mod57Menu.go(s, cut, plan, "h2")
	t.eq([old["ok"], old["why"], old["res"]["pay"], old["state"]["s50"] == s["s50"], old["res"]["fresh"]["shown"]["pct"]],
		[false, Mod50Flow.X_STALE, 0, true, 70], "显示后关踩点：旧价拒，不扣，新方案报 70")
	var wrong := Mod57Menu.go(s, cfg, plan, "h9")
	t.eq([wrong["ok"], wrong["why"], wrong["state"] == s], [false, Mod57Menu.X_REQ, true], "方案的请求号与确认号不同：拒")
	var r := Mod57Menu.go(s, cfg, plan, "h2")
	var again := Mod57Menu.go(r["state"], Mod57Config.without([CASE, STEAL]), plan, "h2")
	t.eq([again["ok"], again["res"]["replay"], again["res"]["roll"], again["res"]["pct"], again["state"] == r["state"]],
		[true, true, 89, 90, true], "同号重放：首次回执（关键后也不重算），不扣不掷")
	var tidy: Dictionary = Mod57Menu.tidied(Mod57Menu.pick(r["state"], 2, _uid(String((r["res"]["offer"] as Array)[0])))["state"])["state"]
	var p3 := Mod57Menu.look(tidy, cfg, "steal", "h3")
	var walked: Dictionary = Mod57Menu.battle_over(_go(tidy, cfg, "fight", "f1")["state"], true)["state"]
	var away := Mod57Menu.face(walked, "E2")
	t.eq([away["ok"], away["res"]["enc"]], [true, 2], "战后换 E2")
	var re := Mod57Menu.go(away["state"], cfg, plan, "h2")
	t.eq([re["ok"], re["why"], re["res"]["pay"]], [false, Mod57Menu.X_STALE, 0], "换敌后重发 E1 的已成交号：拒")
	var st := Mod57Menu.go(away["state"], cfg, p3, "h3")
	t.eq([st["ok"], st["why"], st["res"]["pay"], st["state"] == away["state"]], [false, "stale", 0, true], "E1 的旧方案在 E2：原选单复核拒")
	var e2 := Mod57Menu.look(away["state"], cfg, "steal", "e2h1")
	t.eq([e2["why"], e2["shown"]["hand"], e2["shown"]["pct"], e2["shown"]["left"]], ["", 1, 100, 1], "E2 新方案：第一手 100，余 1")


static func run_empty(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-57 · 空池不泄露：首次探明前照常显示；确认后只记已知空，不付不掷；之后选单才标空")
	var cfg := Mod57Config.from({})
	var s := _open(cfg, -1, [])
	var row := _row(Mod57Menu.view(s, cfg), "steal")
	t.eq([row["why"], row["pct"]], ["", 100], "未探明：与有物时同样显示 100")
	var r := Mod57Menu.go(s, cfg, Mod57Menu.look(s, cfg, "steal", "h1"), "h1")
	var f := Mod57Menu.facts(r["state"])
	t.eq([r["ok"], r["why"], r["res"]["pay"], f["left"], f["spent"], f["known_empty"], f["pool"]["turns"], f["rec57"]],
		[false, "empty", 0, 3, 0, true, 0, []], "探明空：不付、不掷，账本与池记已知空，不留本层回执")
	var r2 := _row(Mod57Menu.view(r["state"], cfg), "steal")
	t.eq([r2["why"], Mod57Menu.look(r["state"], cfg, "steal", "h2")["why"], _row(Mod57Menu.view(r["state"], cfg), "fight")["why"]],
		["empty", "empty", ""], "已知空：偷取拒，迎战照可选")


static func run_write(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-57 · 写失败：确认与选物都回原状态；重试同一方案得同一掷，只付一次")
	var cfg := Mod57Config.from({})
	var s := _first(_open(cfg, T.seed_for_roll(89)), cfg)
	var plan := Mod57Menu.look(s, cfg, "steal", "h2")
	var bad := Mod57Menu.go(s, cfg, plan, "h2", {}, false)
	t.eq([bad["ok"], bad["why"], bad["res"]["pay"], bad["state"] == s], [false, "write", 0, true], "确认写失败：账本、池、回执都不动")
	var good := Mod57Menu.go(s, cfg, plan, "h2")
	t.eq([good["ok"], good["res"]["roll"], good["res"]["left"], (good["state"]["rec"] as Dictionary).size()], [true, 89, 1, 2],
		"重试：同一掷 89，付一次（本层回执：首手 + 本手）")
	var k := _uid(String((good["res"]["offer"] as Array)[0]))
	var pb := Mod57Menu.pick(good["state"], 2, k, false)
	t.eq([pb["ok"], pb["why"], pb["state"] == good["state"]], [false, "write", true], "选物写失败：池与账本都不动")
	var pg := Mod57Menu.pick(good["state"], 2, k)
	t.eq([pg["ok"], (Mod57Menu.facts(pg["state"])["bag"] as Array).size()], [true, 2], "选物重试：入包，一手一件")


static func run_practice(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-57 · 无行动选单的独立演练：原池照走，关着或坏值的偷取不绕过")
	var s := _open(Mod57Config.from({}), T.seed_for_roll(89))
	var rows: Array = []
	for raw in [{}, {STEAL: true}, {STEAL: false}, {STEAL: "yes"}]:
		var cfg := Mod57Config.from(raw)
		var r := Mod57Menu.practice(s, cfg)
		rows.append([r["ok"], r["why"], r["res"]["pay"], r["res"].get("off", "")])
	t.eq(rows, [[true, "", 1, ""], [true, "", 1, ""], [false, Mod57Menu.X_STEAL_OFF, 0, "disabled"], [false, Mod57Menu.X_STEAL_OFF, 0, "invalid"]],
		"缺键 / 开：演练照付；关 / 坏值：拒，不扣")
	var other := Mod57Menu.look(s, Mod57Config.from({STEAL: "yes"}), "fight", "f1")
	t.eq([other["why"], Mod57Menu.look(s, Mod57Config.from({STEAL: "yes"}), "steal", "h1")["why"]], ["", "invalid"],
		"选单上坏值只停偷取，迎战照可选")


static func run_save(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-57 · 两次读回：账本、池、背包、两层回执、键（含坏值）；读回后同号重放与选物")
	var cfg := Mod57Config.from({EYE: "yes", CASE: true, STEAL: true})
	var s := _first(_open(cfg, T.seed_for_roll(89)), cfg)
	var plan := Mod57Menu.look(s, cfg, "steal", "h2")
	var r := Mod57Menu.go(s, cfg, plan, "h2")
	var got := Mod57Run.round_trip(r["state"], cfg)
	got = Mod57Run.round_trip(got[0], got[1])
	var back: Dictionary = got[0]
	var c2: Mod57Config = got[1]
	t.eq([Mod57Menu.facts(back) == Mod57Menu.facts(r["state"]), c2.c50.c42.why(EYE), c2.steal_off()], [true, "bad_value", ""], "读回一致（眼力坏值只停本项）")
	var again := Mod57Menu.go(back, c2, plan, "h2")
	t.eq([again["res"]["replay"], again["res"]["roll"], again["state"]["s50"]["ledger"]["left"]], [true, 89, 1], "读回后同号：重放，不扣")
	var pk := Mod57Menu.pick(back, 2, _uid(String((r["res"]["offer"] as Array)[0])))
	t.eq([pk["ok"], pk["res"]["stage"]], [true, "tidy"], "读回后选物照走")
	var old := Mod57Run.save(s, Mod57Config.from({}))
	old.erase(Mod57Run.KEY)
	t.eq((Mod57Run.restore(old)[1] as Mod57Config).off_keys(), [] as Array[String], "旧档：键按默认")
