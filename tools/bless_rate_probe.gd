## 赐福道具出现率探针（2026-12-05，作者问「自然之神每两个节点就赐福一次是不是太高」）：
## 自由模式图、标准开局，奉某位神，随机走（先走没去过的点），每个搜索点最多搜 3 次、战利品全拿；
## 分来源记：包内每步转化（convert_chance）、战利品替代（drop_rule.bless_chance_active）、搜索替代（search.bless_chance_active）。
##
##     godot --headless --path . --script res://tools/bless_rate_probe.gd -- [神=nature] [局数=40] [每局最多步数=24] [转化概率覆盖=-1] [替代概率覆盖=-1]
##
## 只打印，不改数
extends CliTool

const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")

var stats := {"steps": 0, "convert": 0, "loot": 0, "search": 0, "loot_items": 0, "loot_elig": 0, "search_items": 0, "search_elig": 0,
	"board_elig_sum": 0, "runs": 0, "nodes_with_any": 0}
var _god: StringName = &"nature"


func run() -> void:
	var a: Array[String] = split_args(OS.get_cmdline_user_args())["pos"]
	_god = StringName(a[0]) if a.size() > 0 else &"nature"
	var runs := int(a[1]) if a.size() > 1 else 40
	var max_steps := int(a[2]) if a.size() > 2 else 24
	var conv := float(a[3]) if a.size() > 3 else -1.0
	var subst := float(a[4]) if a.size() > 4 else -1.0
	var c = TestSupport.load_content("free_mode", ["buffs", "events", "faiths", "recipes", "loadouts", "characters", "hunter_defs", "difficulties"])
	if conv >= 0.0:
		var fd := (c.faiths[_god] as FaithDef).duplicate() as FaithDef
		fd.convert_chance = conv
		c.faiths[_god] = fd
	var kit: LoadoutDef = NodeScreens._kit(c)
	for i in runs:
		_one(c, kit, 1000 + i, max_steps, subst)
	var s := stats
	var steps := maxf(1.0, float(s["steps"]))
	print("god=%s runs=%d steps=%d (avg %.1f/run)" % [_god, s["runs"], s["steps"], steps / maxf(1.0, s["runs"])])
	print("avg eligible items on board per step: %.2f" % (float(s["board_elig_sum"]) / steps))
	print("per node: convert %.3f  loot %.3f  search %.3f  total %.3f" % [s["convert"] / steps, s["loot"] / steps, s["search"] / steps,
			(s["convert"] + s["loot"] + s["search"]) / steps])
	print("nodes with >=1 blessing: %.1f%%" % (100.0 * s["nodes_with_any"] / steps))
	print("loot: %d items, %d eligible, %d blessed;  search: %d items, %d eligible, %d blessed" % [s["loot_items"], s["loot_elig"], s["loot"],
			s["search_items"], s["search_elig"], s["search"]])
	finish(0)


func _elig(def: ItemDef, db: ItemDatabase) -> bool:
	return def != null and Blessings.variant_of(db, def.id, _god) != null


func _is_mine(def: ItemDef) -> bool:
	return def != null and def.is_blessed() and def.faith_tag() == StringName("faith:%s" % _god)


func _one(c, kit: LoadoutDef, seed_: int, max_steps: int, subst: float) -> void:
	var f: GameFlow = Support.flow(c, "blessprobe")
	Support.pass_tutorials(f)
	var run := f.begin(c.chapter, kit, seed_)
	if run == null:
		return
	if subst >= 0.0:
		run.events.drop_rule = run.events.drop_rule.duplicate()
		run.events.drop_rule.bless_chance_active = subst
		run.events.rules = run.events.rules.duplicate(true)
		run.events.rules.search.bless_chance_active = subst
	f.pick_spawn(run.map.entry_ids[0])
	run.choose_starting_faith(_god)
	Support.skip_opening_pick(null, run)
	stats["runs"] += 1
	var db := run.items
	var here := {"n": 0}
	AltarModule.of(run).item_blessed.connect(func(_i, _f): stats["convert"] += 1; here["n"] += 1)
	run.events.loot_ready.connect(func(_n, corpse: GridInventory):
		for inst in corpse.items():
			var d := (inst as ItemInstance).def
			stats["loot_items"] += 1
			if _is_mine(d):
				stats["loot"] += 1
				stats["loot_elig"] += 1
				here["n"] += 1
			elif _elig(d, db):
				stats["loot_elig"] += 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for step in max_steps:
		if run.is_over() or f.run != run:
			break
		var moves := run.travel.available_moves()
		if moves.is_empty():
			break
		var fresh := moves.filter(func(m): return not run.map.get_node(m).is_visited())
		var pool := fresh if not fresh.is_empty() else moves
		var elig := 0
		for inst in run.board.items():
			if _elig((inst as ItemInstance).def, db):
				elig += 1
		stats["board_elig_sum"] += elig
		here["n"] = 0
		here["searches"] = 0
		if not f.step_to(pool[rng.randi_range(0, pool.size() - 1)]):
			break
		stats["steps"] += 1
		var g := 0
		while f.run == run and GameFlow.is_overlay(f.screen) and g < 30:
			g += 1
			if f.screen == GameFlow.Screen.SEARCH and run.events.current_search != null:
				var ses: SearchSession = run.events.current_search
				while ses.can_search() and int(here.get("searches", 0)) < 3:
					here["searches"] = int(here.get("searches", 0)) + 1
					var r := ses.search()
					for id in r.get("found", []):
						var d := db.get_def(id)
						stats["search_items"] += 1
						if _is_mine(d):
							stats["search"] += 1
							stats["search_elig"] += 1
							here["n"] += 1
						elif _elig(d, db):
							stats["search_elig"] += 1
					if not (r.get("encounter", {}) as Dictionary).is_empty():
						break
				if ses.active:
					ses.leave()
				continue
			if f.screen == GameFlow.Screen.EVENT and run.events.pending_event() != null:
				# 撤离点的第 0 项是撤离：走满步数前不撤，选最后一项；搜过 3 次的搜索点也选最后一项（离开）
				var ev = run.events.pending_event()
				var n_opts := 1
				if ev != null and ev.get("options") != null:
					n_opts = maxi(1, (ev.get("options") as Array).size())
				var t := run.current_node().type
				var leave := t == &"extract" or int(here.get("searches", 0)) >= 3
				f.choose_event(n_opts - 1 if leave else 0)
				continue
			Support.settle_one(f)
		if here["n"] > 0:
			stats["nodes_with_any"] += 1
