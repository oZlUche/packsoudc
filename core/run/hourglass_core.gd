class_name HourglassCore
extends RefCounted

## HOUR-BOSS-03：少掉的一小时和原来两位按人数平分
const HEADCOUNT := 3


## 仅正式准备页传入非空资格，空见闻也可参加。续玩不会经过这里。
static func apply(run: RunState, gear: DifficultyDef, seen: Dictionary) -> void:
	var source := run.chapter.map_source
	if gear == null or run.chapter.id != &"clockwork_hourglass" or run.chapter.profile != &"":
		return
	if source.mode != MapSource.Mode.RANDOM or source.generator_id != &"hourglass" or not source.generator_config is HourglassMapConfig:
		return
	if run.pool.id != &"clockwork" or run.items == null or run.enemies == null:
		return
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"core" or not source.generator_config.axis_core or n.layout.get("fixed") != "core" or not n.layout.get("axis", false) or not EnemyKit.has_enemy(n.content):
			continue
		if n.content.has("event") or n.content.has("script"):
			return
		# 配装临时棋盘只留下内容字典，不占用后续正式物品编号。
		var next := ItemInstance._next_uid
		var chosen := build(run, n, gear, seen)
		ItemInstance._next_uid = next
		if not chosen.is_empty():
			if chosen.enemy == "pendulum_foreman":
				chosen["pendulum_cut"] = PendulumPhase.reduction(gear.level)
			elif chosen.enemy == "great_clock" and gear.level == 0:
				var variant := FoeVariant.roll(run, chosen)     # FOE-VARIANT-01：同一场最多一种变体
				if variant != &"":
					chosen[FoeVariant.KEY] = String(variant)
				else:
					chosen["clock_vent_active"] = true
			n.content = chosen
			if chosen.enemy != String(MissingHour.BOSS):     # 他另有自己的掉落
				run.core_reward = CoreRewards.selected(run, n)
			if gear != null and gear.intel_range <= 0:
				run.sign_node = n.id
				run.sign_enemy = String(chosen.enemy)
		return


static func clock_weight(seen: Dictionary) -> int:
	var seen_clock: bool = seen.has(&"great_clock")
	var seen_foreman: bool = seen.has(&"pendulum_foreman")
	if not seen_clock and not seen_foreman:
		return 60
	elif seen_clock and seen_foreman:
		return 50
	elif seen_clock:
		return 30
	else:
		return 70


## 三位各占一份：掷中他就是他（少掉的是哪一段另掷），否则照原来那两位的办法挑，用的随机数和原来一样，没掷中的种子结果不变
static func build(run: RunState, n: MapNode, gear: DifficultyDef, seen: Dictionary) -> Dictionary:
	if run.enemies.enemy(MissingHour.BOSS) != null and _make_rng(run, n, &"third").randi_range(1, HEADCOUNT) == HEADCOUNT:
		var third := _build_choice(run, n, gear, MissingHour.BOSS)
		if not third.is_empty():
			third[MissingHour.KEY] = MissingHour.STARTS[_make_rng(run, n, &"missing").randi_range(0, MissingHour.STARTS.size() - 1)]
			return third
	return build_pair(run, n, gear, seen)


static func build_pair(run: RunState, n: MapNode, gear: DifficultyDef, seen: Dictionary) -> Dictionary:
	var clock_content: Dictionary = _build_choice(run, n, gear, &"great_clock")
	var foreman_content: Dictionary = _build_choice(run, n, gear, &"pendulum_foreman")

	var clock_valid: bool = not clock_content.is_empty()
	var foreman_valid: bool = not foreman_content.is_empty()

	if not clock_valid and not foreman_valid:
		return {}
	if clock_valid and not foreman_valid:
		return clock_content
	if foreman_valid and not clock_valid:
		return foreman_content

	var selection_rng := _make_rng(run, n, &"selection")
	if selection_rng.randi_range(0, 99) < clock_weight(seen):
		return clock_content
	return foreman_content


static func _make_rng(run: RunState, n: MapNode, purpose: StringName) -> RandomNumberGenerator:
	var seed_str: String = "hourglass:%d:%d:%s" % [run.run_seed, n.id, purpose]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_str.hash()
	return rng


static func _build_choice(run: RunState, n: MapNode, gear: DifficultyDef, choice_id: StringName) -> Dictionary:
	if run.enemies.enemy(choice_id) == null:
		return {}
	var found_entry: EnemyPoolEntry = null
	for entry in run.pool.entries:
		if entry != null and entry.weight > 0 and entry.node_types.has(&"core") and entry.enemy == &"great_clock":
			found_entry = entry
			break
	if found_entry == null:
		return {}

	var dup_entry: EnemyPoolEntry = found_entry.duplicate()
	dup_entry.enemy = choice_id
	if not dup_entry.fits(n):
		return {}

	var local_pool: EnemyPool = run.pool.duplicate()
	var new_entries: Array[EnemyPoolEntry] = [dup_entry]
	local_pool.entries = new_entries

	var depth: float = EnemyPlacer.depths_of(run.map).get(n.id, 0.0)
	var rng := _make_rng(run, n, choice_id)
	var result: Dictionary = EnemyPlacer.place_one(
		n, local_pool, run.enemies, run.items,
		depth, run.chapter.difficulty, run.scale_id(),
		rng, {}, run.carry_rule, run.bag_pool, gear
	)
	var content: Dictionary = result.get("content", {})
	if content.is_empty():
		return {}
	if content.get("enemy", "") != choice_id:
		return {}
	if not valid(run, content):
		return {}
	return content


static func valid(run: RunState, content: Dictionary) -> bool:
	var spec := EnemyKit.spec_of(content, run.enemies, run.pool, run.items, true)
	if spec == null:
		return false
	if String(content.get("enemy", "")) == String(MissingHour.BOSS):
		return spec.trick == MissingHour.ID and not spec.items.is_empty()
	for it in spec.items:
		if it.def_id == &"pendulum_blade" and it.tags.has(&"weapon"):
			for rule in it.rules:
				if rule != null and rule.trigger is OnSchedule and not rule.effects.is_empty():
					return true
	return false
