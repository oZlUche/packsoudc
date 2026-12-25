## WAGON-01 旧驿道的货车：三个点都挑得出来、位置合规矩；接活 → 打赢 → 装车轴 → 等够了 → 随时坐车离开，东西全带走、不收钱；
## 没接活先打赢也算；存读不丢；别的图不再有货车；试用台能直接试
extends RefCounted

const PREFIX := "user://test_wagon_01"
const ROAD := &"post_road"


## 【构造】人直接站到点上，这个点的事已经了结
static func stand(r: RunState, id: int) -> void:
	r.events.pending = {}
	r.events.pending_battle = {}
	r.travel.current_id = id
	r.map.get_node(id).state = MapNode.State.VISITED


static func _begin(f: GameFlow, id: StringName, p_seed: int, scale: StringName) -> RunState:
	NodeTrial.leave(f)
	var c := f.chapter_of(id)
	return f.begin(c, null, p_seed, [] as Array[int], f.characters_for(c)[0], [], f.available_difficulties()[0], scale, 0, c.map_source.resolve(p_seed, scale).entry_ids[0])


static func _flow() -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	f.skip_prologue()
	f.playtest_all_characters = true
	for c in f.chapters:
		f.meta.grant_unlock(StringName("main:" + String(c.id)))
	return f


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_spots(t: TestCase) -> void:
	t.begin("WAGON-01 · 三个点：每局都有，驿站挨着出生点，抢匪和车场不在一处；只有一处撤离点、要付钱；别的图没有货车")
	var f := _flow()
	for i in 24:
		var p_seed: int = [4, 24][i] if i < 2 else 100 + i     # 4、24：小图的中间几层没有普通战斗
		var r := _begin(f, ROAD, p_seed, [&"small", &"medium", &"large"][0 if i < 2 else i % 3])
		var m := WagonModule.of(r)
		t.not_null(m, "种子 %d 有货车" % p_seed)
		if m == null:
			continue
		var post := r.map.get_node(m.spots[WagonModule.POST])
		var foe := r.map.get_node(m.spots[WagonModule.FOE])
		var yard := r.map.get_node(m.spots[WagonModule.YARD])
		t.check(r.map.neighbors(r.travel.current_id).has(post.id), "驿站在出生点隔壁")
		t.check(foe.id != yard.id and foe.id != post.id and yard.id != post.id, "三个不同的点")
		t.check(foe.type in [&"battle", &"elite"] and EnemyKit.has_enemy(foe.content), "抢匪是一场战斗")
		t.check(post.type == &"rest" and yard.type == &"rest", "驿站、车场都能歇脚")
		var exits := r.map.node_ids().filter(func(id: int) -> bool: return r.map.get_node(id).type == &"extract")
		t.check(exits.size() == 1 and PaidExtracts.fee_of(r.map.get_node(exits[0])) > 0, "一处付费撤离点")
	for id: StringName in [&"free_mode", &"sunken_mine"]:
		t.check(WagonModule.of(_begin(f, id, 5, &"medium")) == null, "%s 没有货车" % id)
	_done(f)


static func run_trip(t: TestCase) -> void:
	t.begin("WAGON-01 · 从接活到坐车走：顺序不能跳；等的时候可以走开；到点以后随时能走；存读不丢；全带走、不收钱")
	var f := _flow()
	t.eq(NodeTrial.enter(f, {"kind": "wagon", "items": "shortsword, knife", "coins": 40}), "", "试用台进得去")
	f.resume()
	stand(f.run, NodeTrial.TARGET)
	f._go(GameFlow.Screen.MAP)
	var r := f.run
	r.player_baseline = CombatantBaseline.with_hp(100000)
	var m := WagonModule.of(r)
	t.check(not WaysOutText.wagon_tags(m).has(int(m.spots["foe"])), "没接活不标抢匪")
	t.eq(f.wagon_act(), "take", "接活")
	t.check(WaysOutText.wagon_tags(m).has(int(m.spots["foe"])), "接了就标")
	t.eq(f.wagon_act(), "", "不能接两次")
	stand(r, m.spots["yard"])
	t.eq(f.wagon_act(), "", "没有车轴装不了")
	stand(r, NodeTrial.TARGET)
	t.check(f.step_to(m.spots["foe"]), "去找抢匪")
	var guard := 0
	while f.screen != GameFlow.Screen.MAP and guard < 12:
		NodeTrial._play_one(f, [] as Array[int])
		guard += 1
	t.check(m.won, "打赢了，拿回车轴")
	stand(r, m.spots["yard"])
	t.eq(f.wagon_act(), "start", "装上")
	t.eq(m.left(), 6, "还要 6")
	t.eq(f.wagon_act(), "", "还不能走")
	r.travel.clock.spend(2)
	f.save()
	t.check(f.continue_run(), "退出再进")
	r = f.run
	m = WagonModule.of(r)
	t.eq([m.taken, m.won, m.left()], [true, true, 4], "做到哪一步都记着")
	stand(r, m.spots["yard"] + 1)
	r.travel.clock.spend(9)
	t.check(m.left() == 0 and not m.can_leave(), "人不在车场不能走，车一直等着")
	stand(r, m.spots["yard"])
	var had := r.board.item_count() + r.storage.items().size()
	var coins := r.wallet.balance
	t.eq(f.wagon_act(), "leave", "坐车离开")
	t.check(f.screen == GameFlow.Screen.RESULT and f.result.is_extracted() and f.result.reason == WagonModule.REASON, "算成功撤离")
	t.eq([f.result.carried.size(), f.result.balance], [had, coins], "东西全带走，不收钱")
	t.check(not f.result.boss_cleared, "不算击败首领")
	_done(f)


static func run_early(t: TestCase) -> void:
	t.begin("WAGON-01 · 没接活先打赢：接了直接去装；输了不算")
	var f := _flow()
	NodeTrial.enter(f, {"kind": "wagon"})
	f.resume()
	stand(f.run, NodeTrial.TARGET)
	var m := WagonModule.of(f.run)
	m._on_battle(f.run.map.get_node(m.spots["foe"]), null, false)
	t.check(not m.won, "输了没有车轴")
	m._on_battle(f.run.map.get_node(m.spots["foe"]), null, true)
	stand(f.run, m.spots["yard"])
	t.check(not m.can_start(), "还没找过车夫")
	stand(f.run, NodeTrial.TARGET)
	t.check(m.take(), "接活")
	stand(f.run, m.spots["yard"])
	t.check(m.can_start(), "直接能装")
	_done(f)


static func run_one_chance(t: TestCase) -> void:
	t.begin("WAGON-01 · 只有一次机会：输了或躲开以后不标抢匪，车场写明走不了，也不能再接活；还没了结的不算")
	var f := _flow()
	NodeTrial.enter(f, {"kind": "wagon"})
	f.resume()
	stand(f.run, NodeTrial.TARGET)
	var m := WagonModule.of(f.run)
	var foe := f.run.map.get_node(m.spots["foe"])
	t.check(m.take(), "接活")
	m._on_battle(foe, null, false)
	t.check(not m.lost() and WaysOutText.wagon_tags(m).has(foe.id), "点还没了结：照旧标着")
	foe.state = MapNode.State.VISITED
	t.check(m.lost(), "了结了又没打赢 = 没机会了")
	var tags := WaysOutText.wagon_tags(m)
	t.check(not tags.has(foe.id), "抢匪不标了")
	t.eq(tags[int(m.spots["yard"])], WaysOutText.tx("yard_lost"), "车场写明走不了")
	m.taken = false
	t.check(not m.can_take(), "没接活就输了：不能再接")
	t.eq(WaysOutText.wagon_tags(m)[int(m.spots["post"])], WaysOutText.tx("post"), "驿站不再写在等人")
	m.won = true
	t.check(not m.lost() and m.can_take(), "打赢了的照旧能接")
	_done(f)
