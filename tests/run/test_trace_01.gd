## TRACE-01 修好了就一直在：坏着的地方每局占一处事件点；材料分次交、读档不重复扣；修好以后六处各自的变化；六处齐了陈列室有木牌
extends RefCounted

const FS := preload("res://tests/run/flow_support.gd")
const E := preload("res://tests/run/test_events_303.gd")
const PREFIX := "trace_01"


static func _flow(done: Array = []) -> GameFlow:
	var c: TestSupport.Content = E._content()
	var f: GameFlow = FS.flow(c, PREFIX)
	f.chapters = GameFlow.load_chapters()
	for id: StringName in MendedPlaces.PLACES:
		f.meta.grant_unlock(StringName("main:%s" % id))
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	f.meta.set_flag(BorrowedUmbrella.CLOSED)     # CHAIN-03 也顶普通事件，这里不让它来
	for id: StringName in done:
		_finish(f.meta, id)
	return f


static func _finish(meta: MetaState, id: StringName) -> void:
	meta.mended[String(id)] = {"given": MendedPlaces.PLACES[id]["needs"].map(func(n: Dictionary) -> int: return n["n"]), "run": "", "put": [], "day": "2026-12-24"}


static func _begin(f: GameFlow, chapter: StringName, p_seed: int = 7) -> RunState:
	var c := f.chapter_of(chapter)     # 和出征页一样：先挑好出生点再出发，地图事件在落位之后放
	var share := c.old_event_share
	var sky := c.sky_event_share
	c.sky_event_share = 0.0     # NIGHT-EVENT-01：同上
	c.old_event_share = 0.0     # EVENT-MORE-03 也顶普通事件，两样一起抽就分不清是谁改的点
	var run := f.begin(c, null, p_seed, [] as Array[int], null, [], null, &"", 0, c.map_source.resolve(p_seed, &"").entry_ids[0])
	c.old_event_share = share
	c.sky_event_share = sky
	if run != null and run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	var lv := LevelModule.of(run)
	while lv != null and lv.pending() > 0:
		lv.pick(0)
	return run


static func _broken_at(run: RunState) -> Array[int]:
	var out: Array[int] = []
	for id in run.map.node_ids():
		if String(run.map.get_node(id).content.get("event", "")).begins_with("event_mend"):
			out.append(id)
	return out


## 在 [param run] 的图上，从出生点走得到的免费或付费撤离点有几个
static func _exits(run: RunState) -> int:
	var seen := MapGenerator.reachable_from(run.map, [run.travel.current_id] as Array[int])
	return seen.keys().filter(func(id: int) -> bool: return run.map.get_node(id).type == &"extract").size()


static func run_place(t: TestCase) -> void:
	t.begin("TRACE-01 没撤离过不出现；撤离过每局都有一处、走得到；修好以后不再占；没修时地图逐字不变")
	var f := _flow()
	for chapter: StringName in MendedPlaces.PLACES:
		var plain := {}
		for s in [3, 7, 11, 19]:
			var run := _begin(f, chapter, s)
			t.eq(_broken_at(run), [] as Array[int], "%s %d：没撤离过，没有" % [chapter, s])
			t.check(not run.map.layout_meta.has(MendedPlaces.LEDGER) and not run.map.layout_meta.has(MendedPlaces.MENDED), "地图里一个字也不多")
			plain[s] = run.map.to_dict()
		f.meta.chapter_extractions[String(chapter)] = 1
		for s: int in plain:
			var run := _begin(f, chapter, s)
			var at := _broken_at(run)
			t.eq(at.size(), 1, "%s %d：撤离过，正好一处" % [chapter, s])
			if at.size() != 1:
				continue
			t.eq(String(run.map.get_node(at[0]).content["event"]), String(MendedPlaces.PLACES[chapter]["broken"]), "是这张图的那处")
			t.check(MapGenerator.reachable_from(run.map, run.map.entry_ids).has(at[0]), "走得到")
			var now := run.map.to_dict()
			var differ := 0
			for i in (now["nodes"] as Array).size():
				differ += int(JSON.stringify(now["nodes"][i]) != JSON.stringify(plain[s]["nodes"][i]))
			t.check(differ <= 1 and JSON.stringify(now["edges"]) == JSON.stringify(plain[s]["edges"]), "只有那一个点不一样（%d 处）" % differ)
		_finish(f.meta, chapter)
		t.eq(_broken_at(_begin(f, chapter)), [] as Array[int], "%s 修好了：不再占事件点" % chapter)
	t.eq(MendedPlaces.PLACES.keys().filter(func(id: StringName) -> bool: return f.tutorial_chapters().has(f.chapter_of(id))).size(), 0, "表里没有教程章")
	FS.cleanup(PREFIX)


## 站到坏着的那处，弹出事件
static func _stand(run: RunState) -> int:
	var at := _broken_at(run)[0]
	run.events.set_pending(run.map.get_node(at), run.events.def_by_id(StringName(String(run.map.get_node(at).content["event"]))), &"event")
	return at


static func _give(run: RunState, id: StringName, n: int) -> void:
	for i in n:
		run.storage.insert(ItemInstance.create(run.items.get_def(id)))


static func _count(run: RunState, id: StringName) -> int:
	return (run.board.items() + run.storage.items()).filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()


static func run_hand_in(t: TestCase) -> void:
	t.begin("TRACE-01 分次交：没带灰着；交一点是一点；锁定的不拿；读档不重复扣也不白送；下一局接着交；齐了弹修好的那一则")
	var f := _flow()
	f.meta.chapter_extractions["sunken_mine"] = 1
	var mine := &"sunken_mine"
	var run := _begin(f, mine)
	var at := _stand(run)
	var def := run.events.pending_event()
	t.check((def.options[0] as EventOption).locked_reason(run.events._event_ctx(run.map.get_node(at))) != "", "什么都没带：交不了")
	t.eq(String(run.events.option_params(0)["mend_deal"]), "要 木类材料 ×2、铜锭 ×2", "写着要什么")
	_give(run, &"copper_ingot", 3)
	var kept := run.storage.items()[-1] as ItemInstance
	kept.state["locked"] = true
	t.check(kept.is_locked_by_player(), "锁上一件")
	t.eq(String(run.events.option_params(0)["mend_deal"]), "交出 铜锭 ×2，还差 木类材料 ×2", "写着交什么、还差什么")
	f.save()
	var before := RunSave.to_text(run)
	t.check(f.choose_event(0), "交")
	t.eq(MendedPlaces.left(f.meta, mine), [2, 0] as Array[int], "两块铜锭交上了")
	t.eq(_count(run, &"copper_ingot"), 1, "多的、锁着的没动")
	t.check(kept in run.storage.items(), "锁着的那件还在")
	t.eq([f.last_payload.get("outcome", ""), f.last_payload.get("detail", {}).get("log", [])], ["交上材料", ["还差 木类材料 ×2。"]], "结果页写着还差什么")
	t.check(not MendedPlaces.done(f.meta, mine) and bool(run.map.get_node(at).content.get("revisit_event", false)), "没齐：这个点留着，回来接着交")
	# 局外写了、局内没写：以局内为准
	var old := RunSave.from_text(before, f.items, f.enemies, f.sets)
	t.check(MendedPlaces.reconcile(f.meta, old), "读回交之前的那份局内档：对账")
	t.eq(MendedPlaces.left(f.meta, mine), [2, 2] as Array[int], "材料还在包里，就不算交过")
	t.eq(_count(old, &"copper_ingot"), 3, "铜锭还是三块")
	# 局内写了、局外没写
	var after := RunSave.from_text(RunSave.to_text(run), f.items, f.enemies, f.sets)
	t.check(MendedPlaces.reconcile(f.meta, after), "读回交之后的那份：对账")
	t.eq(MendedPlaces.left(f.meta, mine), [2, 0] as Array[int], "交过的算数")
	t.check(not MendedPlaces.reconcile(f.meta, after), "再对一次不变")
	var again := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules)
	t.eq(MendedPlaces.left(again, mine), [2, 0] as Array[int], "局外档存读一样")
	# 下一局
	var next := _begin(f, mine, 8)
	_stand(next)
	_give(next, &"copper_ingot", 1)
	t.check((next.events.pending_event().options[0] as EventOption).locked_reason(next.events._event_ctx(next.events.pending_node())) != "", "铜锭够了，只带铜锭交不了")
	var wood: Array[StringName] = []
	for id: StringName in [&"hardwood_plank", &"slowburn_wood"]:
		if next.items.get_def(id) != null and EventContext.has_tags(next.items.get_def(id), MendedPlaces.WOOD_TAGS):
			wood.append(id)
	t.check(not wood.is_empty(), "有木类材料可试")
	_give(next, wood[0], 2)
	var node := next.events.pending_node()
	t.check(f.choose_event(0), "交齐")
	t.check(MendedPlaces.done(f.meta, mine), "修好了")
	t.eq(next.events.pending_event().id, &"event_mended_vent", "接着弹修好的那一则")
	t.check(MendedPlaces.on(next, mine), "这一局当场就有变化")
	f.choose_event(0)
	t.check(node.is_visited() and next.events.pending.is_empty(), "说完就算用过")
	FS.cleanup(PREFIX)


static func run_clock_and_light(t: TestCase) -> void:
	t.begin("TRACE-01 沙漏多 2 点倒计时；渡口头 6 步寒意不涨，预告和真走一样")
	var a := CountdownModule.of(_begin(_flow(), &"clockwork_hourglass")).limit()
	var f := _flow([&"clockwork_hourglass", &"frozen_ford"])
	t.eq(CountdownModule.of(_begin(f, &"clockwork_hourglass")).limit(), a + 2, "多 2 点")
	var run := _begin(f, &"frozen_ford")
	var chill := ChillModule.of(run)
	t.eq(chill._calm(), 6, "灯塔管 6 步")
	var warm := true
	for i in 6:
		var step := MoveIntent.step(run.travel.current_id, run.map.neighbors(run.travel.current_id)[0], 1)
		var said := chill.forecast(step)
		chill._on_walking(step)
		warm = warm and chill.level == 0 and chill.steps == 0 and int(said["level"]) == 0
	t.check(warm, "六步都没涨")
	t.eq(MendedPlaces.calm_left(run), 0, "用完了")
	t.eq(int(RunSave.from_text(RunSave.to_text(run), f.items, f.enemies, f.sets).map.layout_meta["mended"]["calm"]), 0, "跟着存档")
	for i in 12:
		chill._on_walking(MoveIntent.step(run.travel.current_id, run.map.neighbors(run.travel.current_id)[0], 1))
	t.check(chill.level > 0 or chill.steps > 0, "之后照涨")
	FS.cleanup(PREFIX)


static func run_vent(t: TestCase) -> void:
	t.begin("TRACE-01 矿井：最深一层的休息点多回 1 点，别的休息点不变，写出来的数一样")
	var f := _flow([&"sunken_mine"])
	var run := _begin(f, &"sunken_mine")
	var deep := MendedPlaces.deepest_rest(run.map)
	t.check(deep >= 0, "图上有休息点")
	var base := run.node_rules.rest_restore + run.hooks.run_context().rest_bonus
	var seen := {}
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"rest":
			continue
		var extra := int(n.layout["row"] == deep)
		seen[extra] = true
		run.vitality.change(-run.vitality.current + 1, &"test")
		run.events._proceed(n, &"rest")
		t.eq(run.vitality.current, mini(run.vitality.maximum, 1 + base + extra), "第 %d 层回 %d" % [n.layout["row"], base + extra])
		t.eq(TextTemplate.context_for(run, n)["rest_restore"], base + extra, "选项上写的数")
	t.check(seen.has(1), "验到了最深的那处")
	FS.cleanup(PREFIX)


static func run_ladder(t: TestCase) -> void:
	t.begin("TRACE-01 山径：固定地图上放一次绳梯，能走回下一层，只有一次；撤离点照样走得到")
	var f := _flow([&"thunder_ridge"])
	var ridge := TestSupport.on_map(f.chapter_of(&"thunder_ridge"), "ridge_one_way")
	var run := f.begin(ridge, null, 1)
	if run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	t.check(not MendedPlaces.can_drop_ladder(run), "脚下没有来路：放不了")
	var from := run.travel.current_id
	var up := -1
	for e in run.map.edges_of(from):
		if e.directed and e.from_id == from:
			up = e.to_id
	t.check(up >= 0, "有一条往上的单向路")
	run.travel.current_id = up
	t.check(not run.travel.available_moves().has(from), "平时回不去")
	var far := run.hunters.metric.distance(up, from) if run.hunters != null else 0.0
	t.check(MendedPlaces.can_drop_ladder(run) and MendedPlaces.drop_ladder(run), "放绳梯")
	t.check(run.travel.available_moves().has(from), "回得去了")
	if run.hunters != null:
		t.check(run.hunters.metric.distance(up, from) < far, "猎手也按新的路算")
	t.check(not MendedPlaces.can_drop_ladder(run), "一局一次")
	var back := RunSave.from_text(RunSave.to_text(run), f.items, f.enemies, f.sets)
	t.check(back.map.neighbors(up).has(from) and not MendedPlaces.can_drop_ladder(back), "读档：绳梯还挂着，还是不能再放")
	t.check(_exits(run) >= 1, "撤离点走得到")
	FS.cleanup(PREFIX)


static func run_bridge(t: TestCase) -> void:
	t.begin("TRACE-01 废墟：出生点附近多一条路；只多这一条；首领照旧；读档不再架；撤离点照样走得到")
	var f := _flow()
	var g := _flow([&"free_mode"])
	for s in [2, 5, 7, 12, 23, 31]:
		var a := _begin(f, &"free_mode", s)
		var b := _begin(g, &"free_mode", s)
		var pair: Array = b.map.layout_meta["mended"].get("edge", [])
		t.eq(pair.size(), 2, "种子 %d：架上了" % s)
		if pair.size() != 2:
			continue
		t.eq(b.map.edges.size(), a.map.edges.size() + 1, "只多一条路")
		t.check(not a.map.neighbors(pair[0]).has(pair[1]) and b.map.neighbors(pair[0]).has(pair[1]) and b.map.neighbors(pair[1]).has(pair[0]), "原来不通，现在两头都通")
		var d := MapNavigator.distance_map(a.map, a.travel.current_id)
		t.check(mini(d[pair[0]], d[pair[1]]) <= 2, "在入口附近（隔 %d 步）" % mini(d[pair[0]], d[pair[1]]))
		t.check(_exits(b) >= 1 and _exits(b) >= _exits(a), "撤离点走得到")
		var back := RunSave.from_text(RunSave.to_text(b), g.items, g.enemies, g.sets)
		MendedPlaces.settle(back)
		t.eq(back.map.edges.size(), b.map.edges.size(), "读档回来不多架")
	FS.cleanup(PREFIX)


static func run_sign(t: TestCase) -> void:
	t.begin("TRACE-01 林海：开局每个「？」点写着是哪一类，走到真是它；走过的不再写")
	var plain := _begin(_flow(), &"tangled_wood")
	t.eq(MendedPlaces.signs(plain), {}, "没修好：不写")
	var f := _flow([&"tangled_wood"])
	var random := 0
	for s in [7, 8, 9]:
		var run := _begin(f, &"tangled_wood", s)
		var signs := MendedPlaces.signs(run)
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			if n.is_visited() or n.type != &"random":
				t.check(not signs.has(id), "别的点不写")
			else:
				random += 1
				t.eq(signs[id], NodeText.label_of(run.events.reveal(n)), "揭开真是它")
	t.check(random > 0, "验到了")
	FS.cleanup(PREFIX)


static func run_plaque(t: TestCase) -> void:
	t.begin("TRACE-01 六处齐了才有木牌，写着六个地名和日子；坏的存档不认")
	var f := _flow([&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine", &"frozen_ford"])
	t.eq(MendedPlaces.plaque(f.meta), [], "差一处：没有")
	_finish(f.meta, &"tangled_wood")
	t.eq(MendedPlaces.plaque(f.meta).size(), 6, "齐了：六行")
	t.check(not MetaState.new(f.meta_rules).to_dict().has("mended"), "没交过不写键")
	t.eq(MendedPlaces.from_save("坏的"), {}, "不是表")
	t.eq(MendedPlaces.from_save({"free_mode": {"given": [99, 3], "put": "x"}, "nowhere": {}}), {"free_mode": {"given": [4] as Array[int], "run": "", "put": [0] as Array[int], "day": ""}}, "多的截掉、不认识的不要")
	FS.cleanup(PREFIX)
