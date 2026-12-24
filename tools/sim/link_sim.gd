## LINK-01：接着走值不值。同一个机器人（[code]encumbrance_sim.gd[/code]）先把第一张图走到核心，再接着走第二张：
##   godot --headless --path . --script res://tools/sim/link_sim.gd -- <局数> [从第几局起] [规模]
## 每局一行：回营能带回多少、接着走最后带回多少（含先送回的）、两张图的等级。战斗都当打赢了，只看搜刮和钟
## 局数写 0：不走图，几套装备直接去打每张第二张图的首领。这几套本来打不过第一名首领，先把人调强到十四场以上赢得了（生命和伤害一起，
## 倍率记在 `k`），再用同一个倍率打第二名。后面写角色 id 只算那一个
extends "res://tools/sim/encumbrance_sim.gd"

var _went := {}
const FIGHTS := 20
const WHO := [&"marcus", &"brutus", &"andreus"]


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var from := int(args[1]) if args.size() > 1 else 0
	var scale := StringName(args[2]) if args.size() > 2 else &"small"
	c = TestSupport.load_content("free_mode", ["buffs", "events", "faiths", "recipes", "loadouts", "characters", "hunter_defs", "difficulties", "meta_rules"])
	var kit: LoadoutDef = c.loadouts.filter(func(l: LoadoutDef) -> bool: return l.id == &"standard")[0]
	if int(args[0]) == 0:
		_kits(kit, StringName(args[1]))
		quit()
		return
	for i in range(from, from + int(args[0])):
		rng.seed = 5000 + i
		print("LINK ", JSON.stringify(_trip(kit, WHO[i % WHO.size()], 1000 + i * 7919, scale)))
	quit()


func _trip(kit: LoadoutDef, who: StringName, seed_: int, scale: StringName) -> Dictionary:
	var f := FS.flow(c, "linksim%d" % OS.get_process_id(), 0.0)
	f.chapters = GameFlow.load_chapters()
	FS.pass_tutorials(f)
	f.meta.pace = {}     # 老存档：接着走这些早就露面了
	for x: ChapterDef in f.chapters:
		f.meta.grant_unlock(StringName("main:" + String(x.id)))
	var ch: CharacterDef = c.characters.filter(func(x: CharacterDef) -> bool: return x.id == who)[0]
	var out := {"who": String(who), "seed": seed_}
	var start := 0
	if f.begin(f.chapter_of(&"free_mode"), kit, seed_, [] as Array[int], ch, [], c.difficulties[0], scale) == null:
		return out
	f.run.ways_out = true
	start = _value(f.run.board)
	_walk(f)
	if f.screen != GameFlow.Screen.LINK:
		out["stop"] = "leg1 screen %d phase %d %s" % [f.screen, f.run.phase if f.run != null else -1, f.result.reason if f.result != null else &""]
		return out
	var r := f.run
	out["start"] = start
	out["home"] = _value(r.board)
	out["went1"] = _went
	out["lv1"] = LevelModule.of(r).level()
	out["cells"] = r.board.usable_cell_count()
	var spare := r.board.items().filter(func(x: ItemInstance) -> bool: return not x.def.tags.has(&"weapon") and not _is_def(x.def) and not x.def.is_bag)
	spare.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return _density(a.def) > _density(b.def))
	for it: ItemInstance in spare:
		if (r.cart as HomeBed).why_not(it) == "":
			InventoryService.transfer_auto(r.board, it.uid, r.cart.bed)
	out["sent"] = _value(r.cart.bed)
	var ways := f.link_targets()
	@warning_ignore("integer_division")
	var to: ChapterDef = ways[(seed_ - 1000) / 7919 % ways.size()]     # 六张轮着来
	out["to"] = String(to.id)
	var why := f.take_link(to)
	if why != "":
		out["stop"] = why
		return out
	_walk(f)
	r = f.run
	out["went2"] = _went
	out["lv2"] = LevelModule.of(r).level() if r != null else -1
	out["end"] = String(f.result.reason) if f.result != null else "screen %d" % f.screen
	out["total"] = int(out["sent"]) + (_value(r.board) if f.result != null and f.result.is_extracted() else 0)
	FS.cleanup("linksim%d" % OS.get_process_id())
	return out


## 走完第一张图大致的几身：三四件蓝紫、一两件防具，升到六级
const KITS := {
	"盾剑甲": [&"broadsword", &"scimitar", &"round_shield", &"leather_armor", &"salve", &"salve"],
	"大斧板甲": [&"executioner_axe", &"plate_cuirass", &"salve", &"salve"],
	"快刀毒": [&"quenched_dagger", &"quenched_dagger", &"scimitar", &"poison_vial", &"poison_vial", &"leather_armor", &"salve"],
	"战锤盾": [&"warhammer", &"warhammer", &"round_shield", &"leather_armor", &"salve"],
	"法杖": [&"magic_staff", &"magic_staff", &"round_shield", &"leather_armor", &"salve"],
}


func _kits(kit: LoadoutDef, only: StringName) -> void:
	for name: String in KITS:
		for who: StringName in [only]:
			var f := FS.flow(c, "linksim%d" % OS.get_process_id(), 0.0)
			f.chapters = GameFlow.load_chapters()
			FS.pass_tutorials(f)
			for x: ChapterDef in f.chapters:
				f.meta.grant_unlock(StringName("main:" + String(x.id)))
			var ch: CharacterDef = c.characters.filter(func(x: CharacterDef) -> bool: return x.id == who)[0]
			var r := f.begin(f.chapter_of(&"free_mode"), kit, 77, [] as Array[int], ch, [], c.difficulties[0], &"small")
			r.ways_out = true
			f.pick_spawn(r.map.entry_ids[0])
			_calm(f)
			r.board.clear()
			for at in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]:
				r.board.place(ItemInstance.create(f.items.get_def(&"bag_leather")), at, 0)
			var missing := []
			for id: StringName in KITS[name]:
				if f.items.get_def(id) == null or not r.board.try_add(ItemInstance.create(f.items.get_def(id)), true):
					missing.append(String(id))
			LevelModule.of(r).gain(LevelModule.of(r).rules().total_for(6), &"battle")
			_calm(f)
			var out := {"kit": name, "who": String(who), "missing": missing}
			for k: float in [1.0, 1.15, 1.3, 1.5, 1.7, 2.0, 2.3, 2.7, 3.2]:
				out["k"] = k
				out["boss1"] = _boss(r, k)
				if out["boss1"] >= 14:
					break
			r.boss_cleared = true
			f._flush()
			for to in f.link_targets():
				var next: RunState = LinkedTrip.carry(f.run, f._next_map(to), LinkedTrip.record(f.run, [] as Array[ItemInstance]), [])
				f.scaling_restore(next)
				out[String(to.id)] = _boss(next, out["k"])
			print("LINK ", JSON.stringify(out))


func _value(from: ItemContainer) -> int:
	var sum := 0
	for it: ItemInstance in from.items():
		sum += ItemValue.of(it.def)
	return sum


## 从出生点走到打完核心：先搜近的，钟剩得只够走到核心就过去
func _walk(f: GameFlow) -> void:
	var r := f.run
	if r.travel.current_id < 0:
		f.pick_spawn(r.map.entry_ids[rng.randi_range(0, r.map.entry_ids.size() - 1)])
	_calm(f)
	var visited := {}
	_went = {"nodes": r.map.node_ids().size(), "clock": CountdownModule.of(r).left()}
	for guard in 300:
		if f.run == null or r.is_over() or f.screen in [GameFlow.Screen.LINK, GameFlow.Screen.RESULT]:
			return
		visited[r.travel.current_id] = true
		_went["visited"] = visited.size()
		_went["steps"] = guard
		_went["board"] = _value(r.board)
		var core := _core(r)
		var dist := _steps_to(r.map, core.id)
		var left := CountdownModule.of(r).left()
		var to := _nearest_target(r, visited)
		if to < 0 or left <= int(dist.get(r.travel.current_id, 99)) * maxi(1, r.travel.action_cost_mult) + 6:
			to = core.id
		var way := _steps_to(r.map, to)
		var best := -1
		for nb in r.travel.available_moves():
			if way.has(nb) and (best < 0 or _cost(r, nb, way) < _cost(r, best, way)):
				best = nb
		if best < 0 or not f.step_to(best):
			return
		_calm(f)


func _calm(f: GameFlow) -> void:
	for guard in 80:
		if f.run == null or f.run.is_over() or f.screen == GameFlow.Screen.LINK:
			return
		var lv := LevelModule.of(f.run)
		if lv != null and lv.pending() > 0 and lv.pick(0) != &"":
			continue
		if f.screen == GameFlow.Screen.TROPHY:     # 首领的大件不拖
			f.leave_trophy()
			continue
		if not GameFlow.is_overlay(f.screen):
			return
		_settle_one(f)


func _core(r: RunState) -> MapNode:
	for id in r.map.node_ids():
		if r.map.get_node(id).type == &"core":
			return r.map.get_node(id)
	return null


## 现在这身打这张图的首领，[constant FIGHTS] 场赢几场
func _boss(r: RunState, k := 1.0) -> int:
	var n := _core(r)
	var wins := 0
	var me := r.compile_player(true)
	me.max_hp = roundi(me.max_hp * k)
	for i in FIGHTS:
		var foe := EnemyKit.spec_of(r.hooks.enemy_content(n.content), r.enemies, r.pool, r.items)
		foe.max_hp = roundi(foe.max_hp / k)
		r.hooks.prepare_foe(foe)
		var fight := RandomNumberGenerator.new()
		fight.seed = 100 + i
		wins += 1 if BattleSim.run(me, foe, fight, r.events.rules.battle_time_limit, r.events.rules.overtime).winner == 0 else 0
	return wins
