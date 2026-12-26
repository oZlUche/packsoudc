## NIGHT-EVENT-01 只在夜里和天候里的六件事：每个选项各走一遍；条件不到不出现、一局最多一则；没抽到的局地图一个字不变；
## 接雨的板子每次都有全接住的摆法；下次来才生效的记得住
extends RefCounted

const PREFIX := "user://night_event_01"
const Guide := preload("res://core/run/star_guide.gd")
const M4 := preload("res://tests/run/test_map04_events.gd")
const E3 := preload("res://tests/run/test_event_more_03.gd")
const S := preload("res://core/run/sky_events.gd")
const B := preload("res://core/run/rain_buckets.gd")
const RUINS := &"free_mode"
const FORD := &"frozen_ford"
const LAMP := &"event_night_other_lamp"
const SHOP := &"event_night_sleeping_shop"
const STARS := &"event_night_count_stars"
const MAPS: Array[StringName] = [&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine", &"frozen_ford", &"tangled_wood", &"stranded_hulk"]


#region 工具
static func _flow() -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	for id in MAPS:
		f.meta.grant_unlock(StringName("main:%s" % id))
	f.skip_prologue()
	f.hunter_defs = {}
	return f


## 开一局真的图。[param share] = 这几则露面的机会
static func _begin(f: GameFlow, chapter: StringName, share: float, night := false, sky: StringName = &"", p_seed: int = 7) -> RunState:
	NodeTrial.leave(f)
	var c := f.chapter_of(chapter)
	var was := [c.old_event_share, c.hands_share, c.sky_event_share]
	c.old_event_share = 0.0     # 这两样先占普通事件点，这里只看这六则
	c.hands_share = 0.0
	c.sky_event_share = share
	f.next_night = night
	f.next_weather = sky
	f.meta.weather[String(chapter)] = ""
	var run := f.begin(c, f.loadout_of(&"standard"), p_seed, [] as Array[int], null, [], null, &"", 0, c.map_source.resolve(p_seed, &"").entry_ids[0])
	c.old_event_share = was[0]
	c.hands_share = was[1]
	c.sky_event_share = was[2]
	var lv := LevelModule.of(run)
	while lv != null and lv.pending() > 0:
		lv.pick(0)
	return run


static func _placed(run: RunState) -> Array:
	return run.map.node_ids().filter(func(id: int) -> bool: return S.ALL.has(StringName(String(run.map.get_node(id).content.get("event", "")))))


## 开一局，在脚下这个点弹出 [param event]
static func _meet(f: GameFlow, event: StringName, chapter: StringName = RUINS) -> RunState:
	var run := _begin(f, chapter, 0.0, S.NIGHT.has(event), {S.FOG: Weather.FOG, S.RAIN: Weather.RAIN}.get(event, &""))
	var at: int = run.map.node_ids().filter(func(id: int) -> bool: return EventChain._plain_event(run, run.map.get_node(id)))[0]
	run.travel.current_id = at
	run.travel.history.append(at)
	run.map.get_node(at).content["event"] = String(event)
	run.events.set_pending(run.map.get_node(at), run.events.def_by_id(event), &"event")
	return run


static func _try(t: TestCase, f: GameFlow, i: int) -> void:
	E3._try(t, f, i)


static func _has(run: RunState, id: StringName) -> bool:
	return BuffModule.of(run).has(id)


static func _say(f: GameFlow) -> String:
	return str(f.last_payload.get("detail", {}))


static func _spec_hp(run: RunState, content: Dictionary) -> int:
	return EnemyKit.spec_of(run.hooks.enemy_content(content), run.enemies, run.pool, run.items, true).max_hp


static func _foe(run: RunState) -> Dictionary:
	for id in run.map.node_ids():
		if EnemyKit.has_enemy(run.map.get_node(id).content):
			return run.map.get_node(id).content
	return {}
#endregion


static func run_content(t: TestCase) -> void:
	t.begin("NIGHT-EVENT-01 · 六则和接着的三屏都有中英文，没有剩下的占位符；写给以后的都有名字")
	var f := _flow()
	for event in S.ALL + ([&"event_night_other_pick", &"event_night_price_list", B.PICK] as Array[StringName]):
		var run := _meet(f, event)
		var def := run.events.pending_event()
		t.eq([def.options.size(), def.titles.has("en"), def.texts.has("en")], [{&"event_night_price_list": 4, S.CLEAR: 2}.get(event, 3), true, true], String(event))
		for i in def.options.size():
			for lang in ["", "en"]:
				var text := M4._label(run, i, lang)
				t.check(text != "" and not text.contains("{"), "选项：%s" % text)
	for id in [S.HIGH_LAMP, S.KNOCKED, S.COUNTED, S.EASY, &"eighth_step"]:
		t.check((f.buff_defs[id] as RunBuffDef).descriptions.has("en"), "%s 有英文" % id)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_place(t: TestCase) -> void:
	t.begin("NIGHT-EVENT-01 · 条件不到一定不出现，一局最多一则；没抽到的局地图一个字不变，抽到的只动一个点、走得到")
	var f := _flow()
	var ways := [[false, &"", [S.CLEAR]], [true, &"", S.NIGHT], [false, Weather.FOG, [S.FOG]], [false, Weather.RAIN, [S.RAIN]], [false, Weather.FAIR, []],
		[true, Weather.RAIN, S.NIGHT + ([S.RAIN] as Array[StringName])]]
	for m in MAPS.size():
		for w in ways.size():
			var way: Array = ways[w]
			var s := 1 + m + w * 3
			var off := JSON.parse_string(JSON.stringify(_begin(f, MAPS[m], 0.0, way[0], way[1], s).map.to_dict())) as Dictionary
			var run := _begin(f, MAPS[m], 1.0, way[0], way[1], s)
			var now := JSON.parse_string(JSON.stringify(run.map.to_dict())) as Dictionary
			var at := _placed(run)
			var tag := "%s 夜 %s 天候「%s」" % [MAPS[m], way[0], way[1]]
			t.check(at.size() <= 1, "%s：最多一则" % tag)
			if at.is_empty():
				t.eq(JSON.stringify(now), JSON.stringify(off), "%s：没放，一个字不变" % tag)
				continue
			t.check((way[2] as Array).has(StringName(String(run.map.get_node(at[0]).content["event"]))), "%s：放的是合条件的" % tag)
			var differ := range((now["nodes"] as Array).size()).filter(func(i: int) -> bool: return now["nodes"][i] != off["nodes"][i])
			t.eq([differ.size(), now["edges"] == off["edges"]], [1, true], "%s：只动那一个点" % tag)
			t.check(MapGenerator.reachable_from(run.map, [run.travel.current_id] as Array[int]).has(at[0]), "走得到")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_lamp(t: TestCase) -> void:
	t.begin("NIGHT-EVENT-01 · 另一盏灯：举高多看两步，原地耗时不减、走三步就没；遮住得铜油灯；走过去三件稀有挑一件")
	var f := _flow()
	var run := _meet(f, LAMP)
	var was := Night.light(run)
	_try(t, f, 0)
	t.eq(Night.light(run) - was, S.LAMP_REACH, "多照两步")
	t.eq(S._left(run, S.HIGH_LAMP), 3, "三步")
	run.stepped.emit(run.travel.current_id, &"wait")
	t.eq(S._left(run, S.HIGH_LAMP), 3, "原地耗时不算")
	for i in 3:
		run.stepped.emit(run.travel.current_id, &"step")
	t.eq([Night.light(run), _has(run, S.HIGH_LAMP)], [was, false], "三步以后变回去")
	run.board.remove(Night.lamp_on(run.board).uid)
	BuffModule.of(run).grant(S.HIGH_LAMP)
	t.eq(S.lamp_reach(run), 0, "灯不在包里，举高没用")
	run = _meet(f, LAMP)
	_try(t, f, 1)
	t.eq(E3._count(run, &"oil_lamp"), 1, "铜油灯一盏")
	run = _meet(f, LAMP)
	var clock := run.travel.clock.total
	_try(t, f, 2)
	t.eq(run.travel.clock.total - clock, 1, "一点钟")
	if f.screen != GameFlow.Screen.EVENT or run.events.pending_event() == null:
		f.resume()
	var ids := range(3).map(func(i: int) -> StringName: return EventRewards.frozen(run.events.pending_node(), StringName("other_lamp:%d" % i))[0])
	t.eq([ids.size(), ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], ids.all(func(id: StringName) -> bool: return run.items.get_def(id).rarity == 2)], [3, true, true], "三件稀有，各不相同")
	_try(t, f, 1)
	t.eq(E3._count(run, ids[1]), 1, "挑中的那件")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_shop(t: TestCase) -> void:
	t.begin("NIGHT-EVENT-01 · 打烊了：三件史诗九折买一件，钱不够买不了、可以再想想；敲门记到下次白天，头一家店便宜两成，只一次；扶门板回体力")
	var f := _flow()
	var run := _meet(f, SHOP)
	_try(t, f, 0)
	if run.events.pending_event() == null or f.screen != GameFlow.Screen.EVENT:
		f.resume()
	t.eq(run.events.pending_event().id, &"event_night_price_list", "看价目单")
	var node := run.events.pending_node()
	var first := run.items.get_def(EventRewards.frozen(node, &"price_list:0")[0])
	var price := roundi(ItemValue.of(first) * (1.0 - S.LIST_CUT / 100.0))
	t.eq(first.rarity, 3, "史诗")
	run.wallet.balance = price - 1
	t.check(E3.run_why(run, 0) != "", "差一金买不了")
	run.wallet.balance = price
	t.check(M4._label(run, 0, "").contains(str(price)), "写的价：%s" % M4._label(run, 0, ""))
	_try(t, f, 3)
	t.eq(run.events.pending_event().id, SHOP, "再想想：回到门口")
	_try(t, f, 0)
	_try(t, f, 0)
	t.eq([run.wallet.balance, E3._count(run, first.id)], [0, 1], "付的就是写的价，还是原来那件")
	run = _meet(f, SHOP)
	_try(t, f, 1)
	var flag := StringName(S.KNOCK_FLAG + String(RUINS))
	t.eq(f.meta.flag(flag), 1, "记住了")
	run = _begin(f, RUINS, 0.0, true)
	t.eq([_has(run, S.KNOCKED), f.meta.flag(flag)], [false, 1], "又是夜里来：不算，留着")
	run = _begin(f, FORD, 0.0)
	t.check(not _has(run, S.KNOCKED), "别的图不算")
	run = _begin(f, RUINS, 0.0)
	t.eq([_has(run, S.KNOCKED), f.meta.flag(flag)], [true, 0], "白天来这张图：便宜的在等着")
	f.save()
	f.continue_run()
	run = f.run
	t.check(_has(run, S.KNOCKED), "读档还在")
	var a := MapNode.new()
	var b := MapNode.new()
	run.hooks.shop_open(a)
	run.hooks.shop_open(b)
	t.eq([a.content.get(ShopSession.PRICE_KEY), b.content.has(ShopSession.PRICE_KEY), _has(run, S.KNOCKED)], [0.8, false, false], "头一家八折，第二家照常")
	t.check(not _has(_begin(f, RUINS, 0.0), S.KNOCKED), "只有一次")
	run = _meet(f, SHOP)
	run.vitality.current = 1
	_try(t, f, 2)
	t.eq(run.vitality.current, 2, "体力 +1")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_stars(t: TestCase) -> void:
	t.begin("NIGHT-EVENT-01 · 数星星的人：首领以前的点都看得见类型，读档还在；一件晶石；一起数得两场的经验")
	var f := _flow()
	var run := _meet(f, STARS)
	t.check(not Weather.hidden_ids(run).is_empty(), "夜里本来有看不清的")
	_try(t, f, 0)
	for again in 2:
		var hidden := run.map.node_ids().filter(func(id: int) -> bool: return Weather.hidden(run, id) or (run.map.get_node(id).type == &"random" and not run.map.get_node(id).is_visited() and NodeEvents.shown_type(run.map.get_node(id)) == &"random"))
		var core: int = run.map.node_ids().filter(func(id: int) -> bool: return run.map.get_node(id).type == &"core")[0]
		var past := S._behind(run.map, core, run.travel.current_id)
		t.check(hidden.all(func(id: int) -> bool: return past.has(id)), "首领以前没有看不清的，剩 %s" % [hidden])
		f.save()
		f.continue_run()
		run = f.run
	var seen := {}
	for s in 40:
		var n := MapNode.new()
		n.content_seed = s
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		seen[run.items.get_def((RewardPool.load_all()[&"fallen_stars"] as RewardPool).draw(run.items, RUINS, 0.5, 0, rng)[0]).rarity] = true
	t.eq([seen.size(), seen.keys().min(), seen.keys().max()], [3, 1, 3], "优良到史诗都抽得到")
	run = _meet(f, STARS)
	var star := EventRewards.frozen(run.events.pending_node(), &"star")[0]
	_try(t, f, 1)
	t.check(E3._count(run, star) == 1 and Names.of(run.items.get_def(star)).contains("晶"), "一件：%s" % star)
	run = _meet(f, STARS)
	var lv := LevelModule.of(run)
	var xp := lv.xp
	var clock := run.travel.clock.total
	_try(t, f, 2)
	t.check(absf(lv.xp - xp - lv.rules().battle_xp(&"battle") * 2 * lv.mult()) < 0.01, "两场普通战斗的经验")
	t.eq(run.travel.clock.total - clock, 2, "两点钟")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_fog(t: TestCase) -> void:
	t.begin("NIGHT-EVENT-01 · 雾里有人报数：三步不花钟，预览和真走一样；下一场头三秒命中不了；整局多看一步")
	var f := _flow()
	var run := _meet(f, S.FOG)
	_try(t, f, 0)
	f.resume()
	var path: Array[int] = []
	var at := run.travel.current_id
	for i in 5:
		var next := run.map.neighbors(at).filter(func(id: int) -> bool: return not path.has(id) and id != run.travel.current_id and run.map.get_node(id).type != &"junction")
		if next.is_empty():
			break
		at = next[0]
		path.append(at)
	t.check(path.size() >= 4, "找得到四步的路")
	var full := int(ActionPreview.of(run, path)[ActionPreview.ACTIONS])
	var one := MapNavigator.resolve_step(run.map, run.travel.current_id, path[0])
	t.eq(run.travel.cost_of(one), 0, "这一步不花")
	BuffModule.of(run).remove(S.COUNTED)
	var plain := int(ActionPreview.of(run, path)[ActionPreview.ACTIONS])
	var three := int(ActionPreview.of(run, path.slice(0, 3))[ActionPreview.ACTIONS])
	t.eq(full, plain - three, "只免头三步")
	BuffModule.of(run).grant(S.COUNTED)
	run.stepped.emit(run.travel.current_id, &"wait")
	t.eq(S.steps_given(run), 3, "原地耗时不算")
	var clock := run.travel.clock.total
	run.travel.apply(one)
	t.eq(run.travel.clock.total, clock, "真走也不花")
	run = _meet(f, S.FOG)
	_try(t, f, 1)
	t.check(_has(run, &"eighth_step"), "第八步")
	var early := _first_hurt(f, true)
	var usual := _first_hurt(f, false)
	t.check(early >= 3.0 and usual < 3.0, "平常 %.2f 秒挨第一下，这一场 %.2f 秒" % [usual, early])
	run = _meet(f, S.FOG)
	var sight := Weather.sight(run)
	_try(t, f, 2)
	t.eq(Weather.sight(run), sight + 1, "多看一步")
	f.save()
	f.continue_run()
	t.eq(Weather.sight(f.run), sight + 1, "读档还在")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


## 真打一场，第几秒头一回被对手的东西伤到
static func _first_hurt(f: GameFlow, step_eight: bool) -> float:
	NodeTrial.enter(f, {"kind": "battle", "id": "bruiser", "items": "shortsword", "strength": 1})
	if step_eight:
		BuffModule.of(f.run).grant(&"eighth_step")
	f.start_battle()
	var r := f.last_payload.get("result") as BattleResult
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"amount") > 0:
			return StatMath.to_float(e.time)
	return INF


static func run_rain(t: TestCase) -> void:
	t.begin("NIGHT-EVENT-01 · 接雨的：两百块板子都有全接住的摆法；五处 60 金，七处再挑一件稀有；罐子换两件药；补好屋顶能再休息一次")
	var f := _flow()
	var n := MapNode.new()
	for s in 200:
		n.content_seed = s
		var where := {}
		for c in B.leaks(n):
			where[c] = true
		t.check(where.size() == B.LEAKS and B.caught(n, B.solved(n)) == B.LEAKS and B.solved(n).item_count() == B.BUCKETS, "第 %d 块" % s)
	var run := _meet(f, S.RAIN)
	_try(t, f, 0)
	t.eq(f.screen, GameFlow.Screen.BUCKETS, "摆开了")
	var node := run.current_node()
	t.check(f.finish_buckets(B.empty_floor()) != "", "空着不能收工")
	t.check(f.hide_overlay() and not node.is_visited() and node.content.has("revisit_event"), "收起不算用过")
	run.events.handle(node)
	f._flush()
	_try(t, f, 0)
	var some := B.solved(node)
	some.remove(some.items()[0].uid)
	var got := B.caught(node, some)
	var purse := run.wallet.balance
	t.check(got in [5, 6] and f.finish_buckets(some) == "", "三只桶接住 %d 处，也能收工" % got)
	t.eq([run.wallet.balance - purse, node.is_visited(), run.events.pending_event()], [60, true, null], "60 金，没有别的")
	run = _meet(f, S.RAIN)
	_try(t, f, 0)
	node = run.current_node()
	purse = run.wallet.balance
	t.eq(f.finish_buckets(B.solved(node)), "", "全接住")
	t.eq([run.wallet.balance - purse, run.events.pending_event().id], [60, B.PICK], "60 金，再挑一件")
	f.save()
	f.continue_run()
	run = f.run
	var prize := EventRewards.frozen(run.events.pending_node(), &"rain_pick:2")[0]
	_try(t, f, 2)
	t.eq([run.items.get_def(prize).rarity, E3._count(run, prize)], [2, 1], "稀有的那件")
	run = _meet(f, S.RAIN)
	t.check(E3.run_why(run, 1) != "" and E3.run_why(run, 2) != "", "没有罐子、没有料")
	for id: StringName in [&"glazed_vase", &"clay_pot", &"linen_bolt"]:
		run.storage.admit(ItemInstance.create(run.items.get_def(id), 0))
	t.check(M4._label(run, 1, "").contains("陶罐") and M4._label(run, 2, "").contains("亚麻布卷"), "写着交哪一件")
	var had := run.storage.items().map(func(i: ItemInstance) -> int: return i.uid)
	_try(t, f, 1)
	var fresh := run.storage.items().filter(func(i: ItemInstance) -> bool: return not had.has(i.uid))
	t.eq([E3._count(run, &"clay_pot"), E3._count(run, &"glazed_vase"), fresh.size()], [0, 1, 2], "交最便宜的，得两件")
	t.check(fresh.all(func(i: ItemInstance) -> bool: return i.def.rarity == 0 and i.def.has_tag(&"remedy")), "同一稀有度的药")
	for r in range(4):
		t.check(not S.remedies(run.items, r).is_empty(), "%d 档有药" % r)
	run = _meet(f, S.RAIN)
	run.storage.admit(ItemInstance.create(run.items.get_def(&"linen_bolt"), 0))
	node = run.current_node()
	_try(t, f, 2)
	t.eq([E3._count(run, &"linen_bolt"), NodeEvents.effective_type(node), node.is_visited()], [0, &"rest", false], "成了休息点")
	run.vitality.current = 1
	f.resume()
	f.save()
	f.continue_run()
	run = f.run
	node = run.current_node()
	t.check(run.events.pending_event() != null, "接着就能休息")
	_try(t, f, 0)
	t.check(run.vitality.current > 1 and NodeEvents.rest_part_used(node, &"rest"), "回了体力，这一次用掉了")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_clear(t: TestCase) -> void:
	t.begin("NIGHT-EVENT-01 · 天气真好：体力和行动钟各多一点；下一场的对手生命少一成，战前写的就是打的，打完就没")
	var f := _flow()
	var run := _meet(f, S.CLEAR)
	run.vitality.current = 1
	var limit := CountdownModule.of(run).limit()
	_try(t, f, 0)
	t.eq([run.vitality.current, CountdownModule.of(run).limit() - limit], [2, 1], "体力 +1，行动钟 +1")
	run = _meet(f, S.CLEAR)
	var foe := _foe(run)
	var hp := _spec_hp(run, foe)
	var kept := JSON.stringify(foe)
	_try(t, f, 1)
	t.check(absf(_spec_hp(run, foe) / float(hp) - 0.9) < 0.005, "少一成")
	t.eq(JSON.stringify(foe), kept, "原来那份敌人没改")
	run.events.battle_finished.emit(run.current_node(), null, true)
	t.eq([_has(run, S.EASY), _spec_hp(run, foe)], [false, hp], "打完一场就没了")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


## CHK-1225-58、59：连着算几步的都用 [WalkAhead]，写的钟和真走一样
static func run_far_counts(t: TestCase) -> void:
	t.begin("NIGHT-EVENT-01 · 数星星、折返包、挎包只免那几步，校钟室欠的头两步还，进阶多扣：星路和日志袋写的钟，和画路、真走一样")
	var f := _flow()
	for s in 6:
		for kind: String in ["none", "counted", "backs", "fresh", "bell", "hard", "all"]:
			var run := _begin(f, RUINS, 0.0, false, &"", 20 + s)
			run.travel.arrival_gate = Callable()
			run.travel.on_node_event = Callable()
			run.travel.new_place_every = 0
			for i in 6:     # 先走出去几步，留下回头路
				var next := run.travel.available_moves().filter(func(id: int) -> bool: return not run.map.get_node(id).type in [&"core", &"extract"] and not run.travel.arrivals.has(id))
				if next.is_empty():
					break
				run.step_to(next[0])
			var used := [0]
			match kind:
				"counted":
					BuffModule.of(run).grant(S.COUNTED)
				"backs":
					run.travel.backs_given = func() -> int: return 2 - int(used[0])
					run.travel.back_spent = func() -> void: used[0] += 1
				"fresh":
					run.travel.new_place_every = 3
					run.travel.new_places = 2
				"bell":
					_owe(run)
				"hard":
					run.difficulty = f.difficulty_of(&"ascension_10")
				"all":
					run.difficulty = f.difficulty_of(&"ascension_10")
					_owe(run)
					BuffModule.of(run).grant(S.COUNTED)
			var plan := Guide.plan(run.travel, &"extract", -1, -1, Callable())
			if plan.is_empty():
				t.check(false, "种子 %d %s：没有路" % [s, kind])
				continue
			var path: Array[int] = []
			path.assign((plan["path"] as Array).slice(1))
			var told := ActionPreview.of(run, path)
			var drawn := int(told[ActionPreview.ACTIONS])
			var bag := PackBagModule.new()
			bag._run = run
			var least: Dictionary = bag._costs()
			var best := Guide._collect_paths(run.travel, int(plan["target"]), 1, Callable(), -1, run.map.get_node(int(plan["target"])))
			var short: Array[int] = []
			short.assign((best[0]["path"] as Array).slice(1))
			t.eq(int(least[int(plan["target"])]), int(ActionPreview.of(run, short)[ActionPreview.COUNTDOWN]), "种子 %d %s：日志袋写的是最省那条真扣的倒计时" % [s, kind])
			var from := run.travel.clock.total
			var left := CountdownModule.of(run).left()
			for id in path:
				run.step_to(id)
			t.eq([int(plan["cost"]), run.travel.clock.total - from, left - CountdownModule.of(run).left()], [drawn, drawn, int(told[ActionPreview.COUNTDOWN])], "种子 %d %s：星路写的、真走的都和画路一样" % [s, kind])


static func _owe(run: RunState) -> void:
	var bell := BellModule.new()
	run.install_module(bell)
	bell.parts = [2, 1] as Array[int]


## 星路找路改快以后，和老老实实把每条路走一遍挑出来的一样
static func run_far_same(t: TestCase) -> void:
	t.begin("星路找路：剪掉走不到的岔路，指的路和写的钟不变")
	var f := _flow()
	for s in 2:
		for kind: String in ["none", "every", "fresh", "climb"]:
			var run := _begin(f, &"thunder_ridge", 0.0, false, &"", 20 + s)
			run.travel.free_step_every = 3 if kind == "every" else 0
			run.travel.new_place_every = 3 if kind in ["fresh", "climb"] else 0
			if kind == "climb":     # 免费的一步也数新地方：来回走不会没完没了
				run.travel.climb_free = func(i: MoveIntent) -> bool: return (i.from_id + i.to_id) % 3 == 0
			var most := -1
			var best: Array[Dictionary] = []
			while best.is_empty() and most < 60:
				most += 1
				_every_way(run, [run.travel.current_id], WalkAhead.from(run.travel), most, best)
			most = floori(most * 1.3)
			best.clear()
			_every_way(run, [run.travel.current_id], WalkAhead.from(run.travel), most, best)
			t.check(best.size() > 0 and best.size() <= 48, "种子 %d %s：有路，也没多到要截断" % [s, kind])
			if best.is_empty():
				continue
			for way in best:
				way["fee_shortfall"] = 0
			Guide._sort_candidates(best)
			var plan := Guide.plan(run.travel, &"extract", -1, -1, Callable())
			t.eq([plan.get("path"), plan.get("cost")], [best[0]["path"], best[0]["cost"]], "种子 %d %s" % [s, kind])


static func _every_way(run: RunState, path: Array, walk: WalkAhead, most: int, out: Array[Dictionary]) -> void:
	var here: int = path.back()
	if run.map.get_node(here).type == &"extract" and path.size() > 1:
		out.append({"path": path, "cost": walk.actions(), "unvisited": Guide._path_unvisited(run.map, path)})
	for next in run.map.neighbors(here):
		var way := MapNavigator.resolve_step(run.map, here, next)
		if path.has(next) or way == null or way.kind != MoveIntent.STEP or run.map.get_node(next).type == &"core":
			continue
		var on := walk.copy()
		on.step(way)
		if on.actions() <= most:
			_every_way(run, path + [next], on, most, out)


## 岔路多的图上，以前走到一半就放弃，会说没有路
static func run_far_reach(t: TestCase) -> void:
	t.begin("星路找路：岔路多、有免费步时也找得完")
	var f := _flow()
	var run := _begin(f, &"clockwork_hourglass", 0.0, false, &"", 22)
	run.travel.free_step_every = 3
	t.check(not Guide.plan(run.travel, &"extract", 12, 0, Callable()).is_empty(), "时间够走到出口，指得出路")


## 时间只够走到、不够还校钟的出口，星路不再指过去
static func run_far_closes(t: TestCase) -> void:
	t.begin("CHK-1225-59 · 还了校钟就赶不上关门的出口，星路不指")
	var f := _flow()
	var run := _begin(f, RUINS, 0.0, false, &"", 21)
	for id in run.map.node_ids():
		run.map.get_node(id).content.erase("closes_at")
	var plan := Guide.plan(run.travel, &"extract", 99, -1, Callable())
	var cost := int(plan["cost"])
	t.eq(int(Guide.plan(run.travel, &"extract", cost + 1, -1, Callable()).get("cost", -1)), cost, "没欠：刚好赶得上")
	_owe(run)
	t.check(Guide.plan(run.travel, &"extract", cost + 1, -1, Callable()).is_empty(), "欠 3 点：赶不上，不指")
	t.eq(int(Guide.plan(run.travel, &"extract", cost + 4, -1, Callable()).get("cost", -1)), cost + 3, "多 3 点又赶得上，花的也多 3 点")
