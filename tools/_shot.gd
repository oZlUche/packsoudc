extends SceneTree
const U := preload("res://tests/ui/test_gardener_02_ui.gd")
const Astro := preload("res://tests/run/test_astro_more_01.gd")
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	var game: Variant = U.open(root, {})
	for i in 60: await process_frame
	var f: GameFlow = game.flow
	var r: RunState = f.run
	r.character_id = &"brutus"
	Astro._clear(r)
	var t := TestCase.new()
	pass
	Astro._put(t, r, &"longsword", Vector2i(6, 1))
	Astro._put(t, r, &"shortsword", Vector2i(5, 1))
	var node := r.map.get_node(r.travel.current_id)
	node.content = EnemyPlacer.build_content(r.enemies.enemy(&"ring_counter"), r.pool, r.items, 3, RandomNumberGenerator.new(), r.carry_rule)["content"]
	r.player_baseline = CombatantBaseline.with_hp(500)
	r.events.pending_battle = {"node": node.id, "content": node.content, "type": "battle", "kind": "node"}
	f._go(GameFlow.Screen.PREBATTLE, f._prebattle_payload())
	for i in 60: await process_frame
	UiText.lang = "zh"
	for c in root.find_children("*", "CoachOverlay", true, false): c.queue_free()
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("/tmp/ring-pre.png")
	f.start_battle()
	for i in 200: await process_frame
	var v: BattleView = null
	for n in root.find_children("*", "", true, false):
		if is_instance_valid(n) and n is BattleView: v = n
	var at := 0.0
	for e in v.get("_result").log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.payload.has("counted") and at == 0.0:
			at = StatMath.to_float(e.time)
	v.seek(at - 0.05)
	for i in 400:
		for c in root.find_children("*", "CoachOverlay", true, false): c.queue_free()
		for h in v.holders(): v.release(h)
		if not v.is_playing(): v.toggle_play()
		await process_frame
		if v.get("_now") > at + 0.5: break
	print("t=", v.get("_now"), " at ", at)
	root.get_texture().get_image().save_png("/tmp/ring-fight.png")
	quit()
