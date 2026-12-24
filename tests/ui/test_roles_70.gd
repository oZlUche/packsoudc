extends RefCounted

const PickFixture := preload("res://tests/ui/test_panel_70.gd")
const S := preload("res://tests/run/flow_support.gd")
const Bundle := preload("res://core/run/scavenger_bundle.gd")
const Take := preload("res://tests/ui/test_roles_63.gd")


static func frame_launcher(t: TestCase, root: Window) -> void:
	for branch: String in ["salvo", "guard"]:
		t.begin("废料投射与%s" % branch)
		var prefix := "roles70_" + branch
		var game: Variant = PickFixture._start(t, root, prefix).game
		if game != null:
			_play(t, game, branch)
			game.free()
		S.cleanup(prefix)


static func _play(t: TestCase, game: Variant, branch: String) -> void:
	var f: GameFlow = game.flow
	var r := f.run
	var lv := LevelModule.of(r)
	var keys := ["launcher", "pressure", branch]
	for key in keys:
		var cid := StringName("card_scavenger_" + String(key))
		if key == "launcher":
			t.check(not lv.eligible(PickFixture.Guard) and not lv.eligible(PickFixture.Salvo), "前置未取")
		for i in 15:
			if lv.pending() <= 0:
				lv.gain(lv.rules().cost_at(lv.level()), &"test")
			if lv._next_is_qual() == lv.rules().is_qual(cid):
				break
			if not lv.offer().is_empty():
				lv.pick(0)
		Take._take(t, game, lv, cid)
	var bags := r.storage.items().filter(func(it): return it.def.id == &"scrap_launcher")
	t.eq(bags.size(), 1, "只发一个投射包")
	if bags.size() != 1:
		return
	var bag: ItemInstance = bags[0]
	t.check(ScavengerBattle.loaded(r.compile_player(true)).get("ammo", []).is_empty(), "在地面无效果")
	r.storage.remove(bag.uid)
	if not r.board.try_add(bag, false):
		t.check(false, "装上投射包")
		return
	t.check(not r.board.can_place_def(r.items.get_def(&"metal_clasp"), bag.origin, 0), "不收零件")
	var cloth := r.items.get_def(&"linen_bolt")
	var a := ItemInstance.create(cloth)
	var b := ItemInstance.create(cloth)
	var c := ItemInstance.create(cloth)
	t.check(r.board.place(a, bag.origin, 1), "装入布卷")
	t.check(r.board.place(b, bag.origin + Vector2i.RIGHT, 1), "第二摞")
	t.check(r.storage.admit(c) and Bundle.join(r, c, r.storage, a, r.board), "第一摞加一件")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "存退续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	for key in keys:
		t.eq(lv.count_of(StringName("card_scavenger_" + String(key))), 1, "续玩保留 " + String(key))
	t.check(not lv.eligible(PickFixture.Salvo if branch == "guard" else PickFixture.Guard), "分支互斥")
	var spec := r.compile_player(true)
	t.eq(ScavengerBattle.loaded(spec).get("mode", ""), branch, "进阶方向")
	if ScavengerBattle.loaded(spec).is_empty():
		return
	t.eq(ScavengerBattle.loaded(spec).ammo.size(), 2, "两摞")
	if ScavengerBattle.loaded(spec).ammo.size() != 2:
		return
	t.eq(ScavengerBattle.loaded(spec).ammo[0].damage, StatMath.from_float(27.6), "三格白料加压")
	lv.paused = true
	t.check(ScavengerBattle.loaded(r.compile_player(true)).get("ammo", []).is_empty(), "暂停")
	lv.paused = false
	var copy := preload("res://tests/run/test_p02_ledger.gd")._reload(r)
	copy.character = r.character
	var node := preload("res://tests/run/test_character_skills.gd")._battle_node(copy)
	if node != null:
		var fired: Array[int] = []
		copy.player_baseline = CombatantBaseline.with_hp(5000.0)
		copy.events.battle_finished.connect(func(_n: MapNode, res: BattleResult, _w: bool): fired.assign(res.fired))
		copy.events.fight_content(node, &"battle", node.content, null, 0)
		t.check(not fired.is_empty(), "实战发射")
		var remaining := RunResult.estimate(copy).carried.filter(func(it): return it.def.id == &"linen_bolt")
		t.eq(remaining.size() + fired.size(), 3, "战后实物守恒")
		var snap := copy.events.last_battle
		var replay := BattleSim.run(snap.player, snap.enemy, RandomNumberGenerator.new())
		t.check(BattleResult.from_dict(replay.to_dict()).fired.is_empty(), "回放反序列化不发核销凭据")
		t.eq(RunResult.estimate(copy).carried.filter(func(it): return it.def.id == &"linen_bolt").size(), remaining.size(), "重演不再扣料")
	else:
		t.check(false, "需要战斗点")
	copy.dispose()
	var expected := RunResult.estimate(r)
	t.eq(expected.carried.filter(func(it): return it.def.id == &"linen_bolt").size(), 3, "未发射全数带回")
	t.check(not expected.destinations.has(bag.uid), "临时包不进入结算")
	for id in [6, 7, 16, 22, 21]:
		if not f.step_to(id):
			t.check(false, "移动至 %s" % id)
			return
		for j in 20:
			if not GameFlow.is_overlay(f.screen) or (id == 21 and f.screen == GameFlow.Screen.EVENT):
				break
			if f.screen == GameFlow.Screen.LOOT:
				f.discard_loot()
			elif f.screen == GameFlow.Screen.EVENT and r.events.pending_event() != null:
				f.choose_event(r.events.pending_event().options.size() - 1)
			else:
				S.settle_one(f)
	if not f.extract():
		t.check(false, "实际撤离")
		return
	var result := f.result
	t.check(result.is_extracted(), "实际撤离成功")
	t.check(not result.destinations.has(bag.uid), "实际撤离不发临时包")
	t.eq(result.carried.filter(func(it): return it.def.id == &"linen_bolt").size(), 3, "实际撤离保留三件布卷")
