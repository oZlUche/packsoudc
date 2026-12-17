## MOD-20 布鲁图斯负重五个开关（[Mod20Config] [Mod20Move] [Mod20Guard] [Mod20Run]），全部在 L2-10 原规则与原演练（真服务）上跑：
## 默认全开与直接调原演练逐字一致；关掉任一项即使带旧意图也不扣它的金、不耗存次、不改另一项；03P2 关着冻结存次、不补记、
## 重开只认合法新步；半载两侧、零耗时、余金不足、同一步互斥、跨章；容量 64 的 31/32/51/52/64/超载 = 0/8/8/16/24/24；
## 盾与大件格挡各自只去这一来源；锁定场次按原快照、下一场重读；真打原场景；存读两轮。
extends RefCounted

const L := preload("res://tests/run/test_p07_brutus_load.gd")
const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")
const E := preload("res://core/run/faith/p07_brutus_load_effect.gd")
const K := preload("res://core/run/faith/p07_brutus_load_cards.gd")

const ALL4 := ["03P1", "03P2", "03S1", "03S2"]


## 同原 run_route，但每一步经开关层
static func _route(route: String, auto: bool, cfg: Mod20Config, cards: Array = ALL4) -> P07BrutusLoadPractice:
	var p := P.open(cards)
	for a in P.ROUTES[route]:
		match String(a[0]):
			"drop":
				p.drop(String(a[1]))
			"pick":
				p.pick(String(a[1]))
			"step":
				Mod20Move.step_to(p, int(a[1]), cfg, {"auto": auto})
	return p


static func run_config(t: TestCase) -> void:
	t.begin("MOD-20 · 配置：未设置 = 原版全开；写 false 关；坏值只停本项；服务不在 = absent；资格还要持牌；关着的牌从持牌表拿掉")
	t.check(Mod20Keys.present(), "L2-10：负重演练在")
	var c := Mod20Config.from({})
	t.eq([c.off_cards(), c.filter(ALL4)], [[] as Array[String], ALL4], "默认全开：不拿掉任何牌")
	c = Mod20Config.from({"load.haul": false, "guard.shield": "x", "zz": 1})
	t.eq([c.on(Mod20Keys.HAUL), c.on(Mod20Keys.SHIELD), c.sources[Mod20Keys.SHIELD], c.off_cards(), c.unknown], [false, true, "invalid", ["03S1"] as Array[String], {"zz": 1}],
		"关 03S1；盾坏值仍开；未知键留")
	t.eq(Mod20Config.from({}, false).off_cards().size(), 5, "服务不在：五项全关")
	var p := P.open(["03P2"])
	t.eq([c.allowed(p, Mod20Keys.DASH)["reason"], c.allowed(p, Mod20Keys.LIGHT)["reason"], c.allowed(p, Mod20Keys.HAUL)["reason"]], ["not_held", "", "disabled"], "没持 03S2：not_held（开着不补牌）")


static func run_default_parity(t: TestCase) -> void:
	t.begin("MOD-20 · 默认全开：两条样本路线、三种用法，经开关层与原演练逐字一致")
	var on := Mod20Config.from({})
	for route in P.ROUTE_KEYS:
		for v in P.VARIANTS:
			var raw := P.run_route(route, v)
			var mine := _route(route, v == P.USE, on, [] if v == P.NONE else K.TRIPS[K.TRIP_ROAD])
			t.eq(JSON.stringify(mine.to_dict()), JSON.stringify(raw.to_dict()), "%s / %s：逐字一致" % [route, v])


static func run_haul_dash_off(t: TestCase) -> void:
	t.begin("MOD-20 A1 · 03S1 / 03S2 各自关：请求了也不扣金、照原价走；另一项照常；半载两侧、零耗时、余金不足、同一步互斥照原规则")
	var no_s1 := Mod20Config.from({"load.haul": false})
	var no_s2 := Mod20Config.from({"load.dash": false})
	var on := Mod20Config.from({})
	var b := Mod20Move.bill(L.move(2, 155, {"s1": true}), no_s1)
	t.eq([b["why"], b["time"], b["fee"], b["off"]], ["", 4, 0, {"s1": "disabled"}], "03S1 关：超载 2 + 2 照原价 4，不收 1 金")
	t.eq([Mod20Move.bill(L.move(2, 155, {"s1": true}), on)["time"], Mod20Move.bill(L.move(2, 155, {"s1": true}), on)["fee"]], [3, 1], "开着：原规则 3 时、1 金")
	b = Mod20Move.bill(L.move(2, 28, {"s2": true, "stored": 1}), no_s2)
	t.eq([b["time"], b["fee"], b["p2"]["why"]], [1, 0, R.P_OK], "03S2 关但请求了：不收 3 金，存次照原规则兑现（2 → 1）")
	b = Mod20Move.bill(L.move(2, 28, {"s2": true, "stored": 1}), on)
	t.eq([b["time"], b["fee"], b["p2"]["why"]], [1, 3, R.P_S2], "开着：疾走与存次同一步互斥，存次留着")
	t.eq([Mod20Move.bill(L.move(2, 31, {"s2": true}), on)["why"], Mod20Move.bill(L.move(2, 32, {"s2": true}), on)["why"]], ["", R.W_NOT_LIGHT], "半载两侧：31 / 64 可疾走，32 不行（原规则）")
	t.eq([Mod20Move.bill(L.move(2, 31, {"s2": true}), no_s2)["fee"], Mod20Move.bill(L.move(2, 32, {"s2": true}), no_s2)["why"]], [0, ""], "关着两侧都照原价走（不拒绝整步）")
	t.eq(Mod20Move.bill(L.move(2, 28, {"s2": true, "gold": 2}), on)["why"], R.W_NO_GOLD, "开着余金不足：原规则拒绝")
	t.eq([Mod20Move.bill(L.move(2, 28, {"s2": true, "gold": 2}), no_s2)["why"], Mod20Move.bill(L.move(2, 28, {"s2": true, "gold": 2}), no_s2)["fee"]], ["", 0], "关着余金不足：照原价走、不收")
	t.eq(Mod20Move.bill(L.move(0, 28, {"stored": 1}), on)["p2"]["why"], R.P_ZERO, "零耗时：存次留着（原规则）")
	t.eq(Mod20Move.bill(L.move(2, 165, {"s1": true}), no_s1)["why"], R.W_OVER_HARD, "硬上限照常先判")
	t.eq(Mod20Move.bill(L.move(1, 155, {"s1": true, "held": []}), on)["why"], R.W_NOT_HELD, "开着但没持：原规则拒绝（开关不补牌）")
	var a := P.open(ALL4)
	var raw := P.open(["03P1", "03P2", "03S2"])
	for x in [a, raw]:
		x.drop("keg")
	var g0 := a.gold()
	var r := Mod20Move.step_to(a, 1, no_s1, {"s1": true})
	var r0 := raw.step_to(1, {})
	t.eq([r["made"], r["time"], a.gold(), r["off"]], [true, r0["time"], g0, {"s1": "disabled"}], "演练里请求 03S1（旧意图）：照原价走、金不动")
	t.eq([a.held(), (a.record["uses"] as Array).size()], [ALL4 as Array[String], 0], "持牌表原样放回；没有使用记录")
	t.eq(Mod20Move.asks(a, 2, no_s1)["s1"], "disabled", "按键原因：disabled")


static func run_light_off(t: TestCase) -> void:
	t.begin("MOD-20 A1 · 03P2 关：不积次、不兑现、已存冻结；关着走过的点不补记；重开只认合法新步")
	var off := Mod20Config.from({"load.light": false})
	var on := Mod20Config.from({})
	var p := L.light_one(["03P2"])
	for id in [4, 5, 9]:
		Mod20Move.step_to(p, id, on)
	t.eq([int(p.p2()["stored"]), int(p.p2()["count"])], [1, 0], "开着：三个新普通点存一次")
	var c0 := p.clock()
	var r := Mod20Move.step_to(p, 8, off)
	t.eq([String(r["p2"]["why"]), p.clock() - c0, int(p.p2()["stored"]), int(p.p2()["used"])], [R.P_NONE, 2, 1, 0], "关着走长路 9 → 8：原价 2、存次冻结 1、不兑现")
	Mod20Move.step_to(p, 4, off)
	Mod20Move.step_to(p, 1, off)
	t.eq([int(p.p2()["count"]), (p.p2()["counted"] as Array).size()], [0, 3], "关着首到 8、1：不积次（只有先前三点）")
	var back := Mod20Move.step_to(p, 2, on)
	t.eq([String(back["p2"]["why"]), int(p.p2()["stored"]), int(p.p2()["used"])], [R.P_OK, 0, 1], "重开：下一合法步兑现那一次")
	Mod20Move.step_to(p, 1, on)
	Mod20Move.step_to(p, 0, on)
	t.eq([int(p.p2()["count"]), (p.p2()["counted"] as Array).size()], [1, 4], "重开后：1、0 不补记（1 是回访、0 是起点），只有 2 这一新步记一次")
	p.next_chapter()
	Mod20Move.step_to(p, 4, off)
	t.eq([int(p.p2()["count"]), int(p.p2()["stored"]), p.cashed()], [1, 0, 0], "跨章：存次与计数照原规则带过去；关着新章首到不记")


static func run_shield_table(t: TestCase) -> void:
	t.begin("MOD-20 A2 · 容量 64：31 / 32 / 51 / 52 / 64 / 超载 = 0 / 8 / 8 / 16 / 24 / 24；关 03P1 = 全 0；大件格挡不受影响")
	var on := Mod20Config.from({})
	var off := Mod20Config.from({"guard.shield": false})
	var ws := [31, 32, 51, 52, 64, 155]
	t.eq(ws.map(func(w: int) -> int: return Mod20Guard.shield_at(w, 64, ["03P1"], on)), [0, 8, 8, 16, 24, 24], "开着：原档盾")
	t.eq(ws.map(func(w: int) -> int: return Mod20Guard.shield_at(w, 64, ["03P1"], off)), [0, 0, 0, 0, 0, 0], "关着：0")
	t.eq(ws.map(func(w: int) -> int: return Mod20Guard.shield_at(w, 64, [], on)), [0, 0, 0, 0, 0, 0], "没持：0（开着不补牌）")
	var both := ["03P1", "03P4"]
	var pl := Mod20Guard.plan(F.HEAVY, both, off)
	var pb := Mod20Guard.plan(F.HEAVY, both, Mod20Config.from({"guard.ballast": false}))
	var pa := Mod20Guard.plan(F.HEAVY, both, on)
	t.eq([pa["shield"], pa["p4_block"]], [24, 3], "全开：盾 24、大件格挡 +3")
	t.eq([pl["shield"], pl["p4_block"], pl["off"]], [0, 3, ["03P1"]], "关盾：只去盾，大件格挡 +3 照旧")
	t.eq([pb["shield"], pb["p4_block"], pb["off"]], [24, 0, ["03P4"]], "关大件格挡：只去大件格挡，盾 24 照旧")
	t.eq(Mod20Guard.plan(["maul", "maul", "log"], ["03P4"], on)["p4_block"], 1, "同名重复大件只算一次（原规则）")
	t.eq([Mod20Guard.plan(F.PAIR, ["03P4"], on)["p4_block"], Mod20Guard.plan(F.LIGHT, ["03P4"], on)["p4_block"]], [2, 0], "不同大件：两件 +2；没有 4 格的 +0")


static func run_lock_and_fight(t: TestCase) -> void:
	t.begin("MOD-20 A2 · 锁定场次按原快照，下一场重读；卸下再拾回按此刻背包；真打原场景：关哪项只少那一项")
	var p := P.open(["03P1", "03P4"])
	var on := Mod20Config.from({})
	var off := Mod20Config.from({"guard.shield": false})
	var held: Array = p.held()
	var locked := Mod20Guard.lock(p.carried(), held, on)
	var cfg := off     # 开打后切开关
	t.eq([locked["shield"], locked["locked"]], [24, true], "开打锁定：盾 24")
	t.eq(Mod20Guard.lock(p.carried(), held, cfg)["shield"], 0, "下一场重读：0")
	p.drop("maul")
	p.drop("tower")
	var light := Mod20Guard.plan(p.carried(), held, on)
	p.pick("maul")
	p.pick("tower")
	var again := Mod20Guard.plan(p.carried(), held, on)
	t.check(int(light["weight"]) < int(again["weight"]) and int(again["p4_block"]) == int(locked["p4_block"]), "卸下变轻、拾回原样（大件格挡 %d）" % int(again["p4_block"]))
	var none := F.play("a2_ballast", {"held": []})
	var ballast_on := Mod20Guard.play("a2_ballast", on)
	var ballast_off := Mod20Guard.play("a2_ballast", Mod20Config.from({"guard.ballast": false}))
	t.eq([F.through(ballast_off), F.through(ballast_on) < F.through(none)], [F.through(none), true], "大件格挡关：与无牌一样；开着少挨")
	var sh_off := Mod20Guard.play("a2_shield", off)
	var sh_on := Mod20Guard.play("a2_shield", on)
	t.eq([F.line(sh_off, E.A_SHIELD_UP), int(F.line(sh_on, E.A_SHIELD_UP)["pool"]) > 0], [{}, true], "盾关：开场不建盾；开着建盾")
	var both_off := Mod20Guard.play("a2_both", Mod20Config.from({"guard.ballast": false}))
	t.eq(int(F.line(both_off, E.A_OPEN).get("p4", 0)), 0, "03P4 + 03S4 的场景只关大件格挡：卸货那 +2 照旧，大件格挡 0")
	t.check(F.blocked_total(both_off) > F.blocked_total(F.play("a2_both", {"held": []})), "卸货的格挡还在（只去大件格挡这一来源）")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-20 · 存读两轮：钱、路费、存次、盾与开关快照原样；读回后接着走与不存档一样；旧档没有快照 = 原版")
	var cfg := Mod20Config.from({"load.dash": false, "guard.shield": false})
	var p := P.open(ALL4)
	for a in P.ROUTES[P.ROUTE_LIGHT].slice(0, 9):
		if String(a[0]) == "drop":
			p.drop(String(a[1]))
		else:
			Mod20Move.step_to(p, int(a[1]), cfg, {"auto": true})
	var cur := p
	var c := cfg
	for i in 2:
		var got := Mod20Run.restore(JSON.parse_string(JSON.stringify(Mod20Run.save(cur, c))))
		cur = got[0]
		c = got[1]
		t.eq([cur.gold(), cur.clock(), int(cur.p2()["stored"]), (cur.record["uses"] as Array).size(), Mod20Guard.shield(cur, c), c.off_cards()],
			[p.gold(), p.clock(), int(p.p2()["stored"]), (p.record["uses"] as Array).size(), 0, ["03S2", "03P1"] as Array[String]], "第 %d 轮：钱、时间、存次、使用、盾、关着的牌原样" % (i + 1))
	for a in P.ROUTES[P.ROUTE_LIGHT].slice(9):
		for x in [[p, cfg], [cur, c]]:
			if String(a[0]) == "pick":
				(x[0] as P07BrutusLoadPractice).pick(String(a[1]))
			else:
				Mod20Move.step_to(x[0], int(a[1]), x[1], {"auto": true})
	var ra: Dictionary = JSON.parse_string(JSON.stringify(cur.to_dict()["record"]))     # 原演练读回不把小数还原成整数：两边都过一次 JSON 再比
	var rb: Dictionary = JSON.parse_string(JSON.stringify(p.to_dict()["record"]))
	var diff: Array = []
	for k in rb:
		if JSON.stringify(ra.get(k)) != JSON.stringify(rb[k]):
			diff.append(k)
	t.eq(diff, [], "读回后走完：与不存档一样（不同的键：%s）" % [diff])
	t.eq((p.record["uses"] as Array).filter(func(u: Dictionary) -> bool: return String(u["card"]) == "03S2").size(), 0, "疾走关着：全程没有 03S2 的使用、没收它的金")
	var lg := Mod20Run.restore(JSON.parse_string(JSON.stringify(p.to_dict())))
	t.eq([(lg[1] as Mod20Config).on(Mod20Keys.DASH), (lg[1] as Mod20Config).sources[Mod20Keys.DASH]], [true, "missing"], "旧档没有快照：原版开、missing")
