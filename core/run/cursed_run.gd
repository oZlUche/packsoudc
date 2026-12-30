## CURSE-01：六件有毛病的东西（[Cursed]）在一局里的事 —— 从哪来、饿匣子吃、戒指挪、最后一页用没用过。
## 都记在 [member RunState.cursed]：{"given": {"章节:点": 哪件}, "fed": 吃过几件, "hungry": 下一场少生命, "page": 用过了}
class_name CursedRun
extends RefCounted

## 从哪来（只有这四处）、各几成机会
const CORE := &"core"
const ELITE := &"elite"
const DEEP_CHEST := &"deep_chest"
const FAIR := &"fair"
const CHANCE := {CORE: 0.35, ELITE: 0.10, DEEP_CHEST: 0.15, FAIR: 0.5}


#region 来源
## 这个点会不会出一件、出哪件；不出 = 空。头一次问就定下来，之后问几次都一样，同一件一局里只出一回
static func at(run: RunState, node: MapNode, source: StringName) -> StringName:
	if run == null or node == null or run.items == null or run.chapter == null or run.chapter.profile != &"" or not CHANCE.has(source) \
			or (source == DEEP_CHEST and not deepest(run, node)):
		return &""
	var given: Dictionary = run.cursed.get_or_add("given", {})
	var key := "%s:%d" % [run.chapter.id, node.id]
	if given.has(key):
		return StringName(String(given[key]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, key, "cursed"])
	if rng.randf() >= float(CHANCE[source]):
		return &""
	var left := _left(run)
	if left.is_empty():
		return &""
	var id := left[rng.randi_range(0, left.size() - 1)]
	given[key] = String(id)
	return id


## 这一局还没出过、身上也没有的
static func _left(run: RunState) -> Array[StringName]:
	var gone: Array = (run.cursed.get("given", {}) as Dictionary).values()
	for it: ItemInstance in run._owned_now():
		if it != null and it.def != null:
			gone.append(String(it.def.id))
	return Cursed.IDS.filter(func(id: StringName) -> bool: return run.items.get_def(id) != null and not run.items.is_locked(id) and not gone.has(String(id)))


## 最深一层的宝箱。有几张图最深一层只有首领，从来不放宝箱，那就算紧挨着的上一层；小型区域没有深浅，不算
static func deepest(run: RunState, node: MapNode) -> bool:
	if run.map == null or node == null or run.chapter == null or run.chapter.side_area != null:
		return false
	var top := 0
	for id in run.map.node_ids():
		var other := run.map.get_node(id)
		top = maxi(top, other.tier)
		if other.type == &"chest" and other.tier > node.tier:
			return false
	return node.tier >= top - 1


## 没有人的集市：四周的摊子里挑一摊，换掉一件摆上去
static func stock_fair(run: RunState, rule: LanternRule) -> void:
	var stalls: Array[MapNode] = []
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if LanternRow.is_stall(node) and not bool(node.layout.get(LanternRow.CENTRE, false)):
			stalls.append(node)
	if stalls.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, "cursed_fair"])
	var stall := stalls[rng.randi_range(0, stalls.size() - 1)]
	var id := at(run, stall, FAIR)
	if id == &"" or not LanternRow.swap_in(stall, run.items.get_def(id), rule, run.items):
		(run.cursed.get("given", {}) as Dictionary).erase("%s:%d" % [run.chapter.id, stall.id])
#endregion


#region 一局里
## 沉甸甸的心记住现在几级
static func sync_heart(run: RunState) -> void:
	var lv := LevelModule.of(run)
	if lv == null or run.board == null:
		return
	for it: ItemInstance in run.board.items():
		if it.def != null and it.def.id == Cursed.HEART:
			it.state[Cursed.LEVEL_KEY] = lv.level()


## 编译我方之前：吃过几件给全部武器加伤
static func feed_weapons(run: RunState, input: CompileInput) -> void:
	var pct := fed_pct(run)
	if pct <= 0:
		return
	var scope := ScopedMod.new()
	scope.tags = [&"weapon"] as Array[StringName]
	scope.mods = [StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, float(pct))] as Array[StatModifier]
	input.scoped.append(scope)


static func fed_pct(run: RunState) -> int:
	if RuleBreakers.active(run.board, Cursed.BOX) == null:
		return 0
	return mini(Cursed.FED_MAX, Cursed.FED_PCT * int(run.cursed.get("fed", 0)))


## 编译我方之后：饿着的少一成生命，用过的最后一页不再算
static func finish(run: RunState, spec: CombatantSpec) -> void:
	if run.cursed.get("hungry", false):
		@warning_ignore("integer_division")     # 定点数，舍掉的不到万分之一
		spec.max_hp = spec.max_hp * (100 - Cursed.HUNGER_PCT) / 100
	if run.cursed.get("page", false):
		spec.breakers.erase(Cursed.SAVE)


## 打完一场：记最后一页，喂饿匣子
static func on_battle(run: RunState, result: BattleResult) -> void:
	if result == null or result.log.is_empty() or bool(run.events.last_battle.get("smite", false)):
		return
	for e: BattleEvent in result.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.side == 0 and e.get_name(&"effect") == Cursed.PAGE:
			run.cursed["page"] = true
			break
	run.cursed.erase("hungry")
	if run.is_over() or RuleBreakers.active(run.board, Cursed.BOX) == null:
		return
	var food := Cursed.meal(run.board)
	if food == null:
		run.cursed["hungry"] = true
		_tell(run, UiText.t("curse.starved") % Cursed.HUNGER_PCT)
		return
	run.cursed["fed"] = int(run.cursed.get("fed", 0)) + 1
	var said := UiText.t("curse.ate") % [Names.of_item(food), fed_pct(run)]
	if food.def.stackable and food.stack_count() > 1:
		food.set_stack(food.stack_count() - 1)
		run.board.changed.emit()
	else:
		preload("res://core/run/scavenger_bundle.gd").take_one(run.board, food.uid)     # CHK-1225-150：一捆只吃一件
	_tell(run, said)


static func _tell(run: RunState, text: String) -> void:
	run.change_news.append({"text": text})
	run.item_changed.emit()


## 走了一步：戒指挪到随机一个空格。去哪只看种子、步数和是哪一枚，读档重走一样
static func on_moved(run: RunState) -> void:
	var board := run.board
	var moved := false
	for ring: ItemInstance in board.items().duplicate():
		if ring.def == null or ring.def.id != Cursed.RING or board.holds(ring.uid) or not board.shared_cells(ring.uid).is_empty():
			continue
		var free: Array[Vector2i] = []
		for y in board.size.y:
			for x in board.size.x:
				var to := Vector2i(x, y)
				if board.cell_uid(to) == GridInventory.EMPTY_UID and board.can_place_def(ring.def, to, ring.rotation, ring.uid):
					free.append(to)
		if free.is_empty():
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([run.run_seed, run.travel.clock.total, ring.uid, "ring"])
		moved = board.shift(ring.uid, free[rng.randi_range(0, free.size() - 1)] - ring.origin) or moved
	if moved:
		board.changed.emit()
#endregion


#region 存档
## 坏值当没有
static func from_save(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	var d := raw as Dictionary
	if d.get("given") is Dictionary:
		var given := {}
		for key: Variant in d["given"]:
			if key is String and Cursed.IDS.has(StringName(String(d["given"][key]))):
				given[key] = String(d["given"][key])
		if not given.is_empty():
			out["given"] = given
	var fed: Variant = d.get("fed", 0)
	if (fed is int or fed is float) and int(fed) > 0:
		out["fed"] = int(fed)
	for key: String in ["hungry", "page"]:
		if d.get(key) is bool and d[key]:
			out[key] = true
	return out
#endregion
