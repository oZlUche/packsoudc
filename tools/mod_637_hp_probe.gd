## MOD-637 界面层 / 真实开局这一半：game.tscn 开局，放食物、真吃、真走步、给牌（【直接置位】）、取敌人。测试与表格工具共用。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_637"
const SEED := 9
const PRESET := "preset_offense"


static func open(root: Window) -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	Support.pass_tutorials(flow)
	GameDirector.fades_allowed = false
	if flow.settings != null:
		flow.settings.ui_fades = false
		flow.settings.leave_ground_warn = false
	flow.next_run_seed = SEED
	flow.new_run()
	var setup = game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	var sets: Array = setup._preset_list()
	for k in sets.size():
		if String((sets[k] as LoadoutDef).id) == PRESET:
			setup.choose_preset(k)
	Support.depart(setup)
	var run := flow.run
	if run != null:
		var map = game.base()
		if run.phase == RunState.Phase.PICK_SPAWN:
			map.pick_spawn(run.map.entry_ids[0])
		Support.skip_opening_pick(map, run)
		run.set_module_enabled(&"hunters", false)
	return [game, flow]


static func close(game) -> void:
	if game != null and is_instance_valid(game):
		game.get_parent().remove_child(game)
		game.free()
	Support.cleanup(PREFIX)


## 【构造】把一件食物放进背包，再真吃（FoodModule.eat）
static func eat(run: RunState, id: StringName) -> Dictionary:
	var inst := ItemInstance.create(run.items.get_def(id))
	if not run.board.try_add(inst, true):
		return {}
	return FoodModule.of(run).eat(inst)


## 【直接置位】拿一张通用牌（和选到它记的一样：taken +1）
static func give_card(run: RunState, cid: StringName) -> void:
	var lv := LevelModule.of(run)
	lv.taken[String(cid)] = int(lv.taken.get(String(cid), 0)) + 1
	lv.level_changed.emit()


## 真走一步（不进战斗点、撤离点），挂起的事件屏照常关掉
static func step(run: RunState) -> bool:
	for id in run.travel.available_moves():
		var nd := run.map.get_node(id)
		var ty := NodeEvents.effective_type(nd)
		if nd.is_visited() or ty in [&"extract", &"battle", &"elite", &"core"]:
			continue
		return run.step_to(id)
	return false


## 地图上第一个战斗点的敌人
static func foe(run: RunState) -> CombatantSpec:
	var ids: Array = run.map.nodes.keys()
	ids.sort()
	for id in ids:
		var n: MapNode = run.map.get_node(int(id))
		if n != null and NodeEvents.effective_type(n) == &"battle" and not n.content.is_empty():
			return EnemyKit.spec_of(n.content, run.events.enemies, run.events.pool, run.events.items)
	return null
