## 猎手普查（HUNTER-EVEN-01）：几步追上、追上以前几步看得见、甩不甩得掉、打得赢几成、打赢拿多少。只出表，不改数。
##
##     godot --headless --path . --script res://tools/sim/hunter_even.gd -- move <图> [局数=30] [看得见的距离]
##     godot --headless --path . --script res://tools/sim/hunter_even.gd -- fight <猎手,猎手…> [每套打几场=2] [四档生命各乘几，如 1.3,1.3,1.2,1]
##     godot --headless --path . --script res://tools/sim/hunter_even.gd -- loot [局数=30] [掉落率倍数] [0 = 猎手不背箱子]
extends CliTool

const Kits := preload("res://tools/sim/boss_kits.gd")
## 流派木桩里只用这六路（同一路的加件变体不重复算）
const ROADS: Array[String] = ["burst", "rapid", "bleed", "shield", "armor", "blade"]
## 每一段拿中间那一步算猎手的生命
const MIDDLE: Array[int] = [2, 7, 15, 25]
## 要看背包才知道的本事，按平常带的量算：材料几件、开战几层【寒冷】
const MATERIALS := 5
const COLD := 4
## 单件最多按这么多算：偶尔一件传说会盖过整张表
const CAP := 2000
const LOCAL := {"spring_tender": "clockwork_hourglass", "sled_hound": "frozen_ford", "wreck_salvor": "stranded_hulk", "rope_cutter": "thunder_ridge",
	"body_hauler": "sunken_mine", "snare_setter": "tangled_wood"}

var c: TestSupport.Content
var diff: DifficultyDef
var defs: Dictionary
var pool: EnemyPool
var with_chest := true
var boost: Array[float] = [1.0, 1.0, 1.0, 1.0]


func run() -> void:
	var args := OS.get_cmdline_user_args()
	c = TestSupport.load_content("free_mode", ["carry"])
	diff = ContentPaths.load_asset("difficulties", "ascension_3")
	defs = HunterSystem.load_all()
	pool = c.enemies.pool(&"hunters")
	match args[0]:
		"move":
			_move(args[1], int(args[2]) if args.size() > 2 else 30, float(args[3]) if args.size() > 3 else -1.0)
		"fight":
			for i in (args[3].split(",").size() if args.size() > 3 else 0):
				boost[i] = float(args[3].split(",")[i])
			_fight(args[1].split(","), int(args[2]) if args.size() > 2 else 2)
		"loot":
			if args.size() > 2:
				(defs[&"hunter_1"] as HunterDef).drop_mult = float(args[2])
			with_chest = args.size() <= 3 or args[3] != "0"
			_loot(int(args[1]) if args.size() > 1 else 30)
	finish(0)


#region 走
## 三种走法：不管 = 只顾去最近的没去过的点；顺路躲 = 看得见他，就不走到他旁边；一直躲 = 看得见他就只管离他远
func _move(map: String, runs: int, near: float) -> void:
	if near >= 0.0:
		for id in defs:
			(defs[id] as HunterDef).near_range = near
	for careful in 3:
		var n := 0
		var caught := 0
		var steps: Array[int] = []
		var warned := 0
		var again := 0
		var met := 0
		for i in runs * 2:
			if n >= runs:
				break
			var r := _walk(map, 1000 + i * 7919, careful)
			if r.is_empty():
				continue
			n += 1
			met += (r["met"] as Array).size()
			again += int(r["again"])
			warned += int(r["warned"])
			if not (r["met"] as Array).is_empty():
				caught += 1
				steps.append(int(r["met"][0]))
		steps.sort()
		@warning_ignore("integer_division")
		print("| %s | %s | %d | %d%% | %s | %.0f%% | %.0f%% |" % [map, ["不管", "顺路躲", "一直躲"][careful], n, roundi(100.0 * caught / maxi(1, n)),
			str(steps[steps.size() / 2]) if not steps.is_empty() else "—", 100.0 * warned / maxi(1, met), 100.0 * (met - again) / maxi(1, met)])


func _walk(map: String, p_seed: int, careful: int) -> Dictionary:
	var rs := _run_on(map, p_seed)
	if rs == null or rs.hunters == null:
		return {}
	var sys := rs.hunters
	var visited := {rs.travel.current_id: true}
	var cd := CountdownModule.of(rs)
	var left := cd.left() if cd != null and cd.has_countdown() else 40
	var met: Array[int] = []
	var seen := -1
	var warned := 0
	var again := 0
	var step := 0
	while left > 0:
		var next := _next(rs, visited, careful)
		if next < 0:
			break
		step += 1
		var cost := 1 if visited.has(next) or rs.map.get_node(next).type != &"search" else 2     # 头一回到搜索点，搜一次
		rs.travel.current_id = next
		rs.travel.clock.total += cost
		left -= cost
		visited[next] = true
		sys.on_player_step()
		if sys.hunters.any(func(h: Hunter) -> bool: return h.is_errand()):
			rs.dispose()
			return {}     # 不追人的那两位不在这张表里
		var uid := int(rs.events.pending.get("hunter", -1))
		if uid >= 0:
			if seen >= 0 and step - seen >= 2:
				warned += 1
			if not met.is_empty() and step - met[-1] <= 4:
				again += 1
			met.append(step)
			var h := sys.by_uid(uid)
			h.cooldown = maxi(0, sys.def_of(h).flee_cooldown)     # 按逃掉算
			rs.events.pending.clear()
			seen = -1
		elif sys.visible_hunters().is_empty():
			seen = -1
		elif seen < 0:
			seen = step
	rs.dispose()
	return {"met": met, "warned": warned, "again": again}


func _next(rs: RunState, visited: Dictionary, careful: int) -> int:
	var here := MapNavigator.distance_map(rs.map, rs.travel.current_id)
	var target := -1
	for id: int in here:
		if not visited.has(id) and rs.map.get_node(id).type != &"extract" and (target < 0 or here[id] < here[target] or (here[id] == here[target] and id < target)):
			target = id
	if target < 0:
		return -1
	var way := MapNavigator.distance_map(rs.map, target)
	var foes: Array[Hunter] = []
	if careful > 0:
		foes = rs.hunters.visible_hunters()
	var best := -1
	var best_score := -INF
	for m in rs.travel.available_moves():
		var score := -float(way.get(m, 99))
		for h in foes:
			score += minf(rs.hunters.metric.distance(h.node_id, m), 4.0 if careful == 2 else 2.0) * 100.0
		if score > best_score:
			best_score = score
			best = m
	return best


func _run_on(map: String, p_seed: int) -> RunState:
	var chapter := ContentPaths.load_asset("chapters", map) as ChapterDef
	var rs := RunState.start(chapter, p_seed, c.items, c.enemies, null, [] as Array[StringName], {}, [] as Array[StringName], null, [], diff, defs)
	if rs != null and not rs.map.entry_ids.is_empty():
		rs.pick_spawn(rs.map.entry_ids[0])
	return rs
#endregion


#region 打
func _fight(who: PackedStringArray, each: int) -> void:
	var mech: HunterMechanic = null
	for m in diff.mechanics:
		if m is HunterMechanic:
			mech = m
	var dummies := DummyBuilder.load_file(ArchetypeBuilder.DEFAULT_PATH)
	var sim := Kits.new()
	for id in who:
		var cells: Array[String] = []
		var sum := 0.0
		for k in 4:
			var players: Array = []
			for key: String in dummies:
				if key.get_slice("/", 0) in ROADS and int(key.get_slice("/", 1)) == k:
					players.append([DummyBuilder.compile(dummies[key], c.items), CalibrationRecorder.board_of(dummies[key], c.items)])
			var got := _rate(id, k, mech.hp_for_steps(MIDDLE[k]), players, each)
			sum += got[0]
			cells.append("%d%%" % roundi(got[0] * 100))
		var kits: Array = []
		var body := CombatantBaseline.new()
		body.base_stats = Kits.BODY
		for kit: String in Kits.KITS:
			var board: GridInventory = sim._lay(c, Kits.KITS[kit], null)
			if board != null:
				kits.append([BattleCompiler.compile(board, CompileInput.of(body)), board])
		var late := _rate(id, 3, mech.hp_for_steps(MIDDLE[3]), kits, each + 1)
		print("| %s | %s | %d%% | %d%% | %.0f |" % [Names.of(c.enemies.enemy(StringName(id))), " | ".join(cells), roundi(sum * 25), roundi(late[0] * 100), late[1]])
	sim.free()


func _rate(id: String, k: int, hp: float, players: Array, each: int) -> Array:
	var won := 0
	var time := 0.0
	var n := 0
	for p in players.size():
		for i in each:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("%d:%d:%d" % [k, p, i])
			var tier := pool.clamp_strength((defs[&"hunter_1"] as HunterDef).strength_for_bracket(k))
			var content: Dictionary = EnemyPlacer.build_content(c.enemies.enemy(StringName(id)), pool, c.items, tier, rng)["content"]
			var own := 1.0
			for e: EnemyPoolEntry in pool.entries:
				if String(e.enemy) == id:
					own = e.hunter_hp
			EnemyKit.stamp_hp(content, hp * boost[k] * own)
			var foe := EnemyKit.spec_of(content, c.enemies, pool, c.items)
			var me: CombatantSpec = players[p][0]
			_prepare(foe, players[p][1], me)
			var r := BattleSim.run(me, foe, rng)
			won += int(r.winner == 0)
			time += r.duration_sec()
			n += 1
	return [float(won) / n, time / n]


## 看背包的那几样本事（[FoePrepare] 要一整局，这里只照同一套数填）
func _prepare(foe: CombatantSpec, board: GridInventory, me: CombatantSpec) -> void:
	match foe.trick:
		&"cold_bite":
			foe.trick_value = COLD
		&"cargo_weight":
			foe.trick_value = CargoWeight.percent_of(MATERIALS)
		&"hollow_pack":
			foe.trick_value = HollowPack.bonus_of(board.free_cell_count())
		&"loop_snare":
			var uid := FoePrepare.strongest_uid(board, me)
			foe.trick_uids.assign([uid] if uid > 0 else [])
		&"rope_cut":
			foe.trick_uids = FoePrepare.bottom_uids(board, me)
#endregion


#region 拿
## 同一档的精英和猎手，打赢一场各值多少（东西 + 钱）
func _loot(runs: int) -> void:
	var elite := {}
	var hunter := {}
	for map: String in ["free_mode"] + LOCAL.values():
		for i in runs:
			var rs := _run_on(map, 3000 + i * 104729)
			if rs == null or rs.hunters == null:
				continue
			for id in rs.map.node_ids():
				var node := rs.map.get_node(id)
				if node.type != &"elite" or not EnemyKit.has_enemy(node.content):
					continue
				var tier := int(node.content.get("strength", 0))
				var ctx := rs.events._loot_ctx()
				var got := rs.events.won_rolled(node, &"elite", node.content, ctx)
				var extra: Array = []
				if rs.events._gets_elite_chest(node, &"elite", ctx):
					extra = [DropResolver.rarity_guarantee(DropResolver.elite_rarity_of(rs.events.drop_rule, ctx), rs.events.drop_rule, c.items,
						DropResolver.carried_ids(node.content), rs.events._rng_for(node, "elite_chest")), rs.events.bounty_drop(node, &"elite")]
					extra.append_array(_in_chest(rs, node, "elite:%d" % id))
				_add(elite, tier, _worth(rs, node, node.content, got, extra))
			var at := rs.map.get_node(rs.map.node_ids()[i % rs.map.node_ids().size()])
			for e: String in _everyone(map):
				for tier in 4:
					var rng := RandomNumberGenerator.new()
					rng.seed = hash("%s:%s:%d:%d" % [map, e, tier, i])
					var content: Dictionary = EnemyPlacer.build_content(c.enemies.enemy(StringName(e)), pool, c.items, tier, rng)["content"]
					var ctx := rs.events._loot_ctx()
					ctx.drop_mult *= (defs[&"hunter_1"] as HunterDef).drop_mult
					var extra: Array = [ErrandHunter.WOOL, ErrandHunter.WOOL, ErrandHunter.WOOL] if e == "toll_shepherd" else []
					var r := rs.events.foe_chest_rarity(tier, ctx) if e != "grave_tender" and with_chest else -1
					if r >= 0:
						extra.append(DropResolver.rarity_guarantee(r, rs.events.drop_rule, c.items, DropResolver.carried_ids(content), rng))
						extra.append_array(_in_chest(rs, at, "%s:%d" % [e, tier]))
					if not hunter.has(e):
						hunter[e] = {}
					_add(hunter[e], tier, _worth(rs, at, content, rs.events.won_rolled(at, HunterSystem.TYPE, content, ctx), extra))
			rs.dispose()
	print("| 精英 | %s |" % " | ".join(range(4).map(func(t: int) -> String: return "%.0f（%d 名）" % [_mean(elite, t), (elite.get(t, []) as Array).size()])))
	for e: String in hunter:
		print("| %s | %s |" % [Names.of(c.enemies.enemy(StringName(e))), " | ".join(range(4).map(func(t: int) -> String:
			return "%.0f（×%.2f）" % [_mean(hunter[e], t), _mean(hunter[e], t) / maxf(1.0, _mean(elite, t))]))])


## 精英、猎手的箱子里随机的那一两件
func _in_chest(rs: RunState, node: MapNode, tag: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s" % [rs.run_seed, tag])
	var cr := rs.events.chest_rules()
	var n := rng.randi_range(cr.elite_random_items.x, cr.elite_random_items.y)
	return SearchSession.draw_items(rs.events._chest_search_rules(n, cr.elite_include_treasure), c.items, rs.events._loot_depth(node), node.danger, rng, -1, [] as Array[int], node.produce)


func _everyone(map: String) -> Array:
	if map != "free_mode":
		return [LOCAL.find_key(map)]
	var out: Array = pool.entries.map(func(e: EnemyPoolEntry) -> String: return String(e.enemy))
	return out + ErrandHunter.WHO.map(func(id: StringName) -> String: return String(id))


func _worth(rs: RunState, node: MapNode, content: Dictionary, rolled: Dictionary, extra: Array) -> float:
	var sum := float(rs.economy.battle_reward(int(content.get("strength", 0)), rs.events._depth_of(node), rs.events.difficulty))
	for id: Variant in Array(rolled["dropped"]) + Array(rolled["treasure"]) + extra:
		var def := c.items.get_def(StringName(id)) if StringName(id) != &"" else null
		if def != null:
			sum += mini(ItemValue.of(def), CAP)
	return sum


func _add(into: Dictionary, tier: int, v: float) -> void:
	if not into.has(tier):
		into[tier] = []
	into[tier].append(v)


func _mean(from: Dictionary, tier: int) -> float:
	var all: Array = from.get(tier, [])
	return all.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxi(1, all.size())
#endregion
