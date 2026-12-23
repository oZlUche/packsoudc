## P07-L1-15 战后金币实收（[P07BattleReceipt]）A1：真实支付点的本战账目。
## 88 加 40 → 余额 128、本战 +40；再花 10 只把余额改成 118。夹进来的任务奖励不改本战实收；零额照记 +0（钱包不发信号）；
## 立即关闭（结算中就离开）；同一点连打两场是两笔；读回原样、不重亮；重复回调不重记；输了、跳过没有账；候选关着原路（存档不多键、日志写旧数）。
## 本战实收 = 钱包 earn 的返回值 = 钱包余额的实际增量 = 地图日志的数。
extends RefCounted

const G := preload("res://tests/run/test_god_cards_388.gd")
const B := preload("res://core/run/p07/p07_battle_receipt.gd")


## 第一个有敌人、没用过的点（[param type] 按实际类型）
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


## 一局：候选开着（建账），钱包 [param coins]；[param hp] 控制我方生命（定点前的整数），保证打赢或打输
static func _run(seed_: int, coins: int, hp: int = 10000) -> RunState:
	var run := G._start(seed_)
	if run == null:
		return null
	var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
	board.place(ItemInstance.create(run.items.get_def(&"longsword")), Vector2i(0, 0))
	run.board = board
	run.hooks.register(&"battle_player_spec", Callable())     # 开战走 battle_player_spec：撤掉，回落到下面测试控制的 player_spec
	run.hooks.register(&"player_spec", func() -> CombatantSpec:
		var me := run.compile_player()
		me.max_hp = hp * StatMath.ONE     # 测试控制：只管输赢，不碰钱
		return me)
	run.wallet.balance = coins
	B.start(run, 2)
	return run


## 真打一场：返回 [赢没赢, rewarded 交出的数（没发 = -1）]
static func _fight(run: RunState, node: MapNode) -> Array:
	var got := [-1]
	var grab := func(_n: MapNode, amount: int) -> void: got[0] = amount
	run.events.rewarded.connect(grab)
	var won := run.events.fight_content(node, StringName(NodeEvents.effective_type(node)), node.content)
	run.events.rewarded.disconnect(grab)
	return [won, got[0]]


static func run_example(t: TestCase) -> void:
	t.begin("P07-L1-15 · 88 + 40：真打一场，支付点记基础 30、修正后 36、实收 40、前 88 后 128；余额 128、本战 +40；再花 10 余额 118、本战仍 +40")
	var run := _run(51, 88)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	_flat(run, 30)
	_mods(run, 1.2, 10.0)
	var f := _fight(run, node)
	t.check(bool(f[0]), "这一场打赢了（测试控制生命）")
	var row := B.current(run)
	t.eq([row.get("state"), row.get("base"), row.get("merit"), row.get("got"), row.get("before"), row.get("after")], [B.PAID, 30, 36, 40, 88, 128],
		"已入账：基础 30、修正后 36、实收 40、入账前 88、入账后 128")
	t.eq(int(f[1]), 36, "原来的 rewarded 照旧交修正后的 36（钱包加成之前，旧消费者语义不变）")
	t.eq(run.wallet.balance, 128, "钱包真的从 88 到 128")
	t.eq(B.log_amount(run, node, int(f[1])), 40, "地图入账日志写实收 40（不是 36）")
	var v := B.view(run)
	t.eq([v["balance"], v["got"], v["gain"], v["state"]], [128, 40, true, B.PAID], "界面读数：金币 128、本战 +40、已入账")
	t.check(String(row["id"]).begins_with("2:%s:%s:%d:" % [run.run_id, String(run.chapter.id), node.id]) and String(row["type"]) == String(NodeEvents.effective_type(node)),
		"结算身份 = 槽位:远征:地图:点:第几笔；记着遭遇类型")
	run.wallet.spend(10, &"shop")
	v = B.view(run)
	t.eq([v["balance"], v["got"]], [118, 40], "再花 10：余额 118，本战实收不动")
	t.eq(B.book(run).size(), 1, "一场一笔")


static func run_other_income(t: TestCase) -> void:
	t.begin("P07-L1-15 · 同一步夹进来任务奖励：本战实收只记这一场的钱，余额跟钱包走")
	var run := _run(52, 88)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	_flat(run, 30)
	_mods(run, 1.2, 10.0)
	var quest := func(_n: MapNode, _amount: int) -> void: run.wallet.earn(25, &"commission")     # 构造：发奖后紧接着一笔任务奖励
	run.events.rewarded.connect(quest)
	_fight(run, node)
	run.events.rewarded.disconnect(quest)
	var row := B.current(run)
	t.eq([row.get("got"), row.get("after"), run.wallet.balance], [40, 128, 153], "本战 40、入账后 128；钱包 153（多的 25 是任务的）")
	t.eq(B.view(run)["balance"], 153, "余额读钱包现值 153")


static func run_zero(t: TestCase) -> void:
	t.begin("P07-L1-15 · 零额：钱包不发信号，账上照记「已入账 +0」（和结算中分开）")
	var run := _run(53, 88)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	_flat(run, 0)
	var signals := [0]
	var count := func(_b: int, _d: int, _r: StringName) -> void: signals[0] += 1
	run.wallet.changed.connect(count)
	_fight(run, node)
	run.wallet.changed.disconnect(count)
	var v := B.view(run)
	t.eq([signals[0], v["state"], v["got"], v["gain"], v["balance"]], [0, B.PAID, 0, true, 88], "钱包一个信号都没发；账：已入账、+0、余额 88")


static func run_close_early(t: TestCase) -> void:
	t.begin("P07-L1-15 · 立即关闭：结算中就离开 → 记离开；晚到的钱照记，不写本战、不再亮")
	var run := _run(54, 88)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	var id := B.open(run, node, {"type": "battle"})
	t.eq(B.view(run, id)["state"], B.SETTLING, "先锁定：结算中")
	t.check(B.leave(run, id), "结算中离开")
	t.check(B.pay(run, node, {"base": 30, "merit": 36, "before": 88, "got": 40, "after": 128}), "晚到的钱：认得这一笔，照记")
	var v := B.view(run, id)
	t.eq([v["state"], v["got"], v["gain"]], [B.LEFT, 40, false], "已离开：实收 40 记着，不写「本战 +」")
	t.check(not B.light(run, id), "离开了不亮")
	t.eq(B.book(run).size(), 1, "没有多出一笔")


static func run_two_same_node(t: TestCase) -> void:
	t.begin("P07-L1-15 · 同一点连打两场：两笔、身份不同、各入一次；钱包增量 = 两笔实收之和")
	var run := _run(55, 88)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	_flat(run, 30)
	_mods(run, 1.2, 10.0)
	var start := run.wallet.balance
	_fight(run, node)
	var first := B.current(run)
	B.leave(run, String(first["id"]))
	node.state = MapNode.State.UNVISITED     # 构造：再站一回同一个点
	_fight(run, node)
	var second := B.current(run)
	t.check(String(first["id"]) != String(second["id"]) and int(second["seq"]) == int(first["seq"]) + 1, "两笔身份不同（第几笔 +1）")
	t.eq([first["got"], second["got"], second["before"]], [40, 40, 128], "各 40；第二笔从 128 起")
	t.eq(run.wallet.balance - start, int(first["got"]) + int(second["got"]), "钱包增量 = 账上两笔实收之和")
	t.eq([B.entry(run, String(first["id"]))["state"], second["state"]], [B.LEFT, B.PAID], "第一笔离开了，第二笔已入账")


static func run_duplicate(t: TestCase) -> void:
	t.begin("P07-L1-15 · 重复回调：同一笔再交一遍不重记、不多一笔；本模块从不写钱包")
	var run := _run(56, 88)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	_flat(run, 30)
	_fight(run, node)
	var before := B.book(run)
	var balance := run.wallet.balance
	t.check(not B.pay(run, node, {"base": 99, "merit": 99, "before": 0, "got": 99, "after": 99}), "再交一遍：不收")
	B.light(run, String(B.current(run)["id"]))
	B.view(run)
	B.leave(run, String(B.current(run)["id"]))
	t.eq(B.book(run).size(), before.size(), "没多一笔")
	t.eq(B.current(run)["got"], (before[0] as Dictionary)["got"], "实收不变")
	t.eq(run.wallet.balance, balance, "亮、读、离开都不动钱包")


static func run_reload(t: TestCase) -> void:
	t.begin("P07-L1-15 · 存退读回：账原样（数都是整数），亮过的不再亮，没离开的还写本战")
	var run := _run(57, 88)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	_flat(run, 30)
	_mods(run, 1.2, 10.0)
	_fight(run, node)
	var id := String(B.current(run)["id"])
	t.check(B.light(run, id), "第一次展示亮一次")
	var saved := run.to_dict()
	t.check(saved.has("battle_receipt"), "存档里有这一键")
	var back: Dictionary = B.load_state(JSON.parse_string(JSON.stringify(saved["battle_receipt"])))
	t.eq(back, run.battle_receipt, "JSON 来回一趟：原样（整数还是整数）")
	run.battle_receipt = back
	t.check(not B.light(run, id), "读回后不再亮（不重播）")
	t.eq([B.view(run)["gain"], B.view(run)["got"]], [true, 40], "没离开：读回后仍写本战 +40")
	t.eq(B.load_state({"v": 2, "run_key": "x"}), {}, "认不得的版本：空（原路）")


static func run_no_win(t: TestCase) -> void:
	t.begin("P07-L1-15 · 输了、跳过：没有胜利账")
	var run := _run(58, 88, 1)
	var node := _foe(run) if run != null else null
	if node == null:
		t.check(false, "开局图上有战斗点")
		return
	_flat(run, 30)
	var f := _fight(run, node)
	t.check(not bool(f[0]), "这一场输了（测试控制生命 1）")
	run.events.pending_ransom = {}
	t.eq([B.book(run).size(), run.wallet.balance], [0, 88], "输了：没有账，钱包不动")
	var other := _foe(run, &"elite")
	if other == null:
		other = node
	run.events.pending_battle = {"node": other.id, "type": String(other.type), "content": other.content, "kind": "node"}
	run.events.skip_pending_battle()
	t.eq(B.book(run).size(), 0, "跳过：没有账")


static func run_off(t: TestCase) -> void:
	t.begin("P07-L1-15 · 候选关着：不建账、存档不多键；钱照发，地图日志写旧数")
	var run := _run(59, 88)
	if run == null:
		t.check(false, "开局")
		return
	run.battle_receipt = {}
	var node := _foe(run)
	_flat(run, 30)
	_mods(run, 1.2, 10.0)
	var f := _fight(run, node)
	t.eq([B.book(run).size(), run.to_dict().has("battle_receipt"), run.wallet.balance], [0, false, 128], "没有账、没有存档键；钱包照样 128")
	t.eq(B.log_amount(run, node, int(f[1])), 36, "日志写旧数 36")
	t.eq(B.view(run), {}, "界面读数：空")
