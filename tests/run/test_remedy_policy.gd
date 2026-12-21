extends RefCounted

const Nodes := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Policy := preload("res://core/run/skills/remedy_policy.gd")
const Gate := preload("res://core/run/skills/remedy_gate.gd")


static func _spec(db: ItemDatabase, id: StringName) -> CombatantSpec:
	var box := LootPacker.board_of([id] as Array[StringName], Vector2i(4, 4), db)
	return BattleCompiler.compile_board(box, CombatantBaseline.with_hp(120.0))


static func run_medicine(t: TestCase) -> void:
	t.begin("战前条件只作用于当前参战者的有限自疗")
	var db := Nodes._content().items
	var other := _spec(db, &"salve")
	var original := other.items[0].rules[0]
	t.check(Gate.eligible(original), "伤药")
	t.check(not Policy.available(_spec(db, &"knife")), "武器不适用")
	var bad := original.duplicate(true) as AbilityRule
	bad.effects = [ChangeResource.new()] as Array[CombatEffect]
	(bad.effects[0] as ChangeResource).target = CombatEffect.Target.OPPONENT
	t.check(not Gate.eligible(bad), "排除对敌")
	bad.effects.append(ChangeResource.new())
	t.check(not Gate.eligible(bad), "排除多效果")
	var times := []
	for pct in [60, 25]:
		var me := _spec(db, &"salve")
		var item := me.items[0]
		item.rules = other.items[0].rules
		t.eq(Policy.apply_to(me, 0), 0, "默认不改")
		t.eq(Policy.apply_to(me, pct), 1, "改一次")
		t.eq(Policy.apply_to(me, pct), 0, "重复幂等")
		t.eq((original.trigger as OnResourceBelow).percent, 40, "共享原件保持40")
		t.check(item.rules[0].costs[0] == original.costs[0], "保留次数规则")
		var rng := RandomNumberGenerator.new()
		rng.seed = 17
		var battle := BattleSim.run(me, _spec(db, &"knife"), rng)
		var fired := []
		for e: BattleEvent in battle.log:
			if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.payload.get("uid") == item.source_uid:
				fired.append(e.time)
		t.eq(fired.size(), 1, "只用一次")
		times.append(fired.front() if not fired.is_empty() else -1)
	t.check(times[0] >= 0 and times[0] < times[1], "60% 比25%更早发动")


static func frame_policy(t: TestCase, root: Window) -> void:
	t.begin("出征地图到战前用药、实战与回放")
	var c := Nodes._content()
	var kit := Nodes._kit(c)
	var found := Nodes._seed_with(c, &"battle", kit.items)
	var ch := c.chapter.duplicate() as ChapterDef
	ch.coaches = {}
	var p := Support.paths("med13")
	Support.cleanup("med13")
	var game = load(Nodes.GAME).instantiate()
	game.save_path = p.run
	game.meta_path = p.meta
	game.settings_path = p.settings
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [ch] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	var run := flow.begin(ch, kit, int(found.seed))
	var map = game.base()
	map.pick_spawn(int(found.entry))
	Support.skip_opening_pick(map, run)
	const Put := preload("res://tests/inventory/test_bag_effects_209.gd")
	run.board.clear()
	Put._put(run.board, c.items, &"bag_leather", Vector2i.ZERO)
	Put._put(run.board, c.items, &"knife", Vector2i.ZERO)
	var med := Put._put(run.board, c.items, &"salve", Vector2i.RIGHT)
	map.step(int(found.next))
	var pre = game.overlay()
	t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "正式战前屏")
	var button := pre.find_child("RemedyPolicy", true, false) as Button
	t.check(button.visible, "有药可选")
	button.pressed.emit()
	t.check(button.text.contains("60%"), "选提前治疗")
	t.check(pre.start_battle(), "开战")
	t.eq(flow.screen, GameFlow.Screen.BATTLE, "实战后到回放")
	var spec: CombatantSpec = run.events.last_battle.player
	t.eq((spec.item_of(med.uid).rules[0].trigger as OnResourceBelow).percent, 60, "结算使用本战值")
	t.eq(run.skills.remedy_percent, 0, "策略消费")
	t.eq((run.compile_player().item_of(med.uid).rules[0].trigger as OnResourceBelow).percent, 40, "下场原值")
	t.check(run.map.get_node(int(found.next)).is_visited(), "节点结算")
	flow.to_main_menu()
	game.queue_free()
	Support.cleanup("med13")
