## MOD-23 马库斯阵型八个开关（[Mod23Config] [Mod23Fight] [Mod23Run]），全部在 L2-09 原规则、原演练与原战斗（真打，BattleSim）上跑：
## 默认全开与直接调原演练逐事件一致；关任一 ID = 原演练「这一场不持这张牌」逐事件一致，别的牌计划与记录照旧，重开回原样；
## 两盾开场 12、格挡加成 5 秒整撤、交叉加伤 6 秒整止、守线只生效一次、军功牌银阶成长与固有减耗照旧；
## A2 配对 / 换手 / 延后 / 接力各自关，返还只去这一项；开场快照，配置变化下一场生效；八个 ID 应测与实测差集；未持；窗口状态两轮读回。
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")
const E := preload("res://core/run/faith/p07_marcus_formation_effect.gd")


static func fx(v: float) -> int:
	return StatMath.from_float(v)


static func _snap(raw: Dictionary) -> Dictionary:
	return Mod23Fight.lock(Mod23Config.from(raw))


static func _off(card: String) -> Dictionary:
	return _snap({String(Mod23Keys.key_of(card)): false})


## 一场的可比内容（事件签名 + 回执里的命中、受击、卡牌行）
static func _view(out: Dictionary) -> String:
	return JSON.stringify([out["sig"], out["hits"], out["taken"], out["lines"], out["stamina"]])


static func _without(scene: String, fight: int, card: String) -> Dictionary:
	var held: Array = (P.row_of(scene).get("held", []) as Array).filter(func(c: Variant) -> bool: return String(c) != card)
	return P.play(scene, fight, {"held": held})


static func run_config(t: TestCase) -> void:
	t.begin("MOD-23 · 配置：未设置 = 原版全开；写 false 关；坏值只停本项；服务不在 = absent；资格还要持牌")
	t.check(Mod23Keys.present(), "L2-09：阵型演练、规则、效果都在")
	var c := Mod23Config.from({})
	t.eq([c.off_cards(), c.filter(P07MarcusFormation.CARDS)], [[] as Array[String], P07MarcusFormation.CARDS], "默认全开")
	c = Mod23Config.from({"layout.cover": false, "order.relay": "x", "zz": 1})
	t.eq([c.off_cards(), c.sources[Mod23Keys.RELAY], c.on(Mod23Keys.RELAY), c.unknown], [["02P4"] as Array[String], "invalid", true, {"zz": 1}],
		"关 02P4；接力坏值仍开；未知键留")
	t.eq(Mod23Config.from({}, false).off_cards().size(), 8, "服务不在：八项全关")
	t.eq([c.allowed(["02P2"], Mod23Keys.DISCIPLINE)["reason"], c.allowed(["02P2"], Mod23Keys.STEP)["reason"], c.allowed(["02P4"], Mod23Keys.COVER)["reason"]],
		["", "not_held", "disabled"], "资格：开着也不补牌（not_held）；关着 disabled")
	t.eq(Mod23Keys.inventory().size(), 8, "清单八项")


static func run_default_parity(t: TestCase) -> void:
	t.begin("MOD-23 · 默认全开：A1 八场 + A2 十八场 × 铜 / 银两场，经开关层与原演练逐事件一致")
	var on := _snap({})
	for scene in P.A1_SCENES + P.A2_SCENES:
		for fight in P.FIGHT_ORDER:
			var mine := Mod23Fight.play(scene, fight, {}, on)
			t.eq(_view(mine), _view(P.play(scene, fight)), "%s / %d" % [scene, fight])
			t.eq(mine["off"], {}, "%s / %d：没有关掉的牌" % [scene, fight])


static func run_each_off(t: TestCase) -> void:
	t.begin("MOD-23 · 逐 ID 关：= 原演练这一场不持这张牌（逐事件）；持牌事实不动、回执记 off；重开回原样")
	var on := _snap({})
	var n := 0
	for scene in P.A1_SCENES + P.A2_SCENES:
		var held: Array = P.row_of(scene).get("held", [])
		for card in held:
			var off := _off(String(card))
			for fight in P.FIGHT_ORDER:
				var mine := Mod23Fight.play(scene, fight, {}, off)
				t.eq(_view(mine), _view(_without(scene, fight, String(card))), "%s / %d 关 %s" % [scene, fight, card])
				n += 1
			var again := Mod23Fight.play(scene, 1, {}, on)
			t.eq([_view(again), again["held_all"]], [_view(P.play(scene, 1)), held], "%s 关 %s 后重开：回原样" % [scene, card])
			t.eq((Mod23Fight.play(scene, 1, {}, off)["off"] as Dictionary).keys(), [card], "%s：回执 off 只列 %s" % [scene, card])
	t.check(n >= 80, "覆盖 %d 场" % n)


static func run_a1_layout(t: TestCase) -> void:
	t.begin("MOD-23 A1 · 布局四项：两盾开场 12、格挡加成 5 秒整撤、交叉加伤 6 秒整止、齐步首击、守线只一次；关一项只去这一项")
	var on := _snap({})
	var all := Mod23Fight.play("a1_all", 1, {}, on)
	t.eq([int(P.line(all, E.A_SHIELD_UP).get("pool", 0)), int(P.line(all, E.A_GUARD_OFF).get("at", -1))], [fx(12.0), fx(5.0)], "开场盾 12，格挡 5.0 s 撤")
	var late := 0
	for h in all["hits"]:
		if int(h["t"]) >= fx(6.0) and int(h["cover"]) != 0:
			late += 1
	t.eq([late, P.lines(all, E.A_COVER).size() > 0, P.lines(all, E.A_STEP).size(), P.lines(all, E.A_HOLD).size()], [0, true, 2, 1],
		"6 s 起没有交叉加伤；齐步两件各首击一次；守线一次")
	var no_p2 := Mod23Fight.play("a1_all", 1, {}, _off("02P2"))
	t.eq([P.line(no_p2, E.A_SHIELD_UP).is_empty(), P.lines(no_p2, E.A_COVER).size() > 0, P.lines(no_p2, E.A_STEP).size(), P.lines(no_p2, E.A_HOLD).size()],
		[true, true, 2, 1], "关 02P2：没有开场盾，其余三项照常")
	var no_p4 := Mod23Fight.play("a1_all", 1, {}, _off("02P4"))
	t.eq([int(P.line(no_p4, E.A_SHIELD_UP).get("pool", 0)), P.lines(no_p4, E.A_COVER).size(), P.lines(no_p4, E.A_STEP).size()], [fx(12.0), 0, 2],
		"关 02P4：开场盾 12 照常，没有交叉加伤，齐步照常")
	var no_s1 := Mod23Fight.play("a1_all", 1, {}, _off("02S1"))
	t.eq([P.lines(no_s1, E.A_STEP).size(), P.lines(no_s1, E.A_COVER).size() > 0], [0, true], "关 02S1（指定武器）：被动交叉加伤不受影响")
	var no_s2 := Mod23Fight.play("a1_all", 1, {}, _off("02S2"))
	t.eq([P.lines(no_s2, E.A_HOLD).size(), int(P.line(no_s2, E.A_SHIELD_UP).get("pool", 0))], [0, fx(12.0)], "关 02S2：不减免，开场盾照常先扣")
	var hold := Mod23Fight.play("a1_hold", 1, {}, on)
	t.eq(P.lines(hold, E.A_HOLD).size(), 1, "守线只对仍将扣血的余量生效一次")
	for layout in ["line", "corner", "off", "hook"]:
		var tune := {"layout": layout, "held": ["02P2", "02P4"]}
		var p := Mod23Fight.plan("a1_line", 1, tune, _off("02P2"))
		t.eq([p.has("p2"), p.has("p4"), p["off"], p["held_all"]], [false, true, ["02P2"], ["02P2", "02P4"]], "%s：关 02P2 计划只去盾阵" % layout)
	var hook := Mod23Fight.plan("a1_hook", 1, {}, on)
	t.eq([int(hook["p2"]["shield"]), (hook["p4"]["uids"] as Array).size()], [6, 2], "hook：一面盾 6；L 形刀与斧各一侧（同一多格件只算一次）")


static func run_fight5_growth(t: TestCase) -> void:
	t.begin("MOD-23 A1 · 全关时军功牌银阶成长与马库斯固有减耗照旧（= 原演练不持任何牌）")
	var none := _snap({"layout.discipline": false, "layout.cover": false, "layout.step": false, "layout.hold": false,
		"order.pair": false, "order.swap": false, "order.stagger": false, "order.relay": false})
	for fight in P.FIGHT_ORDER:
		var out := Mod23Fight.play("a1_all", fight, {}, none)
		t.eq(_view(out), _view(P.play("a1_all", fight, {"held": []})), "第 %d 场：全关 = 不持" % fight)
		t.eq(out["lines"].filter(func(l: Variant) -> bool: return String((l as Dictionary).get("act", "")) != E.A_OPEN and String((l as Dictionary).get("act", "")) != E.A_END).size(), 0, "第 %d 场：没有卡牌行" % fight)
	var five := Mod23Fight.play("a1_all", 5, {}, none)
	t.eq(int(P.hits_of(five, "axe")[0]["pct"]), fx(0.05), "第 5 场：银阶 +5% 照旧")


static func run_a2_order(t: TestCase) -> void:
	t.begin("MOD-23 A2 · 时序四项：配对、换手、延后、接力各自关，返还只去这一项，别的记录不清")
	var on := _snap({})
	var short := Mod23Fight.play("a2_short", 1, {}, on)
	var cards_on: Array = P.account(short)["rows"].map(func(r: Variant) -> String: return String((r as Dictionary)["card"]))
	t.check(cards_on.has("02P1") and cards_on.has("02P3"), "a2_short 全开：配对与换手都有返还")
	var no_pair := Mod23Fight.play("a2_short", 1, {}, _off("02P1"))
	var cards_np: Array = P.account(no_pair)["rows"].map(func(r: Variant) -> String: return String((r as Dictionary)["card"]))
	t.eq([cards_np.has("02P1"), cards_np.has("02P3")], [false, true], "关 02P1：换手返还还在")
	var no_swap := Mod23Fight.play("a2_short", 1, {}, _off("02P3"))
	var cards_ns: Array = P.account(no_swap)["rows"].map(func(r: Variant) -> String: return String((r as Dictionary)["card"]))
	t.eq([cards_ns.has("02P1"), cards_ns.has("02P3")], [true, false], "关 02P3：配对返还还在")
	var st := Mod23Fight.play("a2_stagger", 1, {}, on)
	var back := P.line(st, E.A_STAGGER_BACK)
	t.check(not back.is_empty() and int(back["got"]) <= mini(int(back["paid"]), fx(4.0)), "延后返还不超过实付和 4（保留小数）")
	t.eq(P.lines(Mod23Fight.play("a2_stagger", 1, {}, _off("02S3")), E.A_STAGGER).size(), 0, "关 02S3：不延后、不返还")
	var aab := Mod23Fight.play("a2_relay_aab", 1, {}, _off("02S3"))
	t.eq(_view(aab), _view(P.play("a2_relay_aab", 1, {"held": ["02S4"]})), "A→A→B 关延后：接力按原规则单独判")
	var flip := Mod23Fight.play("a2_relay_flip", 1, {}, _off("02S4"))
	t.eq([P.lines(flip, E.A_RELAY).size(), P.lines(flip, E.A_RELAY_MISS).size(), P.lines(flip, E.A_STAGGER).size()], [0, 0, 1], "关 02S4：没有接力行，延后照常")
	var cancel := Mod23Fight.play("a2_cancel", 1, {}, _off("02S1"))
	t.eq(_view(cancel), _view(_without("a2_cancel", 1, "02S1")), "首击被吸收（取消）：关齐步 = 不持齐步")
	var gear := Mod23Fight.play("a2_gear", 1, {}, _off("02S4"))
	t.eq([gear["dropped"], _view(gear) == _view(_without("a2_gear", 1, "02S4"))], [["axe"], true], "换装后旧实例失效：关接力不转绑同名件")


static func run_snapshot(t: TestCase) -> void:
	t.begin("MOD-23 · 开场快照：这一场只读开打前冻结的快照，之后改配置下一场才生效")
	var cfg := Mod23Config.from({})
	var snap := Mod23Fight.lock(cfg)
	cfg = Mod23Config.from({"layout.cover": false})
	t.eq(_view(Mod23Fight.play("a1_line", 1, {}, snap)), _view(P.play("a1_line", 1)), "这一场：按开场快照（全开）")
	var next := Mod23Fight.lock(cfg)
	t.eq(_view(Mod23Fight.play("a1_line", 1, {}, next)), _view(_without("a1_line", 1, "02P4")), "下一场：重读，关 02P4")
	t.eq(next["reasons"], {"02P4": "disabled"}, "快照记原因")


static func run_eight(t: TestCase) -> void:
	t.begin("MOD-23 · 八个 ID 应测与实测差集：全开 8 / 8；逐关少这一项；全关 0；差集都空")
	var all := Mod23Fight.eight(_snap({}))
	t.eq([all["expected"].size(), all["tested"].size(), all["diff"]], [8, 8, [] as Array[String]], "全开")
	for card in P07MarcusFormation.CARDS:
		var r := Mod23Fight.eight(_off(card))
		t.eq([r["tested"].has(card), r["tested"].size(), r["diff"]], [false, 7, [] as Array[String]], "关 %s" % card)
	var none := Mod23Fight.eight(Mod23Fight.lock(Mod23Config.from({}, false)))
	t.eq([none["expected"].size(), none["tested"].size(), none["diff"]], [0, 0, [] as Array[String]], "服务不在 / 全关")


static func run_not_held(t: TestCase) -> void:
	t.begin("MOD-23 · 未持：开着也不补牌，与不持逐事件一致；合法组合")
	var on := _snap({})
	t.eq(_view(Mod23Fight.play("a1_line", 1, {"held": []}, on)), _view(P.play("a1_line", 1, {"held": []})), "不持：同原服务")
	t.eq((Mod23Fight.play("a1_line", 1, {"held": []}, _off("02P2"))["off"] as Dictionary), {}, "关着但没持：off 不列")
	var combo := _snap({"layout.discipline": false, "order.pair": false})
	t.eq(_view(Mod23Fight.play("a2_cancel", 1, {}, combo)), _view(_without("a2_cancel", 1, "02P1")), "关 02P2 + 02P1（a2_cancel 不持 02P2）= 只去 02P1")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-23 · 窗口状态与开关快照两轮读回；旧状态无快照 = 全开 missing")
	var cfg := Mod23Config.from({"order.swap": false, "layout.hold": false})
	var st := P.state_of("a2_relay_aab", 5)
	var a := Mod23Run.restore(Mod23Run.save(st, cfg))
	var b := Mod23Run.restore(Mod23Run.save(a[0], a[1]))
	t.eq([P.state_text(b[0]), JSON.stringify((b[1] as Mod23Config).to_dict())], [P.state_text(st), JSON.stringify(cfg.to_dict())], "两轮一致")
	t.eq((b[1] as Mod23Config).off_cards(), ["02S2", "02P3"] as Array[String], "关着的读回仍关")
	var old := Mod23Run.restore(P.state_text(st))
	t.eq([(old[1] as Mod23Config).sources[Mod23Keys.PAIR], (old[1] as Mod23Config).off_cards()], ["missing", [] as Array[String]], "旧状态：missing，全开")
