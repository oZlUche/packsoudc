## EXTRACT-01 设计稿「先验证什么」里能直接算的两条（不跑整局）：
##   1. 点烟以后猎手追上来的机会：废墟真实猎手配置，先原地走 10 / 25 点让猎手入场，再在离首领两步以外的随机点点烟
##   2. 满包搭车丢掉几成价值：16 ～ 36 格塞满随机道具，按每格价值从高到低装进 4×4
##
##     godot --headless --path . --script res://tools/extract_01_check.gd -- --runs=200
extends CliTool

const CS := preload("res://tests/run/test_character_skills.gd")


func run() -> void:
	var runs := maxi(1, int((split_args(OS.get_cmdline_user_args())["opts"] as Dictionary).get("runs", 100)))
	var c := TestSupport.load_content("free_mode", ["characters", "hunter_defs", "difficulties", "buffs"])
	for d: DifficultyDef in c.difficulties:
		if not d.mechanics.any(func(m: Resource) -> bool: return m is HunterMechanic) or not String(d.id) in ["ascension_3", "ascension_6", "ascension_9", "ascension_12"]:
			continue
		for turns: int in [10, 25]:
			var met := 0
			var tried := 0
			var count := 0
			for i in runs:
				var r := _start(c, i + 1, d)
				var rng := RandomNumberGenerator.new()
				rng.seed = i + 1
				if r.hunters != null:
					_walk(r, turns)
					if not r.hunters.hunters.is_empty():
						tried += 1
						count += r.hunters.hunters.size()
						met += int(_smoke(r, rng))
				r.dispose()
			print("难度 %s，走了 %d 点：场上平均 %.1f 名猎手，点烟后被追上 %d / %d（%.0f%%）" % [
				d.id, turns, float(count) / maxi(1, tried), met, tried, 100.0 * met / maxi(1, tried)])
	var pool := _start(c, 1, null)
	print("开局背包 %d 格" % MineCart.unpack(pool.board).reduce(func(n: int, it: ItemInstance) -> int:
		return n + (it.def.cell_count() if it.def.is_bag else 0), 0))
	for size: Vector2i in [Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4), Vector2i(6, 5), Vector2i(6, 6)]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var sum := 0.0
		for i in runs:
			sum += _wagon(pool, rng, size)
		print("满包 %d 格搭车：平均丢掉价值 %.0f%%" % [size.x * size.y, 100.0 * sum / runs])
	pool.dispose()
	finish(0)


func _start(c: Variant, seed_: int, diff: DifficultyDef) -> RunState:
	var r := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName],
		CS._character(c, &"marcus"), [], diff, c.hunter_defs)
	r.pick_spawn(r.map.entry_ids[0])
	return r


func _walk(r: RunState, turns: int) -> void:
	for n in turns:
		r.events.pending = {}
		r.travel.clock.spend(1)
		r.hunters.on_player_step()
	r.events.pending = {}


func _smoke(r: RunState, rng: RandomNumberGenerator) -> bool:
	var spots: Array[int] = []
	for id in r.map.node_ids():
		if not (NodeEvents.effective_type(r.map.get_node(id)) in [&"core", &"extract"]) and not SignalSmoke.near_core(r, id):
			spots.append(id)
	r.travel.current_id = spots[rng.randi_range(0, spots.size() - 1)]
	r.map.get_node(r.travel.current_id).state = MapNode.State.VISITED
	r.smoke = {"node": r.travel.current_id, "left": SignalSmoke.WAIT}
	SignalSmoke.wait(r)
	return not r.events.pending.is_empty()


func _wagon(r: RunState, rng: RandomNumberGenerator, size: Vector2i) -> float:
	var pack := GridInventory.new(size, 0, false)
	var ids := r.items.ids()
	for n in 400:
		var def := r.items.get_def(ids[rng.randi_range(0, ids.size() - 1)])
		if not def.is_bag and rng.randf() < [1.0, 0.6, 0.3, 0.1, 0.02][clampi(def.rarity, 0, 4)]:
			pack.try_add(ItemInstance.create(def))
	var all: Array[ItemInstance] = []
	all.assign(pack.items())
	all.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return float(ItemValue.of(a.def)) / a.def.cell_count() > float(ItemValue.of(b.def)) / b.def.cell_count())
	var total := RoadWagon.worth(all)
	var bed := GridInventory.new(WagonBed.SIZE, 0, false)
	var kept := 0
	for it in all:
		if bed.try_add(ItemInstance.create(it.def)):
			kept += ItemValue.of_instance(it)
	return 1.0 - float(kept) / maxi(1, total)
