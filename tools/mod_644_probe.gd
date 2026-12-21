extends SceneTree

const Request := preload("res://core/run/mod_644/request.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
var failures := 0
var checks := 0
var game: GameDirector
var f: GameFlow
var content: TestSupport.Content
var kit: LoadoutDef
var hits := []
var silent := []


func _initialize() -> void:
	GameSettings.redirect = "user://mod644.json"
	BattleArchive.enabled = false
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	UiTheme.install()
	_test.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		print("FAIL ", reason)
		failures += 1


func _begin() -> void:
	var r := f.begin(content.chapter, kit, 7)
	game.base().call("pick_spawn", 3)
	r.events.battle_finished.connect(func(n, result, won):
		hits.append([n.id, r.events.last_battle.content.enemy, won, result.log.size()]))


func _state() -> Array:
	var r := f.run
	var p := r.events.pending_battle
	return [r.travel.current_id, p.get("content", {}).get("enemy", "-"), r.events.state_brief(),
		JSON.stringify(r.rng.to_dict()).sha256_text().left(12), r.tally.battles_won,
		r.pending_loot.item_count() if r.pending_loot != null else 0, f.meta.funds, hits.duplicate(true)]


func _case(route: String, mode: String, mask := 3) -> void:
	hits.clear()
	ItemInstance.reset_uid_counter()
	var paths := S.paths("m644")
	S.cleanup("m644")
	game = load("res://ui/game/game.tscn").instantiate()
	game.save_path = paths.run
	game.meta_path = paths.meta
	game.settings_path = paths.settings
	root.add_child(game)
	f = game.flow
	f.chapters = [content.chapter] as Array[ChapterDef]
	f.player_baseline = CombatantBaseline.with_hp(10000)
	S.pass_tutorials(f)
	_begin()
	game.base().call("step", 2)
	var old = game.overlay()
	if old == null or f.screen != GameFlow.Screen.PREBATTLE:
		_check(false, "first")
		game.free()
		return
	var previous := Request.new(old)
	_check(not previous.accept(null), "missing")
	var token: WeakRef = weakref(old)
	var old_run := f.run.run_id
	var initial := _state()
	var retained := Callable(old, "start_battle")
	old.retreat_button().pressed.emit()
	_check(old.is_queued_for_deletion() and f.run.events.pending_battle.is_empty(), "retreat")
	if route == "new":
		_begin()
	if route != "none":
		game.base().call("step", 14 if route == "other" else 2)
	_check((old_run != f.run.run_id) == (route == "new"), "epoch")
	var before := _state()
	var now = game.overlay()
	var response := false
	match mode:
		"natural":
			await process_frame
			await process_frame
			_check(token.get_ref() == null and not retained.is_valid(), "release")
		"queued":
			old._start_btn.call_deferred("emit_signal", "pressed")
			await process_frame
			await process_frame
		"manual":
			response = retained.call()
		"copy":
			response = previous.accept(game, bool(mask & 1), bool(mask & 2))
	var after := _state()
	var stale := not hits.is_empty()
	if mode == "natural" or (mode == "copy" and mask != 0) or route == "none":
		_check(not stale and before == after and not response, "stale")
	if route != "none" and not stale and is_instance_valid(now):
		if mode == "copy":
			var current := Request.new(now)
			var audit := []
			var detail := func(ok: bool): audit.append(ok)
			_check(current.accept(game, true, true, detail if mask == 7 else Callable()) and not current.accept(game), "once")
			_check(audit == ([true] if mask == 7 else []), "detail")
		else:
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			key.pressed = true
			key.physical_keycode = KEY_ENTER
			game._shortcut_input(key)
	if route != "none":
		_check(hits.size() == 1 and hits[0][0] == before[0] and hits[0][1] == before[1], "current")
	if mode == "copy":
		if mask == 3:
			silent = _state()
		if mask == 7:
			_check(silent == _state(), "same outcome")
	print("M644 ", JSON.stringify([route, mode, mask, initial, before, token.get_ref() == null, response, stale, after, _state()]))
	game.free()
	await process_frame


func _test() -> void:
	content = GF._content()
	kit = GF._loadout(content, &"standard")
	for route in ["same", "other", "new", "none"]:
		for mode in ["natural", "queued", "manual"]:
			await _case(route, mode)
		for mask in [3, 7, 2, 1, 0]:
			await _case(route, "copy", mask)
	S.cleanup("m644")
	print("M644 end ", checks, " failures=", failures)
	quit(1 if failures else 0)
