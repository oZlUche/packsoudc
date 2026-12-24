## BENCH-01 试阵台（docs/plans/2026-12-23-camp-facilities.md 第二节，魔法师协会 50 声望）：
## 仓库里自己的东西摆成 A、B 两套，对同一个打赢过的敌人各打一场。
##
## 每一场都在**一份局外的副本**里走正式的开局和开战（[method GameFlow.begin] → [method GameFlow.step_to] → [method GameFlow.start_battle]），
## 打完整份丢掉：弹药、药品、仓库、胜场、图鉴、委托、成就都记在副本上，真的那份一个字不动
## （手头有「照着样子来」那张纸条时，赢了会记下用的是哪几件，[method JointNotes.record_sample]）。
extends RefCounted

const Self := preload("res://core/run/array_bench.gd")
const FACTION := &"society"
const EFFECT := &"array_bench"
## 敌人按第几档配装
const STRENGTH := 1
## 两套用同一个种子
const SEED := 20261223
const CHAPTER := &"free_mode"
const SIDES := 2
const TOP := 3
const TMP := "user://array_bench"
const SPAWN := 1
const TARGET := 2
const EXIT := 3
## 刻印试样借来的那件在两套里的编号
const SAMPLE_UID := 1 << 29

var flow: GameFlow = null
var character: CharacterDef = null
var foe: StringName = &""
## 两套各自的棋盘，和这一套还剩下的东西（都是仓库、包架的副本，uid 和原件一样）
var boards: Array[GridInventory] = [null, null]
var stocks: Array[Warehouse] = [null, null]
## 两套上一场的结果（[method fight] 的返回；空 = 还没打）
var results: Array[Dictionary] = [{}, {}]
## JOINT-05 刻印试样（[ImprintSample]）：借的哪一件蓝装（空 = 没借），两套各带哪位神的赐福（空 = 这一套不带）
var sample: StringName = &""
var gods: Array[StringName] = [&"", &""]


#region 开没开、能打谁
static func open_in(meta: MetaState) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), EFFECT)


## 打赢过的敌人，弱的在前。胜场从陈列室那时候才开始数，更早的从核心首领记录、野兽记录和碰面记录里认
static func foes(meta: MetaState, enemies: EnemyDatabase) -> Array[EnemyDef]:
	var ids := {}
	if meta == null or enemies == null:
		return []
	for id in meta.gallery.wins:
		if int(meta.gallery.wins[id]) > 0:
			ids[String(id)] = true
	for at in meta.core_kills:
		for id in meta.core_kills[at]:
			ids[String(id)] = true
	for id in TamerTame.beaten(meta, enemies):
		ids[id] = true
	for id in meta.bark_memory:
		if not bool((meta.bark_memory[id] as Dictionary).get("won", true)):
			ids[String(id)] = true
	var out: Array[EnemyDef] = []
	for id in ids:
		var def := enemies.enemy(StringName(id))
		if def != null:
			out.append(def)
	out.sort_custom(func(a: EnemyDef, b: EnemyDef) -> bool:
		return a.strength < b.strength or (a.strength == b.strength and String(a.id) < String(b.id)))
	return out
#endregion


#region 摆
static func open(p_flow: GameFlow, p_character: CharacterDef) -> Self:
	var out := new()
	out.flow = p_flow
	out.choose_character(p_character)
	return out


## 换角色：棋盘大小变了，两套都从头摆
func choose_character(ch: CharacterDef) -> void:
	character = ch
	for side in SIDES:
		reset(side)


## 这一套清空：东西全回到旁边，角色的初始包照出征页那样先摆上
func reset(side: int) -> void:
	var meta := flow.meta
	var mark := ItemInstance._next_uid
	var stock := Warehouse.from_dict(meta.warehouse.to_dict(), flow.items, meta.warehouse.page_size, meta.warehouse.page_count())
	for inst in meta.rack.items():
		stock.rescue(ItemInstance.from_dict((inst as ItemInstance).to_dict(), flow.items))
	var board := GridInventory.new(flow.character_board_size(character), RunState.BOARD_ID, true)
	board.select_faith(&"")
	var next := [1 << 30]     # 随身之物的编号另起一段，别和仓库里的撞上
	character.shape_board(board, flow.items, func() -> int:
		next[0] += 1
		return next[0], false)
	var given := func(id: StringName) -> ItemInstance:
		var def := flow.items.get_def(id)
		if def == null:
			return null
		var bag := ItemInstance.create(def)
		next[0] += 1
		bag.uid = next[0]
		return bag
	var fresh_face := not meta.bag_grants.has(character.id)     # 还没选过他：出征页会先送这几只
	for id in character.starting_bags:
		var inst: ItemInstance = given.call(id) if fresh_face else null
		for owned: ItemInstance in stock.items():
			if inst == null and owned.def.id == id:
				inst = stock.remove(owned.uid)
		if inst != null and not board.try_add(inst, true):
			stock.rescue(inst)
	if board.bags().is_empty() and meta.rack.item_count() == 0:
		var sack: ItemInstance = given.call(&"sack")     # 出征页也会发这一只
		if sack != null:
			board.try_add(sack, true)
	ItemInstance._next_uid = mark
	boards[side] = board
	stocks[side] = stock
	results[side] = {}
	_hand(side)


## 把另一套照抄过来
func copy_from(other: int) -> void:
	var side := 1 - other
	if gods[other] != &"":
		gods[side] = gods[other]
	reset(side)
	_clear(side)
	_lay(side, rows(other))


func _clear(side: int) -> void:
	for inst: ItemInstance in boards[side].items():
		if not inst.is_pinned():
			boards[side].remove(inst.uid)
			stocks[side].rescue(inst)


func _lay(side: int, layout: Array) -> void:
	lay_rows(layout, [stocks[side]], boards[side])


## 按 [method rows] 把 [param from] 里的东西摆上 [param board]：先认编号，没有就找同名的，位置被占就自动找地方。返回少了几件
static func lay_rows(layout: Array, from: Array, board: GridInventory) -> int:
	var used := {}
	for row: Dictionary in layout:
		used[int(row["uid"])] = true
	var missed := 0
	for row: Dictionary in layout:
		var home: ItemContainer = null
		var uid := int(row["uid"])
		for c: ItemContainer in from:
			if c.get_item(uid) != null and String(c.get_item(uid).def.id) == row["id"]:
				home = c
		if home == null:
			for c: ItemContainer in from:
				for inst: ItemInstance in c.items():
					if home == null and String(inst.def.id) == row["id"] and not used.has(inst.uid):
						home = c
						uid = inst.uid
		if home == null:
			missed += 1
			continue
		used[uid] = true
		var at := Vector2i(int(row["origin"][0]), int(row["origin"][1]))
		if board.can_place_def(home.get_item(uid).def, at, int(row["rot"])):
			board.place(home.remove(uid), at, int(row["rot"]))
		elif not InventoryService.transfer_auto(home, uid, board):
			missed += 1
	return missed


## 仓库那边变过（卖了、换了、带走了）：两套按现在有的东西重摆，没了的那几件空着
func resync() -> void:
	for side in SIDES:
		var kept := rows(side)
		var shown := results[side]
		reset(side)
		_clear(side)
		_lay(side, kept)
		if rows(side) == kept:
			results[side] = shown


## 摆法、对手改过以后，上一场的结果就不算数了
func fresh(side: int) -> bool:
	return not results[side].is_empty() and results[side]["foe"] == foe and results[side]["rows"] == rows(side)


## 这一套摆成什么样：[{uid, id, origin, rot}]，先包后物，不含随身之物
func rows(side: int) -> Array:
	var out: Array = []
	for bags: bool in [true, false]:
		for inst: ItemInstance in boards[side].items():
			if not inst.is_pinned() and inst.def.is_bag == bags:
				out.append({"uid": inst.uid, "id": String(inst.def.id), "origin": [inst.origin.x, inst.origin.y], "rot": inst.rotation})
	return out


## 把这一套存下来给出征页用。存不上退回去，返回 false
func save_preset(side: int) -> bool:
	var before := flow.meta.bench_carry
	var own := rows(side).filter(func(r: Dictionary) -> bool: return r["uid"] != SAMPLE_UID)     # 借来的带不走
	flow.meta.bench_carry = {"character": String(character.id), "rows": own}
	if flow.save_meta():
		return true
	flow.meta.bench_carry = before
	return false


## 这一套摆没摆能参战的东西
func ready(side: int) -> bool:
	return boards[side].items().any(func(i: ItemInstance) -> bool: return not i.def.is_bag)
#endregion


#region JOINT-05 刻印试样
## 给这一套借 [param id]，带着 [param god] 的赐福（空 = 这一套不带）。两套借的是同一件；一档两套只能是同一位神
func lend(side: int, id: StringName, god: StringName) -> bool:
	if god != &"" and (ImprintSample.tier(flow.meta) == 0 or not ImprintSample.pool(flow.meta, flow.items, flow.faith_defs).has(id) \
			or not ImprintSample.gods(flow.meta, flow.faith_defs).has(god) or Blessings.variant_of(flow.items, id, god) == null):
		return false
	var other := 1 - side
	if god != &"" and (id != sample or (ImprintSample.tier(flow.meta) < 2 and gods[other] != god)):
		gods[other] = &""
	if god != &"":
		sample = id
	gods[side] = god
	if gods.all(func(g: StringName) -> bool: return g == &""):
		sample = &""
	for i in SIDES:
		_hand(i)
	return true


## 都还回去
func take_back() -> void:
	sample = &""
	gods = [&"", &""]
	for i in SIDES:
		_hand(i)


## 按 [member gods] 把这一套的试样换对：在棋盘上就原位换，没有就放在旁边
func _hand(side: int) -> void:
	var def := Blessings.variant_of(flow.items, sample, gods[side]) if gods[side] != &"" else null
	var home: ItemContainer = stocks[side]
	if boards[side].has_item(SAMPLE_UID):
		home = boards[side]
	var old := home.get_item(SAMPLE_UID)
	if old != null and def == old.def:
		return
	if old != null:
		home.remove(SAMPLE_UID)
	if def == null:
		return
	var mark := ItemInstance._next_uid
	var lent := ItemInstance.create(def)
	ItemInstance._next_uid = mark
	lent.uid = SAMPLE_UID
	if home != boards[side] or old.def.blessed_of != sample or not boards[side].place(lent, old.origin, old.rotation):
		stocks[side].rescue(lent)


## 这一套打的时候奉谁：试样摆上了才算
func god_of(side: int) -> StringName:
	return gods[side] if boards[side].has_item(SAMPLE_UID) else &""
#endregion


#region 打
func fight(side: int) -> Dictionary:
	var sources := {}
	for inst: ItemInstance in boards[side].items():
		sources[inst.uid] = "warehouse" if MetaState.keeps(inst.def) and inst.uid != SAMPLE_UID else "character"
	results[side] = run_fight(flow, character, RunState.layout_of(boards[side], {}, sources), foe, SEED, god_of(side))
	if god_of(side) != &"" and not results[side].is_empty() and not ImprintSample.used(flow.meta):
		ImprintSample.spend(flow.meta)     # 这一趟的联合服务用在这儿了
		flow.save_meta()
	if not results[side].is_empty():
		results[side].merge({"foe": foe, "rows": rows(side)})
		if bool(results[side]["won"]) and JointNotes.record_sample(flow.meta, boards[side]):     # NOTE-03「照着样子来」
			flow.save_meta()
	return results[side]


## 在副本里打一场（[param god] = 奉着这位神打，空 = 照万神院选的）。返回 {won, draw, seconds, breaks, top: [{name, amount}], result, player, enemy, content}，开不了返回空
static func run_fight(real: GameFlow, ch: CharacterDef, layout: Array, foe_id: StringName, p_seed: int, god: StringName = &"") -> Dictionary:
	var def := real.enemies.enemy(foe_id)
	if def == null or ch == null:
		return {}
	# 全局的几样东西打完原样放回：道具编号、道具库的本局名单、收藏和委托的指向、战斗日志开关
	var mark := ItemInstance._next_uid
	var local := real.items._local.keys()
	var hidden := real.items._run_hidden.keys()
	var locked := real.items._locked.keys()
	var logs := [BattleArchive.enabled, BattleDiagnostics.enabled]
	BattleArchive.enabled = false
	BattleDiagnostics.enabled = false
	var f := _copy_of(real)
	if god != &"":
		f.meta.visiting = &""
		if not f.meta.temples.has(god):
			f.meta.temples.append(god)
		f.meta.pantheon_choice = god
	var out := _fight_in(f, ch, layout, def, p_seed)
	if f.run != null:
		f.run.dispose()
	f.run = null
	f.meta = null
	RunSave.remove(f.save_path)
	MetaSave.remove(f.meta_path)
	if FileAccess.file_exists(TMP + "_map.json"):
		DirAccess.remove_absolute(TMP + "_map.json")
	BattleArchive.enabled = logs[0]
	BattleDiagnostics.enabled = logs[1]
	real.items.set_local(local)
	real.items.set_run_hidden(hidden)
	real.items.set_locked(locked)
	ItemFavorites.attach(real.meta)
	Commissions.active = real.meta.commissions
	ItemInstance._next_uid = mark
	return out


static func _copy_of(real: GameFlow) -> GameFlow:
	var f := GameFlow.new(real.items, real.enemies, real.sets, MetaState.from_dict(real.meta.to_dict(), real.items, real.meta_rules, real.tech_defs))
	f.meta_rules = real.meta_rules
	f.buff_defs = real.buff_defs
	f.event_defs = real.event_defs
	f.chapters = real.chapters
	f.characters = real.characters
	f.difficulties = real.difficulties
	f.faith_defs = real.faith_defs
	f.recipes = real.recipes
	f.achievement_defs = real.achievement_defs
	f.tech_defs = real.tech_defs
	f.settings = real.settings
	f.player_baseline = real.player_baseline
	f.playtest_all_characters = true     # 这个角色能不能选，试阵台那一页已经看过了
	f.save_path = TMP + "_run.json"
	f.meta_path = TMP + "_meta.json"
	return f


static func _fight_in(f: GameFlow, ch: CharacterDef, layout: Array, def: EnemyDef, p_seed: int) -> Dictionary:
	var home := f.chapter_of(CHAPTER)
	if home == null or MapPreset.save(_map(), TMP + "_map.json") != OK:
		return {}
	var c := home.on_fixed_map(TMP + "_map.json")
	c.enemy_pool = pool_of(f, def.id)
	c.intro_event = &""
	c.departure_event = &""
	c.opening_qual_pick = false
	c.main_role = &""
	if f.begin(c, null, p_seed, [] as Array[int], ch, layout, null, &"", 0, SPAWN, 0, 0, &"", null, f.faith_choice()) == null:
		return {}
	var run := f.run
	var node := run.map.get_node(TARGET)
	node.type = &"battle"     # 开局挂的隐藏内容可能改过它
	node.content = foe_content(f, def)
	if not f.step_to(TARGET) or run.events.pending_battle.is_empty() or not f.start_battle():
		return {}
	var r := f.last_payload.get("result") as BattleResult
	var last := run.events.last_battle
	return read(r, last.get("player"), last.get("enemy"), last.get("content", {}), f.items) if r != null else {}


## 出生点、打的那一个点、撤离点
static func _map() -> MapGraph:
	var g := MapGraph.new()
	g.layout_kind = &"line"
	for row in [[SPAWN, &"spawn"], [TARGET, &"battle"], [EXIT, &"extract"]]:
		var n := MapNode.new()
		n.id = row[0]
		n.type = row[1]
		n.tier = n.id - 1
		n.erosion_band = n.tier
		n.layout = {"col": n.tier, "row": 0}
		n.content_seed = n.id
		g.add_node(n)
	g.connect_nodes(SPAWN, TARGET)
	g.connect_nodes(TARGET, EXIT)
	g.entry_ids = [SPAWN] as Array[int]
	g.goal_ids = [EXIT] as Array[int]
	return g


## 这个敌人平时在哪张图的敌池里（档位表按那一份）
static func pool_of(f: GameFlow, enemy: StringName) -> StringName:
	for c in f.chapters:
		var pool := f.enemies.pool(c.enemy_pool) if c.enemy_pool != &"" else null
		if pool != null and pool.entries.any(func(e: EnemyPoolEntry) -> bool: return e != null and e.enemy == enemy):
			return c.enemy_pool
	return f.chapter_of(CHAPTER).enemy_pool


## 敌人这一档的配装，同一个敌人永远是同一套
static func foe_content(f: GameFlow, def: EnemyDef) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("array_bench:%s" % def.id)
	return EnemyPlacer.build_for(def, &"battle", f.enemies.pool(pool_of(f, def.id)), f.items, STRENGTH, rng)["content"]


## 结果只留四样：谁赢、几秒、耐力断几次、伤害最多的三件
static func read(r: BattleResult, player: CombatantSpec, enemy: CombatantSpec, content: Dictionary, items: ItemDatabase) -> Dictionary:
	var breaks := 0
	for e in r.log:
		if e.name == BattleEvent.ITEM_SKIPPED and e.side == 0 and String(e.payload.get(RuleEngine.SHORT, "")) == String(BattleStats.RES_STAMINA):
			breaks += 1
	var names := CombatantSpec.item_names(player, items)
	var top: Array[Dictionary] = []
	for row in DamageMeter.of_result(r, 0).rows(DamageMeter.ITEM):
		if top.size() < TOP:
			top.append({"name": String(names.get(row["key"], "")), "amount": StatMath.to_int(int(row["amount"]))})
	return {"won": r.winner == 0, "draw": r.winner < 0, "seconds": r.duration_sec(), "breaks": breaks, "top": top,
		"result": r, "player": player, "enemy": enemy, "content": content}


## 把这一场写进 [param dir] 的回放簿（一套一个目录，只留最近一场）
func write_replay(side: int, dir: String) -> bool:
	RunReplays.wipe(dir)
	var one := results[side]
	if one.is_empty():
		return false
	var info := {"step": 0, "node": TARGET, "type": "battle", "won": one["won"], "character": String(character.id), "enemy_content": one["content"]}
	return RunReplays.append(dir, one["result"], info, one["player"], one["enemy"], flow.items) != ""
#endregion
