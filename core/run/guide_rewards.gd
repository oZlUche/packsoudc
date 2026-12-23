extends RefCounted

const GuideBattle = preload("res://core/battle/guide_battle.gd")
const KEY_CORE_DAMAGE_PCT := GuideBattle.KEY_CORE_DAMAGE_PCT
const KEY_CORE_HASTE_PCT := GuideBattle.KEY_CORE_HASTE_PCT
const KEY_CORE_OPENING_ARMOR_PCT := GuideBattle.KEY_CORE_OPENING_ARMOR_PCT


static func compile(run: RunState, spec: CombatantSpec) -> void:
	if run == null or spec == null:
		return
	if run.character_id != &"astrologer" or run.active_faith_id() != &"":
		return
	var state: Dictionary = run.map.layout_meta.get("star_guide", {})
	if state.is_empty() or bool(state.get("deviation", false)):
		return
	if spec.baseline == null:
		spec.baseline = StatSet.new()
	var kind := StringName(state.get("kind", &""))
	var stars: int = int(state.get("stars", 0))
	if kind == &"extract":
		var pct: float = minf(float(stars), 6.0) * 0.03
		if pct > 0.0:
			var armor := StatMath.mul(spec.max_hp, StatMath.from_float(pct))
			var entry := spec.baseline.ensure(BattleStats.MAX_ARMOR)
			entry.base += armor
	elif kind == &"core":
		var damage_pct: float = minf(float(stars), 6.0) * 5.0
		spec.baseline.ensure(KEY_CORE_DAMAGE_PCT).base = int(damage_pct)
		var haste_pct: float = 0.0
		if stars >= 3:
			haste_pct += 15.0
		if stars >= 6:
			haste_pct += 15.0
		spec.baseline.ensure(KEY_CORE_HASTE_PCT).base = int(haste_pct)
		if bool(state.get("arrived", false)) and not state.get("opening_used", false):
			spec.baseline.ensure(KEY_CORE_OPENING_ARMOR_PCT).base = 10


static func award(run: RunState, result: Dictionary) -> void:
	if run == null or result.is_empty():
		return
	if run.character_id != &"astrologer" or run.active_faith_id() != &"":
		return
	var state: Dictionary = run.map.layout_meta.get("star_guide", {})
	if state.is_empty() or bool(state.get("deviation", false)):
		return
	var kind := StringName(state.get("kind", &""))
	if kind != &"extract":
		return
	var milestone: int = int(result.get("milestone", 0))
	if milestone != 3 and milestone != 6:
		return
	if _issued_has(state, milestone):
		return
	var at: int = int(result.get("break", -1))
	var node: MapNode = null
	if at >= 0:
		node = run.map.get_node(at)
	if node == null:
		return
	var mats := _material_candidates(run)
	if mats.is_empty():
		return
	var depth: float = run.events._depth_of(node)
	var weights := SearchSession.item_weights(mats, run.events.rules.search, run.items, depth, node.danger, node.produce)
	var rng := run.events._rng_for(node, "star_guide_%d" % milestone)
	if weights.max() <= 0.0:
		return
	var picked := SearchSession._pick(mats, weights, rng)
	var def := run.items.get_def(picked)
	if def == null:
		return
	if not run.storage.room_for(1):
		return
	var inst := ItemInstance.create(def)
	if not run.storage.insert(inst, -1):
		return
	state["sg_material_%d" % milestone] = String(picked)
	_mark_issued(state, milestone)


## 战斗里的三处结算（开局急速、开幕护甲、直伤加成）住在 core/battle/guide_battle.gd（101 第 5 刀：战斗不认识一局）
static func haste(ctx: BattleContext, owner: CombatantRuntime) -> void:
	GuideBattle.haste(ctx, owner)


static func opening(ctx: BattleContext, owner: CombatantRuntime) -> void:
	GuideBattle.opening(ctx, owner)


static func damage(owner: CombatantRuntime, amount: int) -> int:
	return GuideBattle.damage(owner, amount)


static func _issued_has(state: Dictionary, milestone: int) -> bool:
	var issued: Dictionary = state.get("sg_material_issued", {})
	return issued.has(milestone) or issued.has(str(milestone))


static func _mark_issued(state: Dictionary, milestone: int) -> void:
	var issued: Dictionary = state.get("sg_material_issued", {})
	issued[str(milestone)] = true
	state["sg_material_issued"] = issued


static func _material_candidates(run: RunState) -> Array[StringName]:
	var pool: Array[StringName] = SearchSession.candidates(run.events.rules.search, run.items)
	var mats: Array[StringName] = []
	for id in pool:
		var def := run.items.get_def(id)
		if def == null or not SearchSession.is_material(def):
			continue
		if def.is_unique():
			continue
		mats.append(id)
	return mats
