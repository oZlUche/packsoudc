extends RefCounted


static func _make_run(character_id: StringName = &"marcus") -> RunState:
	var run := RunState.new()
	run.character_id = character_id
	if run.events == null:
		run.events = NodeEvents.new()
	return run


static func _install_module(run: RunState) -> MarcusVeteranModule:
	var module := MarcusVeteranModule.new()
	run.install_module(module)
	return module


static func _decoy_player_spec() -> CombatantSpec:
	var spec := CombatantSpec.new()
	for raw_info in spec.get_property_list():
		if not (raw_info is Dictionary):
			continue
		var info: Dictionary = raw_info
		var prop_name := String(info.get("name", ""))
		if prop_name in [
			"character_id", "char_id", "hero_id", "player_character",
			"character", "hero", "leader", "id", "code", "key",
			"name", "display_name"
		]:
			var current: Variant = spec.get(prop_name)
			var current_type := typeof(current)
			if current_type == TYPE_STRING_NAME:
				spec.set(prop_name, &"marcus")
			elif current_type == TYPE_STRING:
				spec.set(prop_name, "marcus")
	return spec


static func _emit_battle(
	run: RunState,
	enemy_id: Variant,
	kind: Variant = &"battle",
	node_id: String = "node-a",
	player: Variant = null,
	won: bool = true,
	winner: int = 0,
	smite: bool = false
) -> void:
	var result := BattleResult.new()
	result.winner = winner

	var content := {}
	if enemy_id != null:
		content["enemy"] = enemy_id
		content["encounter"] = node_id

	var actual_player: Variant = player
	if actual_player == null:
		actual_player = CombatantSpec.new()
	var enemy_spec: Variant = CombatantSpec.new() if enemy_id != null else null

	var battle := {
		"player": actual_player,
		"enemy": enemy_spec,
		"node": node_id,
		"content": content,
		"type": String(kind),
		"battle_id": "battle-%s" % node_id,
	}
	if smite:
		battle.erase("battle_id")
		battle["smite"] = true

	run.events.last_battle = battle
	run.events.battle_finished.emit(null, result, won)


static func run_module_contract(t: TestCase) -> void:
	t.begin("Marcus module contract")
	var run := _make_run()
	var module := _install_module(run)

	t.eq(module.id(), MarcusVeteranModule.ID, "module id should be the marcus_veteran id")
	t.eq(module.total_pct(), 0, "a fresh module should have no historical bonus")
	t.check(MarcusVeteranModule.of(run) == module, "of should return the installed Marcus module")
	t.check(MarcusVeteranModule.of(null) == null, "of(null) should return null")
	t.check(module.can_pause(), "Marcus veteran module should support pause")
	run.dispose()


static func run_grades_and_first_grade(t: TestCase) -> void:
	t.begin("Marcus grades and first-grade retention")
	var run := _make_run()
	var module := _install_module(run)

	_emit_battle(run, "goblin", &"battle", "node-a")
	t.eq(module.total_pct(), 2, "first regular victory should add two percentage points")

	_emit_battle(run, &"goblin", &"elite", "node-b")
	t.eq(module.total_pct(), 2, "same canonical species at another encounter should keep the first regular grade")

	_emit_battle(run, "slime", &"elite", "node-c")
	t.eq(module.total_pct(), 5, "first elite species should add three percentage points")

	_emit_battle(run, "dragon", &"core", "node-d")
	t.eq(module.total_pct(), 10, "first core species should add five percentage points")

	_emit_battle(run, "dragon", &"battle", "node-e")
	t.eq(module.total_pct(), 10, "a later lower-grade victory should not replace a first core grade")

	var second_run := _make_run()
	var second_module := _install_module(second_run)
	_emit_battle(second_run, "orc", &"elite", "node-elite")
	t.eq(second_module.total_pct(), 3, "an orc first defeated as elite should score three")

	_emit_battle(second_run, "orc", &"core", "node-core")
	t.eq(second_module.total_pct(), 3, "a later core victory should not upgrade the retained first elite grade")

	_emit_battle(second_run, "lich", &"core", "node-lich")
	t.eq(second_module.total_pct(), 8, "a new core species should add five without any fixed cap")

	_emit_battle(second_run, "lich", &"battle", "node-lich-again")
	t.eq(second_module.total_pct(), 8, "the first core grade should remain after a regular repeat")
	second_run.dispose()
	run.dispose()


static func run_pause_behaviour(t: TestCase) -> void:
	t.begin("Marcus pause behaviour")
	var run := _make_run()
	var module := _install_module(run)

	module.paused = true
	_emit_battle(run, "goblin", &"battle", "node-paused")
	t.eq(module.total_pct(), 0, "a paused module should not record an otherwise valid victory")

	module.paused = false
	_emit_battle(run, "goblin", &"battle", "node-active")
	t.eq(module.total_pct(), 2, "recording should not depend on any selected card or faith state")
	run.dispose()


static func run_false_victories_and_malformed_data(t: TestCase) -> void:
	t.begin("Marcus false victories and malformed battle data")
	var run := _make_run()
	var module := _install_module(run)

	_emit_battle(run, "goblin", &"battle", "node-loss", null, false, 1)
	t.eq(module.total_pct(), 0, "a lost battle should not record a species")

	_emit_battle(run, "goblin", &"battle", "node-bad-won", null, true, 1)
	t.eq(module.total_pct(), 0, "won=true with a non-player winner should not be a legitimate victory")

	_emit_battle(run, "goblin", &"battle", "node-draw", null, true, -1)
	t.eq(module.total_pct(), 0, "a draw should not record a species")

	_emit_battle(run, "goblin", &"battle", "node-false-flag", null, false, 0)
	t.eq(module.total_pct(), 0, "won=false must reject even when the result winner is zero")

	_emit_battle(run, "", &"battle", "node-empty-id")
	_emit_battle(run, &"", &"battle", "node-empty-name")
	_emit_battle(run, "   ", &"battle", "node-spaces")
	_emit_battle(run, 42, &"battle", "node-number-id")
	_emit_battle(run, {"id": "goblin"}, &"battle", "node-dict-id")
	_emit_battle(run, null, &"battle", "node-no-content")
	t.eq(module.total_pct(), 0, "empty, malformed, or missing enemy identities should not record")

	run.events.last_battle = {}
	var valid_result := BattleResult.new()
	valid_result.winner = 0
	run.events.battle_finished.emit(null, valid_result, true)
	t.eq(module.total_pct(), 0, "a battle event with no actual fight data should not record")

	run.events.last_battle = {
		"player": CombatantSpec.new(),
		"enemy": CombatantSpec.new(),
		"node": "node-null-result",
		"content": {"enemy": "goblin"},
		"type": "battle",
		"battle_id": "battle-null-result",
	}
	run.events.battle_finished.emit(null, null, true)
	t.eq(module.total_pct(), 0, "a victory claim with a missing battle result should not record")
	run.dispose()


static func run_smite_is_excluded(t: TestCase) -> void:
	t.begin("Marcus excludes smite-pending non-fights")
	var run := _make_run()
	var module := _install_module(run)

	_emit_battle(run, "goblin", &"battle", "node-smite", null, true, 0, true)
	t.eq(module.total_pct(), 0, "a smite-generated winner-zero event must not count as an actual victory")

	_emit_battle(run, "goblin", &"battle", "node-real")
	t.eq(module.total_pct(), 2, "a later real victory against the same species should still record")
	run.dispose()


static func run_character_identity_guard(t: TestCase) -> void:
	t.begin("Marcus authoritative character identity guard")

	var other_run := _make_run(&"brutus")
	var other_module := _install_module(other_run)
	_emit_battle(other_run, "goblin", &"battle", "node-other")
	t.eq(other_module.total_pct(), 0, "another character identity should be guarded out")

	var empty_run := _make_run(&"")
	var empty_module := _install_module(empty_run)
	_emit_battle(empty_run, "goblin", &"battle", "node-empty-character")
	t.eq(empty_module.total_pct(), 0, "an empty character identity must not receive Marcus rewards")

	for bad_identity in [&"marcus_guard", &"not_marcus", &"MARCUS"]:
		var bad_run := _make_run(bad_identity)
		var bad_module := _install_module(bad_run)
		_emit_battle(bad_run, "goblin", &"battle", "node-bad-character")
		t.eq(bad_module.total_pct(), 0, "identity must match marcus exactly, not merely contain it: %s" % String(bad_identity))
		bad_run.dispose()

	var legacy_run := RunState.new()
	if legacy_run.events == null:
		legacy_run.events = NodeEvents.new()
	var legacy_module := _install_module(legacy_run)
	_emit_battle(legacy_run, "goblin", &"battle", "node-legacy")
	t.eq(legacy_module.total_pct(), 0, "an older run without a Marcus character tag must not receive rewards")

	var decoy_run := _make_run(&"scout")
	var decoy_module := _install_module(decoy_run)
	_emit_battle(decoy_run, "goblin", &"battle", "node-decoy", _decoy_player_spec())
	t.eq(decoy_module.total_pct(), 0, "nested CombatantSpec player data must not override RunState.character_id")

	var marcus_run := _make_run(&"marcus")
	var marcus_module := _install_module(marcus_run)
	_emit_battle(marcus_run, "goblin", &"battle", "node-marcus")
	t.eq(marcus_module.total_pct(), 2, "the exact marcus identity should be accepted")
	marcus_run.dispose()
	decoy_run.dispose()
	legacy_run.dispose()
	empty_run.dispose()
	other_run.dispose()


static func run_repeated_install(t: TestCase) -> void:
	t.begin("Marcus repeated install is idempotent")
	var run := _make_run()
	var module := _install_module(run)
	module.install(run)
	module.install(run)
	_emit_battle(run, "goblin", &"battle", "node-reinstall")
	t.eq(module.total_pct(), 2, "repeated installation must not duplicate or disrupt recording")
	run.dispose()


static func run_snapshot_and_strict_restore(t: TestCase) -> void:
	t.begin("Marcus snapshot and strict schema restore")
	var run := _make_run()
	var module := _install_module(run)

	_emit_battle(run, "goblin", &"battle", "node-snapshot-a")
	_emit_battle(run, "slime", &"elite", "node-snapshot-b")
	t.eq(module.total_pct(), 5, "snapshot source should contain regular plus elite grades")

	var snapshot := module.to_dict()
	t.eq(snapshot.size(), 1, "module snapshot should contain only the known top-level schema")
	t.check(snapshot.has("grades"), "module snapshot should use the grades key")
	var grades: Dictionary = snapshot["grades"]
	grades["hacked"] = 5
	t.eq(module.total_pct(), 5, "to_dict should return a detached snapshot")

	var json_text := JSON.stringify(module.to_dict())
	var parsed: Variant = JSON.parse_string(json_text)
	t.check(parsed is Dictionary, "module snapshot should survive JSON parsing as a dictionary")
	var roundtrip := MarcusVeteranModule.new()
	if parsed is Dictionary:
		var parsed_dict: Dictionary = parsed
		roundtrip.restore(parsed_dict)
	t.eq(roundtrip.total_pct(), 5, "JSON roundtrip restore should preserve the full historical total")

	var restored := MarcusVeteranModule.new()
	restored.restore({})
	t.eq(restored.total_pct(), 0, "an empty save should not infer any recorded wins")

	restored.restore({"wins": ["goblin", "slime"]})
	t.eq(restored.total_pct(), 0, "legacy id-only wins must not be decoded for this module")

	restored.restore({
		"entries": [
			{"enemy": "goblin", "grade": 2},
			{"enemy": "goblin", "grade": 5},
			{"enemy": "bad", "grade": 99},
			{"enemy": 42, "grade": 5},
			{"enemy": "slime", "grade": 3.0},
			{"enemy": "dragon", "grade": 5},
		]
	})
	t.eq(restored.total_pct(), 0, "array-based alias schemas must not grant points")

	restored.restore({"goblin": 5})
	t.eq(restored.total_pct(), 0, "bare mapping aliases must not grant points")

	restored.restore({"records": {"goblin": 5}})
	t.eq(restored.total_pct(), 0, "unknown record aliases must not grant points")

	restored.restore({
		"grades": {
			"goblin": 99,
			"": 2,
			"bad_text": "3",
			"slime": 3.0,
			"dragon": 5,
			"ghost": 4,
			"spaced ": 2,
			"flag": true,
			"nothing": null,
		}
	})
	t.eq(restored.total_pct(), 8, "canonical restore should keep only valid entries and reject corrupt grades or identities")
	run.dispose()
