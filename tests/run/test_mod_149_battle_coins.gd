## MOD-149：普通战斗金币按场次结算（真 NodeEvents 子类、真敌人 / 掉落 / 经济规则；合成图：出生点连一个战斗点）。
extends RefCounted

const Q := preload("res://core/run/mod_149/mod149_battle_coins.gd")
const NE := preload("res://tests/run/test_node_events.gd")


class World:
	extends RefCounted
	var items: ItemDatabase
	var graph: MapGraph
	var travel: MapTravel
	var events: Mod149BattleCoins
	var wallet: Wallet
	var economy: EconomyRules
	var node: MapNode


static func _world(cfg: Dictionary = {}, strong: bool = true, seed_base: int = 300, with_wallet: bool = true) -> World:
	var w := World.new()
	w.items = ItemDatabase.new()
	w.items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var pool := enemies.pool(chapter.enemy_pool)
	w.graph = MapGraph.new()
	var spawn := MapNode.new()
	spawn.id = 0
	spawn.type = &"spawn"
	w.graph.add_node(spawn)
	var n := MapNode.new()
	n.id = 1
	n.type = &"battle"
	n.tier = 1
	n.content_seed = seed_base
	w.graph.add_node(n)
	w.graph.connect_nodes(0, 1)
	EnemyPlacer.fill(w.graph, pool, enemies, w.items, 0, &"")
	w.node = n
	w.travel = MapTravel.new(w.graph, ActionClock.new())
	w.travel.start_at(0)
	w.events = Q.new(w.graph, cfg)
	w.events.vitality = Vitality.new(5)
	w.events.rules = load(ContentPaths.asset_file("node_rules", String(chapter.node_rules)))
	w.events.pool = pool
	w.events.enemies = enemies
	w.events.items = w.items
	w.events.drop_rule = load(ContentPaths.asset_file("drop_rules", String(chapter.drop_rule)))
	w.economy = load(ContentPaths.asset_file("economy_rules", String(chapter.economy_rules)))
	w.events.economy = w.economy
	w.events.difficulty = chapter.difficulty
	if with_wallet:
		w.wallet = Wallet.new(0)
		w.events.wallet = w.wallet
	var spec := NE._strong(w.items) if strong else NE._weak()
	w.events.hooks.register(&"player_spec", func() -> CombatantSpec: return spec)
	w.events.bind(w.travel)
	return w


## 尸体里的东西：[[道具, x, y, 朝向], …]
static func _corpse(c: GridInventory) -> Array:
	var out: Array = []
	if c == null:
		return out
	for v in c.items():
		var inst := v as ItemInstance
		out.append([String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	out.sort_custom(func(a: Array, b: Array) -> bool: return str(a) < str(b))
	return out


static func _fight_once(w: World) -> Array:
	var box: Array = [null]
	var grab := func(_n: MapNode, corpse: GridInventory) -> void: box[0] = corpse
	w.events.loot_ready.connect(grab)
	w.travel.step_to(w.node.id)
	w.events.loot_ready.disconnect(grab)
	return _corpse(box[0])


static func run_win_pays_once(t: TestCase) -> void:
	var w := _world()
	var b := w.events.breakdown(w.node, w.node.content)
	var want := int(roundf(float(w.economy.battle_reward(int(w.node.content.get("strength", 0)), w.events._depth_of(w.node),
		w.events.difficulty)) * w.events.hooks.run_context().battle_reward_mult))
	t.eq(int(b["amount"]), want, "breakdown = original formula and rounding")
	t.eq(w.wallet.balance, 0, "breakdown touches no wallet")
	var loot := _fight_once(w)
	var rows := w.events.rows_at(w.node.id)
	t.eq(rows.size(), 1, "one fight booked")
	var row: Dictionary = rows[0]
	t.check(bool(row["won"]) and int(row["paid"]) == want and String(row["why"]) == "", "won: paid the expected amount")
	t.eq(w.wallet.balance, want, "wallet got it once")
	t.check(not loot.is_empty(), "loot still dropped")
	w.events._pay_battle_reward(w.node, w.node.content)
	t.check(w.wallet.balance == want and w.events.dups == 1, "repeated win notice: not paid again")


static func run_coins_off_keeps_loot(t: TestCase) -> void:
	var on := _world({}, true, 311)
	var off := _world({Q.KEY: false}, true, 311)
	var loot_on := _fight_once(on)
	var loot_off := _fight_once(off)
	t.eq(loot_off, loot_on, "coins off: same loot, same spots")
	t.eq(off.wallet.balance, 0, "coins off: nothing paid")
	var row: Dictionary = off.events.rows_at(off.node.id)[0]
	t.check(bool(row["won"]) and bool(row["booked"]) and String(row["why"]) == Q.W_OFF, "booked as stopped")
	t.check(int(row["expected"]) > 0, "expected amount still shown")
	off.events._pay_battle_reward(off.node, off.node.content)
	t.eq(off.wallet.balance, 0, "a later notice does not pay a stopped fight")


static func run_loss_zero_and_no_wallet(t: TestCase) -> void:
	var lost := _world({}, false)
	_fight_once(lost)
	var r1: Dictionary = lost.events.rows_at(lost.node.id)[0]
	t.check(not bool(r1["won"]) and String(r1["why"]) == Q.W_LOST and int(r1["paid"]) == 0, "lost: nothing owed")
	t.eq(lost.wallet.balance, 0, "lost: wallet unchanged")
	var zero := _world({}, true, 320)
	var free := zero.economy.duplicate() as EconomyRules
	free.reward_base = 0
	free.reward_per_strength = 0
	zero.events.economy = free
	_fight_once(zero)
	var r2: Dictionary = zero.events.rows_at(zero.node.id)[0]
	t.check(bool(r2["won"]) and int(r2["expected"]) == 0 and int(r2["paid"]) == 0 and String(r2["why"]) == "", "zero reward: booked as 0")
	var bare := _world({}, true, 330, false)
	var loot := _fight_once(bare)
	var r3: Dictionary = bare.events.rows_at(bare.node.id)[0]
	t.check(String(r3["why"]) == Q.W_WALLET and int(r3["paid"]) == 0, "no wallet: not paid, reason kept")
	t.check(not loot.is_empty(), "no wallet: loot still dropped")


static func run_same_point_twice(t: TestCase) -> void:
	var w := _world({}, true, 340)
	_fight_once(w)
	var first := w.wallet.balance
	var won := w.events._fight(w.node, &"battle", w.node.content)
	t.check(won, "second fight at the same point won")
	var rows := w.events.rows_at(w.node.id)
	t.eq(rows.size(), 2, "two fights booked separately")
	t.check(int(rows[1]["seq"]) == 2 and int(rows[1]["paid"]) == int(rows[1]["expected"]), "second fight paid its own")
	t.eq(w.wallet.balance, first + int(rows[1]["paid"]), "wallet = sum of the two")
	t.eq(w.events.paid_total(), w.wallet.balance, "ledger total = wallet")


static func run_event_coins_not_battle(t: TestCase) -> void:
	var w := _world({}, true, 350)
	w.wallet.earn(37, &"event")
	_fight_once(w)
	var row: Dictionary = w.events.rows_at(w.node.id)[0]
	t.eq(int(row["paid"]), int(row["expected"]), "event coins are not counted as battle coins")
	t.eq(w.wallet.balance, 37 + int(row["paid"]), "both arrive separately")


static func run_restore_no_resend(t: TestCase) -> void:
	var w := _world({}, true, 360)
	_fight_once(w)
	var bal := w.wallet.balance
	var saved: Dictionary = JSON.parse_string(JSON.stringify(w.events.coins_to_dict()))
	var w2 := _world({}, true, 360)
	w2.wallet.earn(bal, &"load")
	w2.events.coins_from_dict(saved)
	w2.events._pay_battle_reward(w2.node, w2.node.content)
	t.check(w2.wallet.balance == bal and w2.events.dups == 1, "after reload: repeated notice not paid again")
	t.eq(w2.events.rows_at(w2.node.id), w.events.rows_at(w.node.id), "ledger survives a round trip")


static func run_simulated_apart(t: TestCase) -> void:
	var w := _world({}, true, 370)
	var sim := w.events.breakdown(w.node, w.node.content)
	t.check(w.events.ledger.is_empty() and w.wallet.balance == 0, "simulated breakdown books nothing")
	_fight_once(w)
	var row: Dictionary = w.events.rows_at(w.node.id)[0]
	t.eq(int(row["expected"]), int(sim["amount"]), "real fight owes what the simulation showed")
	t.eq(int(row["paid"]), int(sim["amount"]), "real payment went through the original service")
