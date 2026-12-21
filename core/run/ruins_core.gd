class_name RuinsCore
extends RefCounted


## 仅正式准备页传入非空资格，空见闻也可参加。续玩不会经过这里。
static func apply(run: RunState, gear: DifficultyDef, seen: Dictionary) -> void:
	var source := run.chapter.map_source
	if run.chapter.id != &"free_mode" or run.chapter.profile != &"":
		return
	if source.mode != MapSource.Mode.RANDOM or source.generator_id != &"ring" or not source.generator_config is RingMapConfig:
		return
	if run.pool.id != &"standard_ruins" or run.items == null or run.enemies == null:
		return
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"core" or n.layout.get("kind") != "core" or not EnemyKit.has_enemy(n.content):
			continue
		if n.content.has("event") or n.content.has("script"):
			return
		# 配装临时棋盘只留下内容字典，不占用后续正式物品编号。
		var next := ItemInstance._next_uid
		var chosen := build(run, n, gear, seen)
		ItemInstance._next_uid = next
		if not chosen.is_empty():
			n.content = chosen
			if gear != null and gear.intel_range <= 0:
				run.sign_node = n.id
				run.sign_enemy = String(chosen.enemy)
		return


static func guardian_weight(seen: Dictionary) -> int:
	var has_guardian: bool = seen.has(&"core_guardian")
	var has_magus: bool = seen.has(&"grand_magus")
	if not has_guardian and not has_magus:
		return 65
	elif has_guardian and not has_magus:
		return 30
	elif not has_guardian and has_magus:
		return 70
	else:
		return 50


static func build(run: RunState, n: MapNode, gear: DifficultyDef, seen: Dictionary) -> Dictionary:
	var depth: float = EnemyPlacer.depths_of(run.map).get(n.id, 0.0)
	var guardian_content: Dictionary = {}
	var magus_content: Dictionary = {}

	for identity in [&"core_guardian", &"grand_magus"]:
		var matching_entry: EnemyPoolEntry = null
		for entry in run.pool.entries:
			if entry != null and entry.weight > 0 and entry.enemy == identity and (&"core" in entry.node_types):
				matching_entry = entry
				break
		if matching_entry == null:
			continue

		var entry_copy: EnemyPoolEntry = matching_entry.duplicate(true) as EnemyPoolEntry
		if identity == &"grand_magus":
			if not (&"core" in entry_copy.kinds):
				entry_copy.kinds.append(&"core")
		if not entry_copy.fits(n):
			continue

		var local_pool: EnemyPool = run.pool.duplicate() as EnemyPool
		var new_entries: Array[EnemyPoolEntry] = [entry_copy]
		local_pool.entries = new_entries

		var rng := RandomNumberGenerator.new()
		rng.seed = hash("ruins:%d:%d:%s" % [run.run_seed, n.id, identity])

		var result: Dictionary = EnemyPlacer.place_one(
			n,
			local_pool,
			run.enemies,
			run.items,
			depth,
			run.chapter.difficulty,
			run.scale_id(),
			rng,
			{},
			run.carry_rule,
			run.bag_pool,
			gear
		)
		if result.is_empty():
			continue

		var content: Dictionary = result.get("content", {})
		if content.is_empty():
			continue
		if content.get("enemy", "") != identity:
			continue
		if not valid(run, content):
			continue

		if identity == &"core_guardian":
			guardian_content = content
		else:
			magus_content = content

	if guardian_content.is_empty() and magus_content.is_empty():
		return {}
	elif guardian_content.is_empty():
		return magus_content
	elif magus_content.is_empty():
		return guardian_content

	var select_rng := RandomNumberGenerator.new()
	select_rng.seed = hash("ruins:%d:%d:select" % [run.run_seed, n.id])
	var weight: int = guardian_weight(seen)
	var roll: int = select_rng.randi_range(1, 100)
	if roll <= weight:
		return guardian_content
	return magus_content


static func valid(run: RunState, content: Dictionary) -> bool:
	if run == null or content.is_empty() or not content.has("enemy"):
		return false
	var raw_enemy: Variant = content.get("enemy")
	if typeof(raw_enemy) != TYPE_STRING_NAME and typeof(raw_enemy) != TYPE_STRING:
		return false
	var enemy: StringName = StringName(str(raw_enemy))
	if enemy != &"core_guardian" and enemy != &"grand_magus":
		return false
	var spec: CombatantSpec = EnemyKit.spec_of(content, run.enemies, run.pool, run.items, true)
	if spec == null:
		return false
	if enemy == &"core_guardian":
		var runtime: CombatantRuntime = CombatantRuntime.from_spec(spec, 1)
		if runtime == null or runtime.stat(BattleStats.BLOCK) <= 0:
			return false
		for item: CompiledItem in spec.items:
			if item == null or item.def_id != &"mithril_sword":
				continue
			if not item.tags.has(&"weapon"):
				continue
			for rule: AbilityRule in item.rules:
				if rule != null:
					return true
		return false
	return not crystals(spec, run.items).is_empty()


static func _cycles(item: CompiledItem) -> bool:
	for rule in item.rules:
		if rule != null and rule.trigger is OnSchedule:
			for effect in rule.effects:
				if effect is FireLoaded:
					return true
	return false


## 只查编译器给这把杖排好的顺序。备用件即使同名也没有相同的装载关系。
static func crystals(spec: CombatantSpec, items: ItemDatabase) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if spec == null or items == null:
		return out
	for item in spec.items:
		if item == null or item.def_id != &"grand_magus_staff" or not _cycles(item):
			continue
		for entry in item.loaded:
			if not entry.has_all(["uid", "id", "type", "damage", "applies"]):
				continue
			if spec.loads.get(entry.uid) != item.source_uid:
				continue
			var crystal := items.get_def(entry.id)
			if crystal != null and crystal.has_tag(&"crystal"):
				out.append(entry)
	return out
