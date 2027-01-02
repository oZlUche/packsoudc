## CHAIN-03 借了一把伞：三段每个选项各走一遍；手里有什么各走一次；三段不在同一张图；伞丢了照样有第三段；没轮到的局一个字不动；
## 读档不重来；带着伞侵蚀和雷云晚一步，预告和真走一样
extends RefCounted

const PREFIX := "user://chain_03"
const M4 := preload("res://tests/run/test_map04_events.gd")
const B := preload("res://core/run/borrowed_umbrella.gd")
const RUINS := &"free_mode"
const RIDGE := &"thunder_ridge"
const FORD := &"frozen_ford"
const WOOD := &"tangled_wood"


#region 工具
static func _flow() -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	f.skip_prologue()
	f.hunter_defs = {}
	_open(f)
	return f


static func _open(f: GameFlow) -> void:
	for id in EventChain.CHAPTERS:
		f.meta.grant_unlock(StringName("main:%s" % id))


static func _fresh(f: GameFlow) -> void:
	NodeTrial.leave(f)
	f.meta.flags.clear()
	f.meta.board = null
	for i in f.meta.warehouse.items().duplicate():
		f.meta.warehouse.remove(i.uid)


static func _at(f: GameFlow, eid: StringName, items: String, chapter: StringName) -> RunState:
	_fresh(f)
	NodeTrial.enter(f, {"id": String(eid), "chapter": String(chapter), "items": "bag_leather,shortsword" + ("," + items if items != "" else ""), "coins": 0})
	return f.run


static func _begin(f: GameFlow, chapter: StringName, items: Array, p_seed: int = 7, hard: DifficultyDef = null) -> RunState:
	NodeTrial.leave(f)
	var kit := LoadoutDef.new()
	kit.id = &"umbrella"
	kit.items.append(&"bag_leather")
	for id: StringName in items:
		kit.items.append(id)
	var run := f.begin(f.chapter_of(chapter), kit, p_seed, [] as Array[int], null, [], hard)
	if run.phase == RunState.Phase.PICK_SPAWN:
		run.pick_spawn(run.map.entry_ids[0])
	return run


static func _holds(run: RunState, id: StringName) -> bool:
	return run.board.items().any(func(i: ItemInstance) -> bool: return i.def.id == id) or _ground(run).has(id)


static func _ground(run: RunState) -> Array:
	return run.storage.items().map(func(i: ItemInstance) -> StringName: return i.def.id)


static func _said(f: GameFlow) -> String:
	return str(f.last_payload.get("detail", {}))


static func _store(f: GameFlow, id: StringName) -> void:
	var inst := ItemInstance.create(f.items.get_def(id))
	inst.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(inst)


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
#endregion


static func run_content(t: TestCase) -> void:
	t.begin("CHAIN-03 · 都导进来了，中英文齐，没有剩下的占位符")
	var f := _flow()
	for eid: StringName in B.PARTS + [&"event_umbrella_gift", &"event_umbrella_gift_wait", &"event_umbrella_gift_button", &"event_umbrella_gift_button_wait"]:
		var run := _at(f, eid, "lent_umbrella,child_button", WOOD)
		var def := run.events.pending_event()
		t.eq([def.id, def.titles.has("en"), def.texts.has("en")], [eid, true, true], "%s" % eid)
		for i in def.options.size():
			for lang in ["", "en"]:
				var text := M4._label(run, i, lang)
				t.check(text != "" and not text.contains("{"), "选项：%s" % text)
	_done(f)


static func run_lend(t: TestCase) -> void:
	t.begin("CHAIN-03 · 第一段：拿伞、不拿到此为止；借来的伞和扣子不能卖不能拆，归你的可以卖")
	var f := _flow()
	for i in 2:
		var run := _at(f, B.LEND_EVENT, "", RUINS)
		t.check(f.choose_event(i), "第 %d 项选得了" % i)
		t.eq([_holds(run, B.LENT_UMBRELLA), f.meta.flag(B.LENT), f.meta.flag(B.CLOSED), f.meta.flag(&"umbrella_on_free_mode")], [i == 0, 1, i, 1], "记账")
		if i == 1:
			t.check(_said(f).contains("雨停了。"), "雨停了")
	for id: StringName in [B.LENT_UMBRELLA, B.BUTTON]:
		var inst := ItemInstance.create(f.items.get_def(id))
		inst.uid = f.meta.allocate_uid()
		t.check(f.meta.warehouse.try_add(inst), "带得回仓库")
		t.check(ShopSession.new(MapNode.new(), null, f.items, Wallet.new(0), 0.5).refuse_reason(inst) != "", "局内不能卖")
		t.eq(f.meta.sell_item(inst.uid), -1, "营地不能卖")
		t.check(int(Alchemy.dissolve(f.meta, [inst.uid], null, f.items)["count"]) == 0 and f.meta.warehouse.has_item(inst.uid), "不能拆")
	var own := ItemInstance.create(f.items.get_def(B.KEPT_UMBRELLA))
	own.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(own)
	t.check(f.meta.sell_item(own.uid) >= 0, "归你的能卖")
	var umbrella := f.items.get_def(B.LENT_UMBRELLA)
	t.eq([umbrella.cell_count(), ItemWeight.of(umbrella)], [3, 2], "一乘三，重 2")
	_done(f)


static func run_other(t: TestCase) -> void:
	t.begin("CHAIN-03 · 第二段：给伞得扣子；送一段花 2 点得 40 金伞还在；走开什么也不变")
	var f := _flow()
	for i in 3:
		var run := _at(f, B.OTHER_EVENT, "lent_umbrella", FORD)
		for it: ItemInstance in run.board.items():
			if it.def.id == B.LENT_UMBRELLA and i == 0:
				it.state[ItemInstance.LOCKED_KEY] = true
		var clock := run.travel.clock.total
		t.check(f.choose_event(i), "第 %d 项选得了" % i)
		t.eq([_holds(run, B.LENT_UMBRELLA), _holds(run, B.BUTTON), run.wallet.balance, run.travel.clock.total - clock], [[false, true, 0, 0], [true, false, 40, 2], [true, false, 0, 0]][i], "伞、扣子、金币、倒计时")
		t.eq([f.meta.flag(B.OTHER), f.meta.flag(&"umbrella_on_frozen_ford")], [1, 1], "记账")
	_done(f)


static func run_return(t: TestCase) -> void:
	t.begin("CHAIN-03 · 第三段：伞、扣子、都没有、陪他站一会儿；三件史诗互不重样、读档不变、只拿一件")
	var f := _flow()
	var hands := [[B.RETURN_EVENT, "lent_umbrella"], [B.RETURN_BUTTON_EVENT, "child_button"], [B.RETURN_LOST_EVENT, ""]]
	for k in 3:
		for wait in 2:
			var run := _at(f, hands[k][0], hands[k][1], WOOD)
			run.vitality.spend(1, &"test")
			var was := [run.travel.clock.total, run.vitality.current]
			t.check(f.choose_event(wait), "选得了")
			t.eq([run.travel.clock.total - int(was[0]), run.vitality.current - int(was[1]), f.meta.flag(B.RETURNED)], [2 * wait, wait, 1], "倒计时、体力、记账")
			t.eq([_holds(run, B.LENT_UMBRELLA), _holds(run, B.BUTTON), _holds(run, B.KEPT_UMBRELLA)], [false, false, k == 1], "伞还了；扣子换回归自己的伞")
			if k == 2:
				t.eq(_ground(run).size(), 1, "一件")
				var coat := f.items.get_def(_ground(run)[0])
				t.check(coat.rarity == 2 and coat.has_tag(&"armor"), "稀有护甲：%s" % coat.id)
				t.check(_said(f).contains("伞嘛") and _said(f).contains("雨停了") == (wait == 1), "说的话：%s" % _said(f))
				continue
			var def := run.events.pending_event()
			t.check(def.text.contains(["你还真还啊", "那是我孙子的"][k]) and def.text.contains("雨停了") == (wait == 1), "说的话：%s" % def.text)
			var look := func(r: RunState) -> Array: return range(3).map(func(n: int) -> StringName: return EventRewards.frozen(r.events.pending_node(), StringName("umbrella:%d" % n))[0])
			var three: Array = look.call(run)
			t.check(three.all(func(id: StringName) -> bool: return f.items.get_def(id).rarity == 3) and three[0] != three[1] and three[1] != three[2] and three[0] != three[2], "三件史诗不重样：%s" % [three])
			f.save()
			f.continue_run()
			run = f.run
			t.eq(look.call(run), three, "读档还是这三件")
			t.check(f.choose_event(1), "挑第二件")
			t.eq(_ground(run).filter(func(id: StringName) -> bool: return id != B.KEPT_UMBRELLA), [three[1]], "只拿到这一件")
	_done(f)


static func run_due(t: TestCase) -> void:
	t.begin("CHAIN-03 · 轮到哪一段：三张图各来一段；丢了直接来第三段；落在仓库里先不来；每段一次")
	var f := _flow()
	var U: Array[StringName] = [B.LENT_UMBRELLA]
	var due := func(chapter: StringName, items: Array) -> StringName: return B.due(_begin(f, chapter, items), f.meta)
	t.eq(due.call(RUINS, []), B.LEND_EVENT, "哪张图都能起头")
	t.eq(due.call(WOOD, []), B.LEND_EVENT, "哪张图都能起头")
	f.meta.set_flag(B.LENT)
	f.meta.set_flag(&"umbrella_on_free_mode")
	t.eq([due.call(RUINS, U), due.call(FORD, U), due.call(FORD, [])], [&"", B.OTHER_EVENT, B.RETURN_EVENT], "同一张不来；带着伞第二段；丢了第三段")
	_store(f, B.LENT_UMBRELLA)
	t.eq(due.call(FORD, []), &"", "伞在仓库里没带：先不来")
	for i in f.meta.warehouse.items().duplicate():
		f.meta.warehouse.remove(i.uid)
	f.meta.set_flag(B.OTHER)
	f.meta.set_flag(&"umbrella_on_frozen_ford")
	t.eq([due.call(RUINS, U), due.call(FORD, U), due.call(WOOD, U), due.call(WOOD, [B.BUTTON]), due.call(WOOD, [])], [&"", &"", B.RETURN_EVENT, B.RETURN_EVENT, B.RETURN_EVENT], "第三张图才还伞")
	for pair: Array in [[U, B.RETURN_EVENT], [[B.BUTTON], B.RETURN_BUTTON_EVENT], [[], B.RETURN_LOST_EVENT]]:
		var run := _begin(f, WOOD, pair[0])
		var at := int(run.event_chain.get("node", -1))
		t.check(EventChain.marks(run).get(at, "") == "檐下的人", "标在地图上")
		EventChain.on_arrived(run, at, true)
		t.eq(String(run.map.get_node(at).content["event"]), String(pair[1]), "走到了才看手里有什么")
	f.meta.set_flag(B.RETURNED)
	t.eq(due.call(RIDGE, U), &"", "还过了，不再来")
	_done(f)


static func run_far(t: TestCase) -> void:
	t.begin("CHAIN-03 · 第二段标在走得到的点上；路上伞没了标记就撤；读档还在")
	var f := _flow()
	f.meta.set_flag(B.LENT)
	f.meta.set_flag(&"umbrella_on_free_mode")
	for chapter in EventChain.CHAPTERS.slice(1):
		var run := _begin(f, chapter, [B.LENT_UMBRELLA])
		var at := int(run.event_chain.get("node", -1))
		t.check(at >= 0 and MapGenerator.reachable_from(run.map, [run.travel.current_id] as Array[int]).has(at), "%s：走得到" % chapter)
		t.eq(EventChain.marks(run).get(at, ""), "蹲着的孩子", "标着")
	f.save()
	f.continue_run()
	var back := f.run
	t.eq(EventChain.marks(back).values(), ["蹲着的孩子"], "读档还在")
	for it: ItemInstance in back.board.items().duplicate():
		if it.def.id == B.LENT_UMBRELLA:
			back.board.remove(it.uid)
	EventChain.sync(back)
	t.check(back.event_chain.is_empty(), "伞没了就撤")
	_done(f)


static func run_untouched(t: TestCase) -> void:
	t.begin("CHAIN-03 · 没轮到的局逐种子不变；二十四局里起头的有几局；主图不到三张先不借")
	var f := _flow()
	var hits := 0
	for s in range(1, 25):
		var chapter: StringName = EventChain.CHAPTERS[s % 6]
		f.meta.set_flag(B.CLOSED)
		var off := _begin(f, chapter, [], s).map.to_dict()
		f.meta.set_flag(B.CLOSED, 0)
		var run := _begin(f, chapter, [], s)
		if EventPlacer.used_counts(run.map).get(String(B.LEND_EVENT), 0) == 1:
			hits += 1
			continue
		t.eq(JSON.stringify(run.map.to_dict()), JSON.stringify(off), "%s %d：一个字不变" % [chapter, s])
	t.check(hits >= 1 and hits <= 11, "起头 %d 局" % hits)
	for id in EventChain.CHAPTERS.slice(1):
		f.meta.unlocks.erase(StringName("main:%s" % id))
	f.meta.grant_unlock(&"main:thunder_ridge")
	t.eq(B.due(_begin(f, RUINS, []), f.meta), &"", "只有两张图能去：先不借")
	_done(f)


static func run_steps(t: TestCase) -> void:
	t.begin("CHAIN-03 · 带着伞，侵蚀和雷云晚一步；放下就照常；预告、刻度和真走一样")
	var f := _flow()
	var hard := f.difficulty_of(&"ascension_3")
	f.meta.grant_unlock(hard.requires_unlock)
	for id: StringName in [&"", B.LENT_UMBRELLA, B.KEPT_UMBRELLA]:
		var late := int(id != &"")
		var run := _begin(f, RIDGE, [id] if late == 1 else [], 7, hard)
		var field := run.travel.erosion
		t.check(field != null, "山径有雷云")
		var due := field.next_at_action
		run.travel.wait(due - 1)
		t.eq([field.eroded_bands, field.actions_left()], [-1, 1 + late], "%s：还差几步" % id)
		var seen: Dictionary = ActionPreview.waiting(run, 1)
		run.travel.wait(1)
		t.eq(field.eroded_bands, -late, "没伞到点就来，带着伞还差一步")
		var bad := [ActionPreview.VITALITY, ActionPreview.VITALITY_MAYBE, ActionPreview.MONEY, ActionPreview.MONEY_MAYBE, ActionPreview.ITEM_LAYER].any(func(k: Variant) -> bool: return int(seen[k]) > 0)
		t.eq(bad, late == 0 and field.is_eroded(run.current_node()), "预告和真等一样")
		if late == 1:
			run.travel.wait(1)
			t.eq(field.eroded_bands, 0, "再一步才来")
	var tip := B.tip_lines(ItemInstance.create(f.items.get_def(B.LENT_UMBRELLA)))
	t.eq(tip, ["携带期间，侵蚀和雷云进度少计 1 步"] as Array[String], "悬浮窗写着")
	_done(f)
