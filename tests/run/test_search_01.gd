## SEARCH-01 架子、枯井、兽窝：换掉两成普通搜索点且别的点不变；三种各走完每一支；断绳、惊醒的概率和写的一样；读档不能重来
extends RefCounted

const GamblerTable := preload("res://core/run/roles/gambler_table.gd")
const PrivateServices := preload("res://core/run/roles/private_services.gd")


static var _last: GameFlow = null


static func _at(spot: String, seed_value := 1, more := {}) -> GameFlow:
	if _last != null:
		NodeTrial.leave(_last)
	var f := NodeTrial.new_flow("user://test_search_01")
	_last = f
	var spec := {"kind": "search", "spot": spot, "seed": seed_value}
	spec.merge(more, true)
	var why := NodeTrial.enter(f, spec)
	assert(why == "", why)
	return f


static func _node(f: GameFlow) -> MapNode:
	return f.run.current_node()


static func _state(f: GameFlow) -> Dictionary:
	return PuzzleSpot.state(_node(f))


static func _names(box: ItemContainer) -> Array:
	var out := NodeTrial.names_in(box)
	out.sort()
	return out


static func _ground(f: GameFlow) -> Array:
	return _names(f.run.storage)


## 当成已经动过 [param n] 手
static func _set_hand(st: Dictionary, n: int) -> void:
	st["layer"] = n
	st["taken"] = range(n)


## 换这个点的种子：第 [param bad] 手（从 0 数）出事、前面都没事；4 = 一直没事
static func _rig(f: GameFlow, bad: int) -> GameFlow:
	var st := _state(f)
	for s in 2000:
		_node(f).content_seed = s
		var hit := 0
		while hit < 5:
			_set_hand(st, hit)
			if f.run.events.spot_goes_wrong(_node(f)):
				break
			hit += 1
		_set_hand(st, 0)
		if hit == bad:
			break
	return f


static func _saved(f: GameFlow) -> GameFlow:
	f.save()
	var g := NodeTrial.new_flow("user://test_search_01_b")
	g.save_path = f.save_path
	g.meta = f.meta
	g.hunter_defs = {}
	return g if g.continue_run() else null


static func run_place(t: TestCase) -> void:
	t.begin("SEARCH-01 主图上约两成普通搜索点换掉，没换的逐种子不变；没有野兽的点不出兽窝")
	var f := NodeTrial.new_flow("user://test_search_01")
	f.skip_prologue()
	f.playtest_all_characters = true
	var total := 0
	var changed := 0
	var kinds := {}
	for id: StringName in [&"free_mode", &"clockwork_hourglass", &"frozen_ford", &"sunken_mine", &"tangled_wood", &"thunder_ridge"]:
		var chapter := f.chapter_of(id)
		t.check(absf(chapter.spot_share - 0.2) <= 0.001, "%s：两成" % id)
		f.meta.grant_unlock(StringName("main:%s" % id))
		if chapter.line_share > 0.0:     # LINE-01 另抽一回，这里只比搜索点小棋盘
			chapter = chapter.duplicate() as ChapterDef
			chapter.line_share = 0.0
		var plain := chapter.duplicate() as ChapterDef
		plain.spot_share = 0.0
		for s in range(1, 7):
			var maps: Array[MapGraph] = []
			for c: ChapterDef in [plain, chapter]:
				var run := f.begin(c, null, s, [] as Array[int], f.characters_for(c)[0])
				if run.travel == null or run.travel.current_id < 0:
					f.pick_spawn(run.map.entry_ids[0])
				maps.append(run.map)
			var same := true
			for nid in maps[0].node_ids():
				var a := maps[0].get_node(nid)
				var b := maps[1].get_node(nid)
				total += int(a.type == &"search" and not ResourceNodes.is_resource(a))
				var kind := PuzzleSpot.kind_of(b)
				var left := b.content.duplicate(true)
				left.erase(PuzzleSpot.KEY)
				same = same and a.type == b.type and a.content_seed == b.content_seed and JSON.stringify(a.content) == JSON.stringify(left)
				if kind != "":
					changed += 1
					kinds["%s %s" % [id, kind]] = 1
					t.check(b.type == &"search", "换的是搜索点")
					t.check(nid not in [f.run.hourglass_station_node, f.run.guardian_rack_node, f.run.clock_vent_node, f.run.magus_lamp_node], "首领机关所在的点不换")
					if kind == PuzzleSpot.DEN:
						t.check(not PuzzleSpot.beasts(f.run.pool, f.enemies, b).is_empty(), "%s：兽窝里有野兽可睡" % id)
			t.check(same, "%s 种子 %d：除了换的那几个，整张图没变" % [id, s])
	var share := float(changed) / maxf(1.0, total)
	print("  换掉 %d / %d = %.3f %s" % [changed, total, share, kinds.keys()])
	t.check(share > 0.12 and share < 0.26, "份额约两成：%.3f" % share)
	NodeTrial.leave(f)


static func run_shelf(t: TestCase) -> void:
	t.begin("SEARCH-01 架子：六个影子，保底一件高三档、一件最普通的材料、其余高一档；拿四件各花一步，落在脚下；科技多拿一件")
	var f := _at(PuzzleSpot.SHELF, 3)
	t.eq(f.screen, GameFlow.Screen.SPOT, "站上去就开架子")
	var ids: Array = _state(f)["items"]
	t.eq(ids.size(), 6, "六件")
	var usual := 0
	var floors := SearchSession.floor_for(_node(f), f.run.node_rules.search, f.run.difficulty)
	if not floors.is_empty():
		usual = floors.max()
	var plain := PuzzleSpot.plain_materials(f.run.node_rules.search, f.items)
	for s in range(1, 13):
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var six := PuzzleSpot.items_of(PuzzleSpot.SHELF, f.run.node_rules.search, f.items, 0.0, _node(f), [1, 0] as Array[int], rng)
		t.check(six.any(func(id): return f.items.get_def(id).rarity >= 4), "下限 1 的点：一定有一件 4 档以上")
		t.check(six.filter(func(id): return plain.has(id)).size() >= 1, "一件最普通的材料")
		t.check(six.filter(func(id): return f.items.get_def(id).rarity >= 2).size() >= 5, "其余的高一档")
	t.check(ids.any(func(id): return f.items.get_def(StringName(id)).rarity >= mini(PuzzleSpot.TOP, usual + 3)), "这一局的架子也有高三档的")
	var before := f.run.travel.clock.total
	var ground := _ground(f)
	var searches := f.run.events.searches_total()
	for k in 4:
		t.check(f.spot_act(PuzzleSpot.TAKE, k), "拿第 %d 件" % k)
		t.eq(f.run.travel.clock.total, before + k + 1, "一件一步")
		t.eq(f.screen, GameFlow.Screen.SPOT, "还在架子前")
		if k == 0:
			t.check(not f.spot_act(PuzzleSpot.TAKE, 0), "同一件不能拿两次")
			var g := _saved(f)
			t.check(g != null and _state(g)["items"] == ids and _state(g)["taken"].size() == 1, "读档：还是那六件，拿走的还是拿走了")
			if g != null:
				NodeTrial.leave(g)
	var want := ground + ids.slice(0, 4)
	want.sort()
	t.eq(_ground(f), want, "拿的四件就是架子上那四件，在脚下")
	t.eq(f.run.events.searches_total(), searches + 4, "每件算搜了一次")
	t.eq(f.run.tally["searches"], 1, "同一个点只算搜过一个")
	t.check(_node(f).is_visited() and not f.spot_act(PuzzleSpot.TAKE, 4), "拿满就完了")
	f.resume()
	t.eq(f.screen, GameFlow.Screen.MAP, "回地图")
	t.eq(PuzzleSpot.takes_left(_node(_at(PuzzleSpot.SHELF)), 1), 5, "多搜一次的科技：多拿一件")
	NodeTrial.leave(f)


static func run_well(t: TestCase) -> void:
	t.begin("SEARCH-01 枯井：逐层看、桶 3×4 能换着装；提上来归自己；绳子断了全没，井也完了")
	var f := _rig(_at(PuzzleSpot.WELL), 4)
	var ground := _ground(f)
	t.check(not f.well_raise(), "没放下去之前没得提")
	var kept := []
	for n in range(1, 5):
		t.check(f.spot_act(PuzzleSpot.LOWER), "放到第 %d 层" % n)
		t.eq(PuzzleSpot.layer(_node(f)), n, "第 %d 层" % n)
		var found := PuzzleSpot.box(_node(f), "found", f.items)
		var bucket := PuzzleSpot.box(_node(f), "bucket", f.items)
		t.check(found.item_count() > 0, "这一层有东西")
		t.eq(_names(bucket), kept, "桶里的跟着下来")
		if n > 1:
			for inst in bucket.items().duplicate():
				InventoryService.transfer_auto(bucket, inst.uid, found)     # 换掉
		for inst in found.items().duplicate():
			InventoryService.transfer_auto(found, inst.uid, bucket)
		t.eq(bucket.size, Vector2i(3, 4), "桶就十二格")
		PuzzleSpot.keep_boxes(_node(f), found, bucket)
		kept = _names(bucket)
	t.check(not f.spot_act(PuzzleSpot.LOWER), "四层到底")
	t.check(f.well_raise(), "提上来")
	var want := ground + kept
	want.sort()
	t.eq(_ground(f), want, "桶里的都在脚下，没装的没有")
	t.check(_node(f).is_visited() and f.screen == GameFlow.Screen.MAP, "井完了，回地图")
	for bad in [1, 2]:
		f = _rig(_at(PuzzleSpot.WELL), bad)
		ground = _ground(f)
		for n in bad:
			f.spot_act(PuzzleSpot.LOWER)
			var found := PuzzleSpot.box(_node(f), "found", f.items)
			var bucket := PuzzleSpot.box(_node(f), "bucket", f.items)
			InventoryService.transfer_all(found, bucket)
			PuzzleSpot.keep_boxes(_node(f), found, bucket)
		var g := _saved(f)
		t.check(g != null and g.run.events.spot_goes_wrong(_node(g)), "读档：该断的还是断")
		if g != null:
			NodeTrial.leave(g)
		t.check(f.spot_act(PuzzleSpot.LOWER), "再放一层")
		t.eq([f.last_payload.get("what"), _node(f).is_visited(), _ground(f)], [&"broke", true, ground], "断了：什么也没拿到，井完了")
	NodeTrial.leave(f)


static func run_den(t: TestCase) -> void:
	t.begin("SEARCH-01 兽窝：五件看得见，第一件一定没事；醒了打一场野兽，打赢剩下的全归自己，打输只留拿到的")
	var f := _rig(_at(PuzzleSpot.DEN), 5)
	var ids: Array = _state(f)["items"]
	t.eq([ids.size(), PuzzleSpot.wake_chance(_node(f))], [5, 0.0], "五件，第一件不会醒")
	var ground := _ground(f)
	for k in 5:
		t.check(f.spot_act(PuzzleSpot.TAKE, k), "拿")
		t.check(absf(PuzzleSpot.wake_chance(_node(f)) - PuzzleSpot.WAKE[mini(k + 1, 4)]) <= 0.001, "下一件的概率")
	var want := ground + ids
	want.sort()
	t.eq([_ground(f), _node(f).is_visited()], [want, true], "没醒：五件都拿到")
	for win in [true, false]:
		f = _rig(_at(PuzzleSpot.DEN, 1, {} if win else {"items": "salve"}), 1)
		ids = _state(f)["items"]
		ground = _ground(f)
		f.spot_act(PuzzleSpot.TAKE, 2)
		f.spot_act(PuzzleSpot.TAKE, 0)
		t.eq(f.screen, GameFlow.Screen.PREBATTLE, "第二件惊醒，马上开打")
		var foe := f.enemies.enemy(StringName(String(f.run.events.pending_battle["content"]["enemy"])))
		t.check(foe.species == &"beast" and String(foe.id) == String(_state(f)["foe"]), "就是睡着的那只野兽")
		var got := ground + [ids[2], ids[0]]
		got.sort()
		t.eq(_ground(f), got, "拿到手的在脚下")
		var hp := f.run.vitality.current
		if win:
			f.run.events.smite_pending_battle()
			f._flush()
		else:
			f.run.board.clear()
			f.start_battle()
			t.check(not f.run.events.last_battle.is_empty() and f.last_payload.get("won") == false, "空手：输了")
		if win:
			want = ground + ids
			want.sort()
			t.check(want.all(func(id): return _ground(f).count(id) >= want.count(id)), "赢了：剩下的三件也在脚下")
		else:
			t.eq([_ground(f), f.run.vitality.current], [got, hp], "输了：剩下的没有，拿到的还在；和搜索遇敌一样不扣体力")
		t.check(_node(f).is_visited(), "窝完了")
		var seen := false
		for i in 6:
			seen = seen or (f.screen == GameFlow.Screen.SPOT and f.last_payload.get("what") == &"won")
			if f.screen == GameFlow.Screen.LOOT:
				f.discard_loot()
			elif f.screen == GameFlow.Screen.EVENT:
				f.choose_event(0)
			elif f.screen != GameFlow.Screen.MAP:
				f.resume()
		t.eq([seen, f.screen], [win, GameFlow.Screen.MAP], "赢了给看一眼剩下的，最后回地图")
	NodeTrial.leave(f)


static func run_luck(t: TestCase) -> void:
	t.begin("SEARCH-01 写的概率和真断、真醒的比例差不过 3 个百分点")
	for spot: String in [PuzzleSpot.WELL, PuzzleSpot.DEN]:
		var f := _at(spot)
		var node := _node(f)
		for k in 4:
			_set_hand(_state(f), k)
			var said := PuzzleSpot.rope_chance(node) if spot == PuzzleSpot.WELL else PuzzleSpot.wake_chance(node)
			var bad := 0
			for s in 2000:
				node.content_seed = hash([s, "luck"])
				bad += int(f.run.events.spot_goes_wrong(node))
			t.check(absf(bad / 2000.0 - said) <= 0.03, "%s 第 %d 手" % [spot, k + 1])
		NodeTrial.leave(f)


static func run_others(t: TestCase) -> void:
	t.begin("SEARCH-01 别的规则：不开搜索的赌局、不卖情报、攒着的「多搜一次」留给下一个点；改了类型就不是了；试用台会走")
	var f := _at(PuzzleSpot.SHELF)
	var node := _node(f)
	t.check(not GamblerTable._is_search(node), "不开搜索的赌局")
	t.check(not PrivateServices.intel_nodes(f.run).has(node.id), "不卖情报")
	var lv := LevelModule.of(f.run)
	lv.pending_searches = 1
	f.spot_act(PuzzleSpot.TAKE, 0)
	t.eq(lv.pending_searches, 1, "攒着的还在")
	t.check(f.hide_overlay() and f.screen == GameFlow.Screen.MAP and f.reopen_node() and f.screen == GameFlow.Screen.SPOT, "先收起，站着再打开")
	f.run.events.retype(node, &"rest")
	t.check(PuzzleSpot.state(node).is_empty(), "改造成别的点：架子没了")
	for spot in PuzzleSpot.KINDS:
		f = _at(spot, 5)
		var rows := NodeTrial.play(f)
		t.check(not rows.is_empty() and not rows.any(func(r): return r.has("stuck") or r["screen"] == "没走完"), "试用台走完 %s" % spot)
	t.check(NodeTrial.refusal(f, {"kind": "search", "spot": "cave"}) != "", "写错种类会说")
	NodeTrial.leave(f)
