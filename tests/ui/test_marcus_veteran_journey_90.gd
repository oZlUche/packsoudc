extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Pick := preload("res://tests/ui/test_roles_80.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")
const Skills := preload("res://tests/run/test_character_skills.gd")
const CARD := &"card_marcus_veteran"


static func frame_veteran(t: TestCase, root: Window) -> void:
	t.begin("久经沙场正式出征、胜利去重、晚选与续玩")
	const PREFIX := "marcus_veteran_90"
	Support.cleanup(PREFIX)
	var game: Variant = Setup._game(root, PREFIX, false)
	_play(t, game)
	game.free()
	Support.cleanup(PREFIX)


static func _play(t: TestCase, game: Variant) -> void:
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	preload("res://tests/run/p04_formal.gd").hold_later_enemies(flow.enemies)     # 固定种子：后来才进池的敌人先拿掉
	flow.meta.funds = 300
	flow.meta.grant_unlock(&"ascension_3")
	flow.show_meta()
	flow.new_run()
	var setup: Variant = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	var index: int = setup._characters.find(flow.character_of(&"marcus"))
	t.check(index >= 0, "可选马库斯")
	if index < 0:
		return
	setup.choose_character(index)
	setup.choose_preset(-1)
	setup.show_page(1)
	setup.set_carry_funds(100)
	setup.show_page(2)
	setup.choose_scale(&"small")
	setup.choose_difficulty(3)
	setup.set_run_seed(2)
	setup._sync_preview()
	if not setup.pick_spawn(5) or not Support.depart(setup):
		t.check(false, "正式出征")
		return
	var run := flow.run
	var level := LevelModule.of(run)
	Support.skip_opening_pick(game.base(), run)
	var veteran := MarcusVeteranModule.of(run)
	if veteran == null:
		t.check(false, "正式自由模式安装敌种记录")
		return
	var node := Skills._battle_node(run)
	if node == null:
		t.check(false, "找到实际敌种的遭遇点")
		return
	var knife := ItemInstance.create(run.items.get_def(&"knife"))
	t.check(run.board.try_add(knife), "装备可用匕首")
	var content := node.content.duplicate(true)
	content[EnemyKit.HP_MULT] = 0.001
	t.check(run.events.fight_content(node, &"battle", content, null, 0), "正常结算胜利")
	Support.settle(flow)
	t.eq(veteran.total_pct(), 2, "未拿牌也记录普通敌种")
	t.check(run.events.fight_content(node, &"elite", content, null, 0), "同敌种另一次胜利")
	Support.settle(flow)
	t.eq(veteran.total_pct(), 2, "同敌种换成精英也只算首次")
	var initial_hp := run.compile_player().max_hp
	Pick._take(t, game, level, CARD)
	# 升至质变位时也领了普通牌，单独隔离本牌来核对生命加成。
	var prior_cards := level.taken.duplicate()
	level.taken.erase(String(CARD))
	var control_hp := run.compile_player().max_hp
	level.taken = prior_cards
	var base := float(run.player_baseline.base_stats[BattleStats.MAX_HP])
	var expected_hp := control_hp + StatMath.from_float(base * 0.02)
	t.eq(run.compile_player().max_hp, expected_hp, "晚选兑现先前战果")
	t.check(run.events.fight_content(node, &"battle", content, null, 0), "持牌后的正式战斗")
	var used := run.events.last_battle.get("player") as CombatantSpec
	t.eq(used.max_hp if used != null else 0, expected_hp, "正式开战使用成长后的生命")
	Support.settle(flow)
	if not flow.save_and_quit() or not flow.continue_run():
		t.check(false, "存退续玩")
		return
	run = flow.run
	level = LevelModule.of(run)
	veteran = MarcusVeteranModule.of(run)
	t.eq(level.count_of(CARD), 1, "读回持牌")
	t.eq(veteran.total_pct(), 2, "读档保留敌种且不重算")
	t.eq(run.compile_player().max_hp, expected_hp, "生命上限保持")
	level.paused = true
	t.eq(run.compile_player().max_hp, initial_hp, "暂停时无生命加成")
	level.paused = false
	t.eq(run.select_faith(&"skill"), "", "走正式改信入口")
	t.eq(run.compile_player().max_hp, control_hp, "改信暂停收益")
	t.eq(veteran.total_pct(), 2, "改信保留敌种")
	t.eq(run.select_faith(&""), "", "恢复无信")
	t.eq(run.compile_player().max_hp, expected_hp, "恢复无信后按原记录生效")
	Pick._take(t, game, level, &"card_marcus_relay")
	Pick._take(t, game, level, &"card_marcus_relay_rotation")
	var combined := run.compile_player()
	t.eq(MarcusBattle.of(combined).team.get("rotation_relay", 0), 1, "同趟持有久经沙场时可启用轮番上阵")
	prior_cards = level.taken.duplicate()
	level.taken.erase(String(CARD))
	control_hp = run.compile_player().max_hp
	level.taken = prior_cards
	t.eq(combined.max_hp - control_hp, StatMath.from_float(base * 0.02), "两牌同时生效时只读取原敌种记录")
	Roles._extract(t, game, flow)
