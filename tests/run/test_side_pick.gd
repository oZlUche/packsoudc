extends RefCounted
## AREA-EVEN-01 三选一：什么时候摆、三件同一档不重样、读档不重抽、挑完才回营；隐藏区走哪一边给、没动手不给；旧井一次拿完

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "side_pick"
const BEFORE := {&"old_well": &"tangled_wood", &"moving_day": &"sunken_mine", &"empty_market": &"frozen_ford"}


static func _flow(c: TestSupport.Content, area: StringName = &"") -> GameFlow:
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	for id: StringName in BEFORE.values():
		f.meta.grant_unlock(StringName("main:" + String(id)))
		f.meta.core_clears.append(id)
	if area != &"":
		f.begin(f.chapter_of(area), null, 7)
		f.resume()
		while f.screen == GameFlow.Screen.EVENT:
			f.choose_event(0)
			f.resume()
	return f


static func _main(f: GameFlow, chapter: StringName, s: int) -> RunState:
	f.meta.grant_unlock(StringName("main:" + String(chapter)))
	var r := f.begin(f.chapter_of(chapter), null, s, [] as Array[int], null, [], f.difficulties[0])
	if r.travel.current_id < 0:
		r.library_enabled = true
		f.pick_spawn(r.map.entry_ids[0])
	return r


static func run_offer(t: TestCase) -> void:
	t.begin("AREA-EVEN-01 三件：40 个种子都是同一档、不重样、只看种子；没写的地方不摆；没挑之前不再摆一份")
	var c := Base._content()
	var f := _flow(c)
	for s in 40:
		var r := _main(f, &"free_mode", s + 1)
		for where: StringName in SidePick.RARITY:
			r.side_pick = {}
			t.check(SidePick.offer(r, where), "%s 摆出来" % where)
			var ids: Array = r.side_pick.items.duplicate()
			t.check(ids.size() == 3 and ids[0] != ids[1] and ids[0] != ids[2] and ids[1] != ids[2], "三件不重样")
			t.check(ids.all(func(id: String) -> bool: return c.items.get_def(StringName(id)).rarity == SidePick.RARITY[where]), "同一档")
			t.check(not SidePick.offer(r, &"loft"), "没挑之前不再摆")
			r.side_pick = {}
			SidePick.offer(r, where)
			t.eq(r.side_pick.items, ids, "同一个种子一样")
	f.run.side_pick = {}
	t.check(not SidePick.offer(f.run, &"nowhere") and not SidePick.pending(f.run), "没写的地方不摆")
	S.cleanup(SLOT)


static func run_home(t: TestCase) -> void:
	t.begin("AREA-EVEN-01 离开小型区域：先挑一件再回营，挑到的带回来；读档不重抽、不能挑两次")
	var c := Base._content()
	var f := _flow(c, &"empty_market")
	var r := f.run
	f.step_to(8)
	r.events.current_shop.leave()
	f.resume()
	f.step_to(0)
	t.check(f.extract() and f.screen == GameFlow.Screen.SIDE_PICK and not r.is_over(), "要走了，先挑一件")
	var back := RunSave.from_text(RunSave.to_text(r), c.items, c.enemies, c.sets)
	t.eq(back.side_pick, r.side_pick, "读档还是这三件")
	t.is_null(SidePick.take(back, 3), "没有第四件")
	back.dispose()
	t.check(f.side_pick_take(3) == null and SidePick.pending(r), "没有第四件")
	var got := f.side_pick_take(1)
	t.eq(String(got.def.id), String(r.side_pick.items[1]), "挑的是这件")
	t.is_null(f.side_pick_take(0), "不能挑两次")
	back = RunSave.from_text(RunSave.to_text(r), c.items, c.enemies, c.sets)
	t.check(not SidePick.pending(back) and not SidePick.holds_home(back), "读档也不能再挑")
	back.dispose()
	f.side_pick_go()
	t.check(f.screen == GameFlow.Screen.RESULT and r.end_reason == SideAreaDef.HOME, "回营地")
	t.check(f.result.carried.any(func(i: ItemInstance) -> bool: return i.uid == got.uid), "挑的带回来了")
	S.cleanup(SLOT)


static func run_not_earned(t: TestCase) -> void:
	t.begin("AREA-EVEN-01 没真去过的不给：集市一步没走；搬家没装够半车；旧井什么都没带上来")
	var c := Base._content()
	var f := _flow(c, &"empty_market")
	t.check(f.extract() and f.run.is_over() and f.run.side_pick.is_empty(), "集市：转身就走")
	f = _flow(c, &"moving_day")
	f.moving_depart()
	f.moving_gift("")
	t.check(f.moving_go() and f.run.is_over() and f.run.side_pick.is_empty(), "搬家：空车走")
	f = _flow(c, &"old_well")
	f.well_down()
	f.well_up()
	t.check(f.well_go() and f.run.is_over() and f.run.side_pick.is_empty(), "旧井：空手上来")
	S.cleanup(SLOT)


static func run_hidden(t: TestCase) -> void:
	t.begin("AREA-EVEN-01 隐藏区：一刀没砍、一下没压就走的不给；砍过、压过的给稀有；在主图上挑完回地图")
	var c := Base._content()
	var f := _flow(c)
	for touch in [false, true]:
		var r := _main(f, &"tangled_wood", 5)
		r.root_house = RootHouse._make(r, r.travel.current_id)
		f.screen = GameFlow.Screen.MAP
		t.check(f.root_house_do(&"enter"), "进门")
		if touch:
			t.check(f.root_house_do(&"cut", Vector2i.ZERO), "砍一刀")
		t.check(f.root_house_do(&"leave"), "走")
		t.eq(SidePick.pending(r), touch, "根下人家")
		if touch:
			f.resume()
			t.eq(f.screen, GameFlow.Screen.SIDE_PICK, "摆出来")
			var got := f.side_pick_take(0)
			t.eq(got.def.rarity, 2, "稀有")
			f.side_pick_go()
			t.check(f.screen == GameFlow.Screen.MAP and not r.is_over() and r.storage.has_item(got.uid), "回地图，东西在地上")
	S.cleanup(SLOT)


static func run_loft(t: TestCase) -> void:
	t.begin("AREA-EVEN-01 停摆夹层：挑零件那边给一次三选一，拨钟那边不给")
	var c := Base._content()
	var f := _flow(c)
	var r: RunState = null
	for s in range(1, 60):
		r = _main(f, &"clockwork_hourglass", s)
		if not r.loft.is_empty():
			break
	t.check(not r.loft.is_empty(), "找得到一处")
	var node: MapNode = r.map.get_node(r.travel.current_id)
	for took in ["", r.loft.items[0]]:
		r.loft.merge({"node": node.id, "at": StillLoft.EXIT, "taken": took, "done": false}, true)
		t.check(StillLoft.depart(r), "从出口走")
		t.eq(SidePick.pending(r), took != "", "给不给")
	S.cleanup(SLOT)


static func run_take_all(t: TestCase) -> void:
	t.begin("AREA-EVEN-01 旧井「全部拾取」：先装桶、装不下的进布袋；桶在上面时只进布袋")
	var c := Base._content()
	var f := _flow(c, &"old_well")
	var m := WellModule.of(f.run)
	f.well_down()
	var n := m.ground.item_count()
	t.eq(m.take_all(), n, "都拿得上")
	t.eq([m.ground.item_count(), m.sack.item_count() + m.pail.item_count(), m.pail.item_count() > 0], [0, n, true], "先装桶")
	t.eq(m.take_all(), 0, "地上空了")
	f.well_ring()
	f.well_down()
	var was := m.sack.item_count()
	var got := m.take_all()
	t.eq([m.pail_here(), m.pail.item_count(), m.sack.item_count()], [false, 0, was + got], "桶不在就进布袋")
	S.cleanup(SLOT)
