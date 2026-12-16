## P07-L1-14 敌人身家（[P07EnemyWealth]）核心：公开敌情 → 收益行三态（隐藏 / 仅基础 / 可预计）。
## 基础额与打赢那一下同一份；两次取整的样例 30 → 36 → 40、11 → 17 → 19 对真发钱（[method NodeEvents._pay_battle_reward] 进钱包）；
## 求饶价从基础算（30 × 3 = 90）；确定为零写 0；用过的点、非战斗点、看不见的敌情什么都不给；大地【万象】到手前会变只给基础；
## 连查 20 次钱包、时钟、随机流、物品编号都不动。
extends RefCounted

const G := preload("res://tests/run/test_god_cards_388.gd")
const W := preload("res://core/run/p07/p07_enemy_wealth.gd")


## 第一个有敌人、没用过的战斗点
static func _foe(run: RunState, type: StringName = &"battle") -> MapNode:
	var ids := run.map.node_ids()
	ids.sort()
	for id in ids:
		var n := run.map.get_node(id)
		if NodeEvents.effective_type(n) == type and EnemyKit.has_enemy(n.content) and not n.is_visited():
			return n
	return null


## 构造：经济规则只给 [param base]（不看强度、深度、难度）
static func _flat(run: RunState, base: int) -> void:
	var e := EconomyRules.new()
	e.reward_base = base
	e.reward_per_strength = 0
	e.reward_depth_gain = 0.0
	e.reward_difficulty_gain = 0.0
	run.economy = e
	run.events.economy = e


## 构造：军功倍率 [param mult]、钱包对打赢的钱加 [param pct]%
static func _mods(run: RunState, mult: float, pct: float) -> void:
	run.hooks.register(&"run_context", func() -> RunContext:
		var c := RunContext.new()
		c.battle_reward_mult = mult
		return c)
	run.wallet.bonus_pct = func(reason: StringName) -> float: return pct if reason == &"battle" else 0.0


static func run_base(t: TestCase) -> void:
	t.begin("P07-L1-14 · 已知敌人、没有修正：只写基础额，和打赢那一下、旧摘要用同一份；求饶价从基础算")
	var run := G._start(41)
	var node := _foe(run) if run != null else null
	t.not_null(node, "开局图上有战斗点")
	if node == null:
		return
	var w := W.of(run, node.id)
	var real := run.economy.battle_reward(int(node.content.get("strength", 0)), float(EnemyPlacer.depths_of(run.map).get(node.id, 0.0)), run.chapter.difficulty)
	t.eq([w["state"], w["base"], w["merit"], w["wallet"]], [W.EXPECTED, real, real, real], "可预计；三个数都是基础额（经济规则按强度、深度、难度现算）")
	t.eq(W.lines(w), W.tx("wealth") % CoinShort.coin(real), "一行：敌人身家 + 金币")
	t.eq(run.events.ransom_price(node, node.content, 3.0), roundi(real * 3.0), "求饶价 = 基础 × 3")


static func run_examples(t: TestCase) -> void:
	t.begin("P07-L1-14 · 两次各自取整：30 → 36 → 40、11 → 17 → 19；和真发进钱包的数一样；求饶仍是 30 × 3 = 90")
	var run := G._start(42)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	for c in [[30, 1.2, 10.0, 36, 40], [11, 1.5, 10.0, 17, 19]]:
		_flat(run, c[0])
		_mods(run, c[1], c[2])
		var w := W.of(run, node.id)
		t.eq([w["state"], w["base"], w["merit"], w["wallet"]], [W.EXPECTED, c[0], c[3], c[4]], "%d × %s → %d，+%s%% → %d" % [c[0], c[1], c[3], c[2], c[4]])
		t.eq(W.lines(w), W.tx("wealth") % CoinShort.coin(c[0]) + W.tx("expect") % CoinShort.coin(c[4]) + "\n" + W.tx("chain") % [c[0], c[3], c[4]],
			"%d：写基础、预计到手，再写三个数" % c[0])
		var before := run.wallet.balance
		run.events._pay_battle_reward(node, node.content)     # 真发：打赢那一下的同一个函数
		t.eq(run.wallet.balance - before, c[4], "%d：真发进钱包的正好是预计到手" % c[0])
	_flat(run, 30)
	_mods(run, 1.2, 10.0)
	t.eq(run.events.ransom_price(node, node.content, 3.0), 90, "求饶价按基础：30 × 3 = 90（不是 40 × 3）")


static func run_zero(t: TestCase) -> void:
	t.begin("P07-L1-14 · 确定为零写 0：基础为零写「0」；军功倍率为零写预计到手 0（和看不见分开）")
	var run := G._start(43)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	_flat(run, 0)
	var w := W.of(run, node.id)
	t.eq([w["state"], w["base"], W.lines(w)], [W.EXPECTED, 0, W.tx("wealth") % CoinShort.coin(0)], "基础为零：敌人身家 0")
	_flat(run, 30)
	_mods(run, 0.0, 10.0)
	w = W.of(run, node.id)
	t.eq([w["base"], w["merit"], w["wallet"]], [30, 0, 0], "倍率为零：到手 0")
	t.check(W.lines(w).contains(W.tx("expect") % CoinShort.coin(0)), "写明预计到手 0")


static func run_hidden(t: TestCase) -> void:
	t.begin("P07-L1-14 · 隐藏：非战斗点、用过的战斗点、不存在的点、敌情没揭示（进阶 11）什么都不给，连空行也没有")
	var run := G._start(44)
	if run == null:
		t.check(false, "开局")
		return
	var other := -1
	for id in run.map.node_ids():
		if NodeTooltip.category_of(run.map.get_node(id)) != "battle":
			other = id
			break
	t.eq(W.lines(W.of(run, other)), "", "非战斗点：空串")
	t.eq(W.of(run, 99999)["state"], W.HIDDEN, "不存在的点：隐藏")
	var node := _foe(run)
	var keep_state := node.state
	node.state = MapNode.State.VISITED     # 构造：打过了（只剩地面物）
	var w := W.of(run, node.id)
	t.eq([w["state"], w["base"], W.lines(w)], [W.HIDDEN, 0, ""], "打过的点（只剩地面物）：撤下整行")
	node.state = keep_state
	var d: DifficultyDef = null
	for x in GameFlow.load_difficulties():
		if (x as DifficultyDef).id == &"ascension_11":
			d = x
	var c := TestSupport.load_content("free_mode", ["loadouts", "events"])
	var far_run := RunState.start(c.chapter, 45, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], d) if d != null else null
	if far_run == null:
		t.check(false, "进阶 11 开局")
		return
	if far_run.phase == RunState.Phase.PICK_SPAWN:
		far_run.pick_spawn(far_run.map.entry_ids[0])
	var hidden := 0
	var shown := 0
	for id in far_run.map.node_ids():
		var n := far_run.map.get_node(id)
		if not EnemyKit.has_enemy(n.content) or NodeTooltip.category_of(n) != "battle":
			continue
		var x := W.of(far_run, id)
		if far_run.intel_visible(id):
			shown += 1
			t.check(x["state"] != W.HIDDEN, "看得见的点 %d：给收益行" % id)
		else:
			hidden += 1
			t.eq([x["state"], x["base"], x["merit"], x["wallet"], W.lines(x)], [W.HIDDEN, 0, 0, 0, ""], "敌情没揭示的点 %d：什么都不给" % id)
	t.check(hidden > 0, "进阶 11 有看不见敌情的战斗点（%d 个，看得见 %d 个）" % [hidden, shown])


static func run_earth_unsettled(t: TestCase) -> void:
	t.begin("P07-L1-14 · 大地【万象】：路上或这个点还有没见过的点的类型 = 到手前会变，只给基础；都见过 = 可预计")
	var run := G._start(46, &"earth")
	var lv := LevelModule.of(run) if run != null else null
	if lv == null or run.active_faith_id() != &"earth":
		t.check(false, "开局奉大地之神")
		return
	var node := _foe(run)
	lv.taken["god_earth_myriad"] = 1
	lv.god_state[EarthHeavenPerk.TYPES_KEY] = ["rest"]
	var w := W.of(run, node.id)
	t.eq([w["state"], w["merit"], w["wallet"]], [W.BASE, 0, 0], "战斗点没见过：仅基础，不写预计")
	t.eq(W.lines(w), W.tx("wealth") % CoinShort.coin(int(w["base"])), "只写基础一行")
	lv.god_state[EarthHeavenPerk.TYPES_KEY] = ["rest", String(NodeEvents.effective_type(node))]
	w = W.of(run, node.id)
	t.eq(w["state"], W.EXPECTED, "见过这一类：可预计")
	t.eq(w["wallet"], roundi(int(w["merit"]) * (1.0 + EarthHeavenPerk.gold_pct(lv) / 100.0)), "钱包加成按【万象】现值（两种 +20%）")
	var shop := -1
	for id in run.map.node_ids():
		if String(NodeEvents.effective_type(run.map.get_node(id))) not in ["rest", String(NodeEvents.effective_type(node))]:
			shop = id
			break
	t.eq(W.of(run, node.id, [shop, node.id])["state"], W.BASE, "路上有没见过的一类：仅基础")
	lv.taken.erase("god_earth_myriad")
	t.eq(W.of(run, node.id, [shop, node.id])["state"], W.EXPECTED, "没有【万象】：路上怎么走都可预计")


static func run_no_side_effects(t: TestCase) -> void:
	t.begin("P07-L1-14 · 连查 20 次：钱包、倒计时、随机流、物品编号、地图都不动（只读）")
	var run := G._start(47)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	_mods(run, 1.2, 10.0)
	var cd := CountdownModule.of(run)
	var snap := func() -> Array:
		return [run.wallet.balance, cd.left() if cd != null else -1, JSON.stringify(run.rng.to_dict()) if run.rng != null else "", ItemInstance._next_uid, JSON.stringify(run.map.to_dict())]
	var before: Array = snap.call()
	var first := JSON.stringify(W.of(run, node.id))
	var same := 0
	for _i in 20:
		if JSON.stringify(W.of(run, node.id)) == first:
			same += 1
	t.eq(same, 20, "20 次给的都是同一份")
	t.eq(snap.call(), before, "钱包、倒计时、随机流、物品编号、地图都没动")


static func run_board_fit(t: TestCase) -> void:
	t.begin("P07-L1-14 · A2 敌盘尺寸：棋盘区 324×216，两轴取小、每格最多 36；格子不到 24 转侧栏；侧栏每格夹在 24～36")
	t.eq(W.board_fit(Vector2i(9, 6)), {"cell": 36.0, "size": Vector2(324, 216), "side": false}, "9×6：每格 36，正好 324×216")
	t.eq(W.board_fit(Vector2i(7, 6)), {"cell": 36.0, "size": Vector2(252, 216), "side": false}, "7×6：仍按 36，宽 252 居中")
	t.eq(W.board_fit(Vector2i(4, 3)), {"cell": 36.0, "size": Vector2(144, 108), "side": false}, "小盘：不放大过 36")
	t.eq(W.board_fit(Vector2i(12, 6)), {"cell": 27.0, "size": Vector2(324, 162), "side": false}, "12×6：按宽缩到 27")
	var tall := W.board_fit(Vector2i(9, 10))
	t.check(is_equal_approx(float(tall["cell"]), 21.6) and bool(tall["side"]), "9×10：按高缩到 21.6 < 24：转侧栏")
	t.eq(W.board_fit(Vector2i(16, 6))["side"], true, "16×6（超宽）：转侧栏")
	var framed := W.board_fit(Vector2i(9, 6), 16.0)
	t.check(is_equal_approx(float(framed["cell"]), 184.0 / 6.0) and is_equal_approx((framed["size"] as Vector2).y, 216.0) and not bool(framed["side"]), "带外框（每边 16）：框算在 324×216 里，9×6 按高缩到 30.7")
	t.eq(W.board_fit(Vector2i(16, 6), 16.0)["side"], true, "带外框的 16×6：仍转侧栏")
	t.eq([W.side_cell(Vector2i(16, 6), 388.0), W.side_cell(Vector2i(7, 6), 388.0), W.side_cell(Vector2i(30, 6), 388.0)], [24.25, 36.0, 24.0], "侧栏：放得下按宽、最多 36、最少 24（再宽就滚动）")


static func run_board_read_only(t: TestCase) -> void:
	t.begin("P07-L1-14 · A2 只读敌盘：同节点内容那一份、不改物品编号；隐藏时不给；签名随加成、点的状态、敌人内容变")
	var run := G._start(48)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	var uid0 := ItemInstance._next_uid
	var board := W.board_of(run, node.id)
	t.eq(ItemInstance._next_uid, uid0, "建一份敌盘：物品编号计数器还回去")
	var real := EnemyKit.board_of(node.content, run.items)
	t.check(board != null and board.size == real.size and board.items().map(func(i: ItemInstance) -> String: return String(i.def.id)) == real.items().map(func(i: ItemInstance) -> String: return String(i.def.id)),
		"和战前屏那一份同样大小、同样的道具")
	var sig := W.signature(run, node.id)
	_mods(run, 1.2, 0.0)
	var sig2 := W.signature(run, node.id)
	t.check(sig2 != sig, "加成变了：签名变")
	node.content["board"] = [9, 6]
	t.check(W.signature(run, node.id) != sig2, "敌人棋盘变了：签名变")
	var keep := node.state
	node.state = MapNode.State.VISITED
	t.check(W.board_of(run, node.id) == null, "打过的点：不给敌盘")
	node.state = keep
	t.eq(W.signature(run, 99999), "", "不存在的点：空签名")
