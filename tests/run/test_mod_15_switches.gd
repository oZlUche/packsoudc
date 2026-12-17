## MOD-15 战前身家 / 战后实收两个开关（[Mod15Config] [Mod15Wealth] [Mod15Receipt] [Mod15Run]）。
## 本版（L1-15）只有实收服务；身家服务不在 → 用可计数替身配出四种组合（关着一次都不许调用）。
## 实收用真打：同种子开 / 关钱包一样；关着没账、界面空、日志写旧数；关前进了结算的一笔按身份收尾、不再亮、不重记。
extends RefCounted

const R := preload("res://tests/run/test_p07_battle_receipt.gd")
const G := preload("res://tests/run/test_god_cards_388.gd")
const B := preload("res://core/run/p07/p07_battle_receipt.gd")


## 可计数的身家替身：同名方法，记每次调用
class WealthStub extends RefCounted:
	var calls: Array = []

	func of(_run: RunState, node_id: int, _path: Array) -> Dictionary:
		calls.append("of")
		return {"state": &"expected", "base": 30 + node_id, "merit": 36, "wallet": 40, "mult": 1.2, "pct": 10.0}

	func lines(w: Dictionary) -> String:
		calls.append("lines")
		return "+%d" % int(w.get("wallet", 0))

	func base_of(_run: RunState, _node: MapNode) -> int:
		calls.append("base_of")
		return 77

	func signature(_run: RunState, node_id: int, _path: Array) -> String:
		calls.append("signature")
		return "sig:%d" % node_id


## 一局：不建账（由开关层决定建不建），钱包 [param coins]
static func _run(seed_: int, coins: int, cfg: Mod15Config) -> RunState:
	var run := G._start(seed_)
	if run == null:
		return null
	var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
	board.place(ItemInstance.create(run.items.get_def(&"longsword")), Vector2i(0, 0))
	run.board = board
	run.hooks.register(&"player_spec", func() -> CombatantSpec:
		var me := run.compile_player()
		me.max_hp = 10000 * StatMath.ONE
		return me)
	run.wallet.balance = coins
	run.battle_receipt = {}
	Mod15Run.stamp(run, cfg)
	Mod15Receipt.start(run, 2, cfg)
	return run


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-15 · 两键：本版只有实收服务；身家不在（不加载）；清单写服务文件、存档归属")
	t.check(Mod15Keys.has(Mod15Keys.WEALTH) and Mod15Keys.has(Mod15Keys.RECEIPT) and not Mod15Keys.has(&"x"), "两键认得，别的不认")
	t.eq([Mod15Keys.present(Mod15Keys.WEALTH), Mod15Keys.present(Mod15Keys.RECEIPT)], [false, true], "L1-15：身家服务文件不在、实收在")
	t.check(Mod15Keys.service(Mod15Keys.WEALTH) == null, "不在的服务取不到（不报错）")
	t.check(Mod15Keys.service(Mod15Keys.RECEIPT) == B, "实收服务 = L1-15 的脚本本身")
	var inv := Mod15Keys.inventory()
	t.eq(inv.size(), 2, "清单两行")
	for row in inv:
		t.check(String((row as Dictionary).get("file", "")).begins_with("res://core/run/p07/"), "清单写服务文件：%s" % String(row.get("key", "")))


static func run_config(t: TestCase) -> void:
	t.begin("MOD-15 · 配置：没写 = 开；写 false = 关；非布尔 = 原基线（开、记 invalid）；本版不在 = 关（absent）；未知键原样留")
	var c := Mod15Config.from({}, {Mod15Keys.WEALTH: true})
	t.eq([c.on(Mod15Keys.WEALTH), c.on(Mod15Keys.RECEIPT)], [true, true], "默认两项都开")
	c = Mod15Config.from({"encounter.wealth_preview": false, "encounter.battle_receipt": 1, "foo": 3}, {Mod15Keys.WEALTH: true})
	t.eq([c.on(Mod15Keys.WEALTH), c.reasons[Mod15Keys.WEALTH]], [false, "disabled"], "写 false：关、原因 disabled")
	t.eq([c.on(Mod15Keys.RECEIPT), c.sources[Mod15Keys.RECEIPT], c.query(Mod15Keys.RECEIPT)["invalid"]], [true, "invalid", true], "非布尔：开、来源 invalid")
	t.eq(c.unknown, {"foo": 3}, "未知键原样留")
	c = Mod15Config.from({})
	t.eq([c.on(Mod15Keys.WEALTH), c.reasons[Mod15Keys.WEALTH], c.query(Mod15Keys.WEALTH)["present"]], [false, "absent", false], "真实 L1-15：身家不在 → 关、absent")
	var back := Mod15Config.from_dict(JSON.parse_string(JSON.stringify(Mod15Config.pick(false, true).to_dict())))
	t.eq([back.on(Mod15Keys.WEALTH), back.on(Mod15Keys.RECEIPT), back.configured[Mod15Keys.WEALTH]], [false, true, false], "JSON 来回：原样")
	t.eq(Mod15Config.from("x").configured.size(), 2, "坏配置：两项都按默认")
	t.eq(c.query(&"nope")["reason"], "unknown", "查询不认得的键：unknown")


static func run_wealth_combos(t: TestCase) -> void:
	t.begin("MOD-15 · 身家四种组合（替身）：关着一次都不调用、行隐藏不留空；开着原样转给服务；实收开关不影响身家")
	var run := G._start(61)
	if run == null:
		t.check(false, "开局")
		return
	var ids := run.map.node_ids()
	ids.sort()
	var node := run.map.get_node(ids[1])
	for combo in [[true, true], [true, false], [false, true], [false, false]]:
		var cfg := Mod15Config.pick(combo[0], combo[1], {Mod15Keys.WEALTH: true})
		var stub := WealthStub.new()
		var v := Mod15Wealth.view(run, node.id, [], cfg, stub)
		var ln := Mod15Wealth.line(run, node.id, [], cfg, stub)
		var sig := Mod15Wealth.signature(run, node.id, [], cfg, stub)
		var reward := Mod15Wealth.summary_reward(run, node, cfg, stub)
		var tag := "身家%s 实收%s" % ["开" if combo[0] else "关", "开" if combo[1] else "关"]
		if combo[0]:
			t.eq([v["state"], v["base"], v["why"], ln, sig, reward], [&"expected", 30 + node.id, "", "+40", "sig:%d" % node.id, 77], "%s：原样转给服务" % tag)
			t.eq(stub.calls, ["of", "of", "lines", "signature", "base_of"], "%s：每个入口各调一次" % tag)
		else:
			var old := run.economy.battle_reward(int(node.content.get("strength", 0)), EnemyPlacer.depths_of(run.map).get(node.id, 0.0), run.chapter.difficulty)
			t.eq([v["state"], v["base"], v["why"], ln, sig, reward], [&"hidden", 0, "disabled", "", "", old], "%s：隐藏、空行、空签名、摘要写原来的数" % tag)
			t.eq(stub.calls, [], "%s：替身一次都没被调用" % tag)
	var real := Mod15Wealth.view(run, node.id, [], Mod15Config.from({}))
	t.eq([real["state"], real["why"]], [&"hidden", "absent"], "真实 L1-15（不在）：隐藏、原因 absent")


static func run_receipt_same_seed(t: TestCase) -> void:
	t.begin("MOD-15 · 实收同种子开 / 关：钱包一样；关着没账、存档不多键、界面空、日志写旧数、搜刮页不认哪一笔")
	var on := _run(71, 88, Mod15Config.pick(false, true))
	var off := _run(71, 88, Mod15Config.pick(false, false))
	if on == null or off == null:
		t.check(false, "开局")
		return
	var res := {}
	for pair in [["on", on], ["off", off]]:
		var run: RunState = pair[1]
		var node := R._foe(run)
		R._flat(run, 30)
		R._mods(run, 1.2, 10.0)
		if run.travel != null:
			run.travel.current_id = node.id     # 构造：玩家站在这个点上（搜刮页认脚下那一笔）
		var f := R._fight(run, node)
		var cfg := Mod15Run.config_of(run)
		res[pair[0]] = {"won": f[0], "paid": f[1], "wallet": run.wallet.balance, "book": B.book(run).size(),
			"log": Mod15Receipt.log_amount(run, node, int(f[1]), cfg), "view": Mod15Receipt.view(run, "", cfg),
			"page": Mod15Receipt.page_id(run, cfg), "key": run.to_dict().has("battle_receipt"), "rng": run.rng.to_dict()}
	t.eq([res.on.won, res.off.won], [true, true], "两边都打赢")
	t.eq([res.on.wallet, res.off.wallet], [128, 128], "钱包一样：88 → 128")
	t.eq([res.on.rng, res.on.paid], [res.off.rng, res.off.paid], "随机流、rewarded 交的数一样")
	t.eq([res.on.book, res.on.log, res.on.key], [1, 40, true], "开：一笔、日志写实收 40、存档有键")
	t.check(not (res.on.view as Dictionary).is_empty() and String(res.on.page) != "", "开：界面有行、搜刮页认这一笔")
	t.eq([res.off.book, res.off.log, res.off.key, res.off.view, res.off.page], [0, 36, false, {}, ""], "关：没账、日志旧数 36、没存档键、界面空、页不认")


static func run_settling_then_off(t: TestCase) -> void:
	t.begin("MOD-15 · 关之前已进结算的一笔：支付按身份入账、离开照记；不再亮、界面空；重复回调不重记；开关层从不写钱包")
	var run := _run(72, 88, Mod15Config.pick(false, true))
	var node := R._foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	var on := Mod15Config.pick(false, true)
	var off := Mod15Config.pick(false, false)
	var id := Mod15Receipt.open(run, node, {"type": "battle"}, on)
	t.eq(B.entry(run, id)["state"], B.SETTLING, "开着时锁定：结算中")
	t.eq(Mod15Receipt.open(run, node, {"type": "battle"}, off), "", "关着：不再开新的一笔")
	var bal := run.wallet.balance
	t.check(Mod15Receipt.pay(run, node, {"base": 30, "merit": 36, "before": 88, "got": 40, "after": 128}), "关着：支付照落到它自己的身份上")
	t.eq([B.entry(run, id)["state"], B.entry(run, id)["got"]], [B.PAID, 40], "已入账 40")
	t.check(not Mod15Receipt.pay(run, node, {"base": 99, "merit": 99, "before": 0, "got": 99, "after": 99}), "重复回调：不收")
	t.check(not Mod15Receipt.light(run, id, off), "关着：不亮")
	t.eq(Mod15Receipt.view(run, id, off), {}, "关着：界面空")
	t.check(Mod15Receipt.leave(run, id), "离开照记")
	t.eq([B.entry(run, id)["state"], B.book(run).size(), run.wallet.balance], [B.LEFT, 1, bal], "已离开、仍一笔、钱包没被开关层动过")
	t.check(not Mod15Receipt.light(run, id, on), "再开也不重亮（离开了）")


static func run_receipt_rules(t: TestCase) -> void:
	t.begin("MOD-15 · 开着原规则：零额 +0、先离开后入账、马上消费、下一场新一笔")
	var run := _run(73, 88, Mod15Config.pick(false, true))
	var node := R._foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	var cfg := Mod15Run.config_of(run)
	var a := Mod15Receipt.open(run, node, {"type": "battle"}, cfg)
	t.check(Mod15Receipt.pay(run, node, {"base": 0, "merit": 0, "before": 88, "got": 0, "after": 88}), "零额照记")
	t.eq([B.entry(run, a)["state"], B.entry(run, a)["got"]], [B.PAID, 0], "已入账 +0")
	t.check(Mod15Receipt.light(run, a, cfg) and not Mod15Receipt.light(run, a, cfg), "亮一次")
	Mod15Receipt.leave(run, a)
	var b := Mod15Receipt.open(run, node, {"type": "battle"}, cfg)
	t.check(b != a and b != "", "下一场：新一笔")
	t.check(Mod15Receipt.leave(run, b), "结算中先离开")
	t.check(Mod15Receipt.pay(run, node, {"base": 30, "merit": 36, "before": 88, "got": 40, "after": 128}), "晚到的钱照记")
	run.wallet.balance = 128
	run.wallet.spend(10, &"shop")
	var v := Mod15Receipt.view(run, b, cfg)
	t.eq([v["state"], v["got"], v["gain"], v["balance"]], [B.LEFT, 40, false, 118], "离开：实收 40 记着、不写本战；马上花 10 余额 118")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-15 · 冻结配置存读：宿主带上 save_of / load_into；JSON 来回两趟原样；旧档没有 = 默认（missing），不补写")
	var run := _run(74, 88, Mod15Config.pick(false, true))
	if run == null:
		t.check(false, "开局")
		return
	var d := Mod15Run.save_of(run)
	t.check(not d.is_empty(), "有快照")
	for i in 2:
		var other := G._start(74)
		Mod15Run.load_into(other, JSON.parse_string(JSON.stringify(d)))
		var c := Mod15Run.config_of(other)
		t.eq([c.on(Mod15Keys.RECEIPT), c.configured[Mod15Keys.WEALTH], c.reasons[Mod15Keys.WEALTH]], [true, false, "absent"], "第 %d 趟：实收开、身家写的关（本版不在）" % (i + 1))
		d = Mod15Run.save_of(other)
	var old := G._start(75)
	var c0 := Mod15Run.config_of(old)
	t.eq([c0.on(Mod15Keys.RECEIPT), c0.sources[Mod15Keys.RECEIPT]], [true, "missing"], "旧档：默认开、来源 missing")
	t.check(not old.module_inputs.has(Mod15Run.INPUT), "不替旧档补写")
	Mod15Run.load_into(old, {})
	Mod15Run.load_into(old, "bad")
	t.check(not old.module_inputs.has(Mod15Run.INPUT), "空 / 坏快照不写")
	t.check(Mod15Run.HOST_POINTS.size() >= 10, "交一线的接线点列着")
