extends RefCounted
## DISH-01 六道地方菜：各合成一次、吃一次；步数到了效果停；「第一次」「头 3 步」用完就没，读档不重置；
## 吃别的会换掉并先问一声；六张图首次撤离各学会一道，旧存档补上；没学会合不出来；没吃时和以前一样。

const S := preload("res://tests/run/flow_support.gd")
const DISHES := {
	&"ash_yam": &"free_mode", &"spring_toffee": &"clockwork_hourglass", &"cliff_wing": &"thunder_ridge",
	&"lamp_soup": &"sunken_mine", &"ferry_eel": &"frozen_ford", &"berry_mead": &"tangled_wood",
}


static func run(t: TestCase) -> void:
	_learn(t)
	_craft(t)
	_value(t)
	_toffee(t)
	_yam(t)
	_wing(t)
	_soup(t)
	_eel(t)
	_mead(t)
	_swap(t)
	_tips(t)


static func _items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _enter(t: TestCase, spec: Dictionary) -> GameFlow:
	var f := NodeTrial.new_flow("dish01")
	var why := NodeTrial.enter(f, spec)
	t.eq(why, "", "进得去 %s" % spec)
	f.run.hunters = null
	return f


static func _give(run: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(id))
	if not run.board.try_add(inst):
		run.storage.insert(inst)
	return inst


static func _eat(run: RunState, id: StringName) -> Dictionary:
	run.board.clear()
	run.board.place(ItemInstance.create(run.items.get_def(&"bag_leather")), Vector2i.ZERO, 0)
	return FoodModule.of(run).eat(_give(run, id))


## 存读一次吃食的进度
static func _reload(run: RunState) -> void:
	var fm := FoodModule.of(run)
	fm.restore(JSON.parse_string(JSON.stringify(fm.to_dict())))


static func _intent(run: RunState, passes: int = 0) -> MoveIntent:
	var i := MoveIntent.new()
	i.kind = MoveIntent.STEP
	i.from_id = run.travel.current_id
	i.to_id = NodeTrial.EXIT
	for k in passes:
		i.passes_through.append(NodeTrial.EXIT)
	return i


static func _recipe(f: GameFlow, id: StringName) -> RecipeDef:
	for r in f.recipes:
		if r.id == id:
			return r
	return null


static func _learn(t: TestCase) -> void:
	t.begin("DISH-01 · 撤离过哪张图就学会哪道；旧存档补上；只补一次")
	var recipes := RecipeDef.load_all()
	for id: StringName in DISHES:
		var meta := MetaState.new()
		t.eq(DishRoad.learn(meta, recipes).size(), 0, "没撤离过什么也不会")
		meta.chapter_extractions = {String(DISHES[id]): 2}
		var got := DishRoad.learn(meta, recipes)
		t.eq(got.map(func(r: RecipeDef) -> StringName: return r.id), [id], "%s 教 %s" % [DISHES[id], id])
		t.eq(DishRoad.learn(meta, recipes).size(), 0, "再看一遍不重复")
		var back := MetaState.from_dict(meta.to_dict(), _items())
		t.check(back.lore.knows_recipe(id), "存读还会")
	var f := NodeTrial.new_flow("dish01")
	f.meta.chapter_extractions = {"free_mode": 1}
	f.check_achievements()
	t.check(f.knows_recipe(&"ash_yam") and not f.knows_recipe(&"lamp_soup"), "读档后补上，别的不给")
	t.check(f.take_notes().any(func(n: String) -> bool: return n.contains("灰煨山薯")), "说一句学会了")
	NodeTrial.leave(f)


static func _craft(t: TestCase) -> void:
	t.begin("DISH-01 · 没学会合不了；学会以后各合成一次、吃一次")
	for id: StringName in DISHES:
		var f := _enter(t, {"kind": "event"})
		var run := f.run
		var r := _recipe(f, id)
		run.board.clear()
		run.board.place(ItemInstance.create(run.items.get_def(&"bag_leather")), Vector2i.ZERO, 0)
		var a := _give(run, r.inputs[0])
		var b := _give(run, r.inputs[1])
		var craft := run.module(CraftingModule.ID) as CraftingModule
		t.check(not craft.partner_ok(a, b), "%s 没学会不能合" % id)
		run.meta.lore.learn_recipe(id)
		var got := craft.fuse(a.uid, b.uid)
		t.eq([got["ok"], got["output"]], [true, String(id)], "%s 合出来了" % id)
		var made: ItemInstance = null
		for it in run.board.items() + run.storage.items():
			if (it as ItemInstance).def.id == id:
				made = it
		if not run.board.has_item(made.uid):
			InventoryService.transfer_auto(run.storage, made.uid, run.board)
		t.check(made.def.description == "" and made.def.tags.has(&"no_random_source"), "说明留空，不进随机来源")
		var fm := FoodModule.of(run)
		var steps := int(fm.eat(made)["steps"])
		t.check(absi(steps - made.def.eat_steps) <= 1, "%s 管 %d 步" % [id, steps])
		t.eq(fm.dish().get("id", ""), String(id), "正饱着这一道")
		for i in steps:
			fm.tick()
		t.check(fm.dish().is_empty(), "步数到了就停")
		NodeTrial.leave(f)


static func _value(t: TestCase) -> void:
	t.begin("DISH-01 · 做菜的成本和卖价：市集买料做好再卖不赚")
	var items: ItemDatabase = _items()
	var rules := Market.load_rules()
	var ratio := GameFlow.load_meta_rules().sell_ratio
	for r in RecipeDef.load_all():
		if r.learned_at == &"":
			continue
		var ids := r.inputs.duplicate()
		if ids.has(&"candied_fruit"):     # 蜜饯自己做：蜂蜜罐 + 野莓
			ids.erase(&"candied_fruit")
			ids.append_array([&"honey_jar", &"wild_berry"])
		var cost := 0
		for id in ids:
			cost += Market.price_of(rules, items.get_def(id))
		var back := MetaState.sell_price_of(ItemInstance.create(items.get_def(r.output)), ratio)
		t.check(back <= roundi(cost * 0.9), "%s：料 %d，卖 %d" % [r.id, cost, back])


static func _toffee(t: TestCase) -> void:
	t.begin("DISH-01 · 发条糖：头一次搜索不花时间，第二次照常，读档不重来")
	var f := _enter(t, {"kind": "search", "finds": "ration/ration/ration"})
	var run := f.run
	_eat(run, &"spring_toffee")
	var ev := run.events
	var i := 0
	while not ev.searches_free(ev.pending_event().options[i]):
		i += 1
	t.eq(ev.option_params(i).get("pass_time_actions"), 0, "选项上写不花时间")
	var was := run.travel.clock.total
	var left := int(FoodModule.of(run).dish()["left"])
	t.check(ev.choose(i), "搜")
	t.eq([run.travel.clock.total, int(FoodModule.of(run).dish()["left"])], [was, left], "没花时间，饱腹也没少")
	_reload(run)
	ev.pause_search()
	t.check(not ev.searches_free(ev.pending_event().options[0]), "用过了，读档不重来")
	t.check(ev.choose(0), "再搜")
	t.eq(run.travel.clock.total, was + 1, "第二次照常")
	NodeTrial.leave(f)


static func _yam(t: TestCase) -> void:
	t.begin("DISH-01 · 灰煨山薯：头一次休息多回 1 点体力")
	var f := _enter(t, {"kind": "rest", "vitality": 1})
	var run := f.run
	var plain := run.buff_context().rest_bonus
	_eat(run, &"ash_yam")
	t.eq(run.buff_context().rest_bonus, plain + 1, "多回 1 点")
	_reload(run)
	t.eq(run.buff_context().rest_bonus, plain + 1, "没用时读档还在")
	run.events.rested.emit(run.current_node(), 1)
	t.eq(run.buff_context().rest_bonus, plain, "休息过就没了")
	_reload(run)
	t.eq(run.buff_context().rest_bonus, plain, "读档不重来")
	t.check(not FoodModule.of(run).dish().is_empty(), "恢复还在")
	NodeTrial.leave(f)


static func _wing(t: TestCase) -> void:
	t.begin("DISH-01 · 崖风翅：负重 +10%，饱腹没了就回去")
	var f := _enter(t, {"kind": "event"})
	var run := f.run
	var was := run.buff_context().carry_capacity_mult
	var cap := run.carry_capacity()
	_eat(run, &"cliff_wing")
	t.eq(run.buff_context().carry_capacity_mult, was + 10, "多一成")
	t.check(run.carry_capacity() > cap, "上限涨了（%d → %d）" % [cap, run.carry_capacity()])
	FoodModule.of(run).paused = true
	t.eq(run.carry_capacity(), cap, "进食关了就不算")
	FoodModule.of(run).paused = false
	for i in 9:
		FoodModule.of(run).tick()
	t.eq(run.carry_capacity(), cap, "到期回去")
	NodeTrial.leave(f)


static func _soup(t: TestCase) -> void:
	t.begin("DISH-01 · 菌灯汤：看得远 1 步，吃下当场多看一圈")
	var hard: DifficultyDef = null
	for d in GameFlow.load_difficulties():
		if d.intel_range > 0 and hard == null:
			hard = d
	var c := TestSupport.load_content("sunken_mine", ["events", "loadouts"])
	var run := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, [&"bag_leather", &"shortsword"] as Array[StringName])
	run.difficulty = hard
	run.pick_spawn(run.map.entry_ids[0])
	var was := run.intel_seen.size()
	var scout := run.buff_context().scout_range
	_eat(run, &"lamp_soup")
	t.eq(run.buff_context().scout_range, scout + 1.0, "远 1 步")
	t.check(run.intel_seen.size() > was, "当场多看清几处（%d → %d）" % [was, run.intel_seen.size()])
	run.dispose()


static func _eel(t: TestCase) -> void:
	t.begin("DISH-01 · 摆渡鳗：头 3 步寒意不涨，预告和真走一样，读档不重来；别的图只有恢复")
	var f := _enter(t, {"kind": "event", "chapter": "frozen_ford"})
	var run := f.run
	var chill := ChillModule.of(run)
	chill.level = 0
	chill.steps = 0
	_eat(run, &"ferry_eel")
	var ahead := chill.forecast(_intent(run, 3))
	t.eq([ahead["level"], ahead["steps"], ahead["calm"]], [0, 1, 0], "预告：四步里只有最后一步算冷")
	chill._on_walking(_intent(run, 1))
	t.eq([chill.steps, FoodModule.of(run).road_left(DishRoad.CHILL)], [0, 1], "两步不冷")
	_reload(run)
	t.eq(chill.climb_forecast(2), {"level": 1, "vitality": 0}, "冰下也抵一步")
	chill.climb()
	t.eq([chill.level, FoodModule.of(run).road_left(DishRoad.CHILL)], [0, 0], "第三步")
	chill._on_walking(_intent(run))
	t.eq(chill.steps, 1, "第四步照常冷")
	NodeTrial.leave(f)
	var g := _enter(t, {"kind": "event"})
	_eat(g.run, &"ferry_eel")
	t.check(ChillModule.of(g.run) == null and int(FoodModule.of(g.run).axes_of(FoodModule.of(g.run).dish()).get("regen_stamina", 0)) == 8, "别的图只有恢复")
	NodeTrial.leave(g)


static func _mead(t: TestCase) -> void:
	t.begin("DISH-01 · 莓子蜜：头 3 步根须不长")
	var f := _enter(t, {"kind": "event", "chapter": "tangled_wood"})
	var run := f.run
	var roots := RootModule.of(run)
	roots.steps = 0
	_eat(run, &"berry_mead")
	roots._on_walking(_intent(run, 1))
	_reload(run)
	roots._on_walking(_intent(run))
	t.eq([roots.steps, run.board.root_cells().size()], [0, 0], "三步不长")
	roots._on_walking(_intent(run))
	t.eq(roots.steps, 1, "第四步照常")
	NodeTrial.leave(f)


static func _swap(t: TestCase) -> void:
	t.begin("DISH-01 · 吃别的换掉；普通吃食照旧叠；端来的普通吃食不换；没吃时一样")
	var f := _enter(t, {"kind": "event"})
	var run := f.run
	var fm := FoodModule.of(run)
	var ctx := run.buff_context()
	t.eq([ctx.rest_bonus, ctx.scout_range, run.hooks.free_search()], [0, 0.0, false], "没吃时什么也不改")
	t.check(not JSON.stringify(fm.to_dict()).contains("spent"), "存档没有多的")
	_eat(run, &"ration")
	_eat(run, &"ration")
	t.eq(fm.count(), 2, "普通吃食照旧叠")
	_eat(run, &"cliff_wing")
	t.eq(fm.count(), 3, "头一道地方菜不挤普通吃食")
	_eat(run, &"spring_toffee")
	t.eq([fm.count(), fm.dish()["id"]], [3, "spring_toffee"], "换成新的一道")
	fm.serve(run.items.get_def(&"ration"))
	t.eq([fm.count(), fm.dish()["id"]], [4, "spring_toffee"], "端来的普通吃食不换")
	fm.use_road(DishRoad.SEARCH)
	_eat(run, &"spring_toffee")
	t.eq([fm.count(), fm.road_left(DishRoad.SEARCH)], [4, 1], "再吃一份：换成新的，不叠")
	_eat(run, &"ration")
	t.eq([fm.count(), fm.dish().is_empty()], [4, true], "吃口粮也换掉")
	NodeTrial.leave(f)


static func _tips(t: TestCase) -> void:
	t.begin("DISH-01 · 悬浮窗写得清：每道一行效果；用过的写用过了")
	var items: ItemDatabase = _items()
	for id: StringName in DISHES:
		t.eq(DishRoad.rows(items.get_def(id)).size(), 1, "%s 一行" % id)
	t.eq(DishRoad.rows(items.get_def(&"cliff_wing")), [["负重", "+10%"]], "负重")
	t.eq(DishRoad.rows(items.get_def(&"ferry_eel")), [["冰封渡口：寒意不涨", "3 步"]], "写明哪张图")
	t.eq(DishRoad.lines(items.get_def(&"spring_toffee"), {"free_search": 1}), ["搜索不花时间：用过了"] as Array[String], "用过了")
	t.eq(DishRoad.rows(items.get_def(&"ration")).size(), 0, "普通吃食没有")
