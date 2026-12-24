class_name RuinsCore
extends RefCounted

## RUINS-BOSS-03：编目的人。不写进敌池（那一份大集市、搬家日也在用），只在这里和原来两位按人数平分
const ARCHIVIST := &"archivist"
const HEADCOUNT := 3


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
			if chosen.enemy == "grand_magus" and gear != null and gear.id == &"normal":
				chosen["mirror_active"] = true
			n.content = chosen
			if chosen.enemy != String(ARCHIVIST):     # 他另有自己的掉落
				run.core_reward = CoreRewards.selected(run, n)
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


## 三位各占一份：掷中他就是他，否则照原来那两位的办法挑（用的随机数和原来一样，没掷中的种子结果不变）
static func build(run: RunState, n: MapNode, gear: DifficultyDef, seen: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ruins:%d:%d:third" % [run.run_seed, n.id])
	if run.enemies.enemy(ARCHIVIST) != null and rng.randi_range(1, HEADCOUNT) == HEADCOUNT:
		var third := _placed(run, n, gear, ARCHIVIST, _archivist_entry())
		if not third.is_empty():
			return third
	return build_pair(run, n, gear, seen)


static func _archivist_entry() -> EnemyPoolEntry:
	var entry := EnemyPoolEntry.new()
	entry.enemy = ARCHIVIST
	entry.node_types = [&"core"]
	return entry


static func build_pair(run: RunState, n: MapNode, gear: DifficultyDef, seen: Dictionary) -> Dictionary:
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
		var content := _placed(run, n, gear, identity, entry_copy)
		if content.is_empty():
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
		return _with_guardian_reserve(run, n, guardian_content, gear)

	var select_rng := RandomNumberGenerator.new()
	select_rng.seed = hash("ruins:%d:%d:select" % [run.run_seed, n.id])
	var weight: int = guardian_weight(seen)
	var roll: int = select_rng.randi_range(1, 100)
	if roll <= weight:
		return _with_guardian_reserve(run, n, guardian_content, gear)
	return magus_content


## 只让 [param entry] 这一位上场配一套；放不下、配不成 = 空
static func _placed(run: RunState, n: MapNode, gear: DifficultyDef, identity: StringName, entry: EnemyPoolEntry) -> Dictionary:
	if not entry.fits(n):
		return {}
	var local_pool: EnemyPool = run.pool.duplicate() as EnemyPool
	var entries: Array[EnemyPoolEntry] = [entry]
	local_pool.entries = entries
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ruins:%d:%d:%s" % [run.run_seed, n.id, identity])
	var depth: float = EnemyPlacer.depths_of(run.map).get(n.id, 0.0)
	var result: Dictionary = EnemyPlacer.place_one(n, local_pool, run.enemies, run.items, depth, run.chapter.difficulty,
		run.scale_id(), rng, {}, run.carry_rule, run.bag_pool, gear)
	var content: Dictionary = result.get("content", {})
	return content if content.get("enemy", "") == identity and valid(run, content) else {}


const GUARDIAN_ARMOR_ATTEMPTS := 2


static func _with_guardian_reserve(run: RunState, n: MapNode, content: Dictionary, gear: DifficultyDef) -> Dictionary:
	if content.is_empty() or String(content.get("enemy", "")) != "core_guardian":
		return content
	if gear == null or gear.level != 0:
		return content
	var variant := FoeVariant.roll(run, content)     # FOE-VARIANT-01：同一场最多一种变体
	if variant != &"":
		content[FoeVariant.KEY] = String(variant)
		return content
	var spec: CombatantSpec = EnemyKit.spec_of(content, run.enemies, run.pool, run.items, true)
	if spec == null:
		run.guardian_reserve_reason = "compile_failed"
		return content
	var armor: int = GuardianReserve.opening_armor_points(spec)
	if GuardianReserve.reserve_points_for(armor) > 0:
		run.guardian_reserve_reason = ""
		return GuardianReserve.attach_plan(content, armor)
	return _try_armored_guardian(run, n, content, gear, armor)


static func _try_armored_guardian(
	run: RunState, n: MapNode, original: Dictionary, gear: DifficultyDef, original_armor: int
) -> Dictionary:
	if run.pool == null or run.enemies == null or run.items == null:
		run.guardian_reserve_reason = "missing_content"
		return original
	var matching_entry: EnemyPoolEntry = null
	for entry in run.pool.entries:
		if entry != null and entry.weight > 0.0 and entry.enemy == &"core_guardian" and (&"core" in entry.node_types):
			matching_entry = entry
			break
	if matching_entry == null:
		run.guardian_reserve_reason = "no_guardian_pool_entry"
		return original
	var entry_copy: EnemyPoolEntry = matching_entry.duplicate(true) as EnemyPoolEntry
	var local_pool: EnemyPool = run.pool.duplicate() as EnemyPool
	var entries: Array[EnemyPoolEntry] = [entry_copy]
	local_pool.entries = entries
	var depth: float = float(EnemyPlacer.depths_of(run.map).get(n.id, 0.0))
	var original_strength: int = int(original.get("strength", 0))
	var original_count: int = _combat_item_count(original, run.items)
	for attempt in GUARDIAN_ARMOR_ATTEMPTS:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash("ruins:q115:guardian:%d:%d:%d" % [run.run_seed, n.id, attempt])
		var result: Dictionary = EnemyPlacer.place_one(
			n, local_pool, run.enemies, run.items, depth, run.chapter.difficulty, run.scale_id(),
			rng, {}, run.carry_rule, run.bag_pool, gear
		)
		var raw_content: Variant = result.get("content", null)
		if not (raw_content is Dictionary):
			continue
		var candidate: Dictionary = raw_content as Dictionary
		if String(candidate.get("enemy", "")) != "core_guardian":
			continue
		if int(candidate.get("strength", 0)) != original_strength:
			continue
		if not valid(run, candidate):
			continue
		if _combat_item_count(candidate, run.items) != original_count:
			continue
		var candidate_spec: CombatantSpec = EnemyKit.spec_of(candidate, run.enemies, run.pool, run.items, true)
		if candidate_spec == null:
			continue
		var armor: int = GuardianReserve.opening_armor_points(candidate_spec)
		if GuardianReserve.reserve_points_for(armor) <= 0:
			continue
		run.guardian_reserve_reason = ""
		run.guardian_original = original
		return GuardianReserve.attach_plan(candidate, armor)
	run.guardian_reserve_reason = "no_legal_armored_loadout" if original_armor <= 0 else "no_divisible_armor_loadout"
	push_warning("RuinsCore: 核心守卫无合法可分护甲配装（%s），保留原配装" % run.guardian_reserve_reason)
	return original


static func _combat_item_count(content: Dictionary, items: ItemDatabase) -> int:
	var count: int = 0
	for raw in content.get("items", []):
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw as Dictionary
		if bool(entry.get("carried", false)):
			continue
		var def: ItemDef = items.get_def(StringName(String(entry.get("id", ""))))
		if def == null or def.is_bag:
			continue
		count += 1
	return count


static func valid(run: RunState, content: Dictionary) -> bool:
	if run == null or content.is_empty() or not content.has("enemy"):
		return false
	var raw_enemy: Variant = content.get("enemy")
	if typeof(raw_enemy) != TYPE_STRING_NAME and typeof(raw_enemy) != TYPE_STRING:
		return false
	var enemy: StringName = StringName(str(raw_enemy))
	if enemy not in [&"core_guardian", &"grand_magus", ARCHIVIST]:
		return false
	var spec: CombatantSpec = EnemyKit.spec_of(content, run.enemies, run.pool, run.items, true)
	if spec == null:
		return false
	if enemy == ARCHIVIST:
		return spec.trick == BagCatalog.ID and not spec.items.is_empty()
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
