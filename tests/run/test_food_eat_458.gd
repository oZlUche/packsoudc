## 458（作者 2026-12-05，单位 A 地图步数）：食物【吃】一次、持续 N 步（[FoodModule]）。
## 带在包里不给属性；吃下去拿走这件、属性加到基线上；同一种叠加、各自倒数；走一步少一步；存档读档；敌人带着的照旧。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "food_458"


static func _add(run: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(id))
	run.storage.admit(inst)
	InventoryService.transfer_auto(run.storage, inst.uid, run.board)
	return inst


static func _stamina(run: RunState) -> float:
	var spec := run.compile_player()
	var total := spec.baseline.total_of(BattleStats.MAX_STAMINA)
	for it in spec.items:
		total += (it as CompiledItem).stats.total_of(BattleStats.MAX_STAMINA)
	return StatMath.to_float(total)


static func run_eat_once(t: TestCase) -> void:
	t.begin("458 食物吃一次、持续 N 步：带着不算 / 吃下加基线 / 叠加 / 倒数 / 存读档 / 自然食物护甲 / 敌人照旧")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	var run := f.begin(c.chapter, NodeScreens._kit(c), 4)
	if run == null:
		t.check(false, "开局")
		Support.cleanup(PREFIX)
		return
	f.pick_spawn(run.map.entry_ids[0])
	var fm := FoodModule.of(run)
	t.not_null(fm, "默认清单装了食物模块")
	# 先把开局带的食物都拿掉，基线干净
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if inst.def != null and inst.def.tags.has(FoodModule.TAG):
			run.board.remove(inst.uid)
	var base := _stamina(run)
	var ration := _add(run, &"ration")
	t.check(run.board.has_item(ration.uid), "口粮放上了棋盘")
	t.eq(_stamina(run), base, "带着口粮不再给耐力上限")
	t.check(FoodModule.can_eat(run, ration), "口粮能吃")
	t.check(not FoodModule.is_edible(run.items.get_def(&"sealed_wine_jar")), "封泥酒坛不能吃（没有效果）")
	t.check(FoodModule.is_edible(run.items.get_def(&"wild_berry")), "水果能生吃（作者 12-06）")
	var got := fm.eat(ration)
	t.check(not got.is_empty(), "吃下了")
	t.check(not run.board.has_item(ration.uid), "吃下就从棋盘上拿走")
	var steps := int(got["steps"])
	t.check(absi(steps - run.items.get_def(&"ration").eat_steps) <= FoodModule.SPREAD, "口粮照表里的步数 ±1（%d）" % steps)
	t.eq(_stamina(run), base + 80.0, "吃下口粮：耐力上限 +80")
	var passives := BattlePassives.of(run)
	var note: PassiveNote = null
	for p in passives:
		if String((p as PassiveNote).id) == "food:ration":
			note = p
	t.not_null(note, "buff 栏有一格饱食·口粮")
	if note != null:
		t.not_null(note.item, "饱食格带着食物定义（画图标）")
	# 同一种再吃一份：叠加
	var r2 := _add(run, &"ration")
	fm.eat(r2)
	t.eq(fm.count(), 2, "同一种吃两次是两份")
	t.eq(_stamina(run), base + 160.0, "两份口粮：+160（不封顶）")
	t.eq(fm.rows().size(), 1, "并成一行")
	if not fm.rows().is_empty():
		t.eq(int(fm.rows()[0]["count"]), 2, "这一行 ×2")
	# 自然食物护甲构件：按生效中的饱食算
	var input := CompileInput.of(run.effective_baseline())
	FoodArmorPerk.new().compile_into(input, run.board, run)
	var armor := 0.0
	for m in input.baseline_mods:
		if (m as StatModifier).stat == BattleStats.MAX_ARMOR:
			armor += (m as StatModifier).amount
	t.eq(armor, 4.0, "食物护甲：两份白档口粮各 2 点")
	# 存档读档
	var saved := fm.to_dict()
	var again := FoodModule.new()
	again.restore(saved)
	t.eq(again.entries, fm.entries, "存读档：每份剩几步原样")
	t.eq(again.eaten_total, 2, "存读档：吃过几次接着数")
	# 药草囊（量更多）：吃下时在囊里的那份数值 × 囊的倍率
	var pouch := {"id": "ration", "left": 3, "steps": 3, "mult": 1.25}
	t.eq(float(fm.stats_of(pouch)[BattleStats.MAX_STAMINA]), 100.0, "药草囊里吃的口粮：80 × 1.25")
	# 走步：每步少一步，到 0 没了
	for k in run.items.get_def(&"ration").eat_steps + FoodModule.SPREAD:
		run.wait_in_place(1)
	t.eq(fm.count(), 0, "最长的那份也走完之后都过期了")
	t.eq(_stamina(run), base, "过期后耐力上限回到原样")
	# 敌人：不跳过食物（编译入参不填 skip_tags），带着照旧给
	var enemy_board := GridInventory.new(Vector2i(4, 4))
	var er := ItemInstance.create(run.items.get_def(&"ration"))
	er.uid = 9001
	enemy_board.place(er, Vector2i.ZERO)
	var espec := BattleCompiler.compile(enemy_board, CompileInput.new())
	var est := 0.0
	for it in espec.items:
		est += StatMath.to_float((it as CompiledItem).stats.total_of(BattleStats.MAX_STAMINA))
	t.eq(est, 80.0, "敌人带着的口粮照旧给 80")
	Support.cleanup(PREFIX)


static func run_spent_steps(t: TestCase) -> void:
	t.begin("MOD-656 食物按花掉的行动点减：一次等两点减二、免费不减、负重一步花两点减二、暂停期间不补扣、吃之前花的不算")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "_c")
	var run := f.begin(c.chapter, NodeScreens._kit(c), 4)
	if run == null:
		t.check(false, "开局")
		Support.cleanup(PREFIX + "_c")
		return
	f.pick_spawn(run.map.entry_ids[0])
	var fm := FoodModule.of(run)
	var put := func(n: int) -> void:
		fm.entries.assign([{"id": "ration", "left": n, "steps": n, "mult": 1.0, "fruit": false}])
	var left := func() -> int: return int(fm.entries[0]["left"]) if fm.count() > 0 else 0
	put.call(5)
	run.wait_in_place(2)
	t.eq(left.call(), 3, "一次等两点：5 → 3")
	run.travel.wait(1, &"bell")     # 原样结清欠的钟：不发「走完一步」
	t.eq(left.call(), 2, "补付的时间也算")
	run.stepped.emit(run.travel.current_id, &"step")
	t.eq(left.call(), 2, "免费的一步不减")
	run.travel.clock.spend(2)
	t.eq(left.call(), 2, "走到之前还没扣")
	run.stepped.emit(run.travel.current_id, &"step")
	t.eq(fm.count(), 0, "一步花两点：刚好用完就没了")
	put.call(3)
	run.set_module_enabled(&"food", false)
	run.wait_in_place(2)
	run.set_module_enabled(&"food", true)
	run.wait_in_place(1)
	t.eq(left.call(), 2, "暂停期间花的不补扣")
	Support.cleanup(PREFIX + "_c")


static func run_fruit_drinks_roast(t: TestCase) -> void:
	t.begin("458 补充（作者 12-06）：水果生吃给下锅那一行的回血 / 酒水开战带轴 / 篝火与食堂烤肉只看生肉稀有度")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "_b")
	var run := f.begin(c.chapter, NodeScreens._kit(c), 4)
	if run == null:
		t.check(false, "开局")
		Support.cleanup(PREFIX + "_b")
		return
	f.pick_spawn(run.map.entry_ids[0])
	var fm := FoodModule.of(run)
	# 水果
	var berry_def := run.items.get_def(&"wild_berry")
	t.check(FoodModule.is_fruit(berry_def), "野莓是水果")
	t.check(FoodModule.is_edible(berry_def), "水果能生吃")
	t.check(not FoodModule.is_edible(run.items.get_def(&"game_meat")), "生肉不能直接吃")
	var berry := _add(run, &"wild_berry")
	var base_regen := int(run.compile_player().axes.get(StatAxes.REGEN_HP, 0))
	var got := fm.eat(berry)
	t.check(int(got.get("steps", 0)) >= 2 and int(got.get("steps", 0)) <= 4, "水果 3 步 ±1")
	var flat := float(Canteen.entry_of(berry_def).get("flat", 0.0))
	t.check(flat > 0.0, "野莓下锅是固定回血")
	t.eq(int(run.compile_player().axes.get(StatAxes.REGEN_HP, 0)) - base_regen, roundi(flat), "生吃野莓：开战【回春】+%d 层（作者 12-12）" % roundi(flat))
	# 作者 12-12：百分比的水果给【再生】（每层每秒恢复生命上限的 1%），开战挂上
	var pomelo := _add(run, &"honey_pomelo")
	fm.eat(pomelo)
	t.eq(int(run.compile_player().axes.get(StatAxes.REGEN_HP_PCT, 0)), 5, "生吃蜜柚：开战【再生】5 层")
	# 酒水：开战带轴
	var ale := _add(run, &"ale")
	t.check(FoodModule.can_eat(run, ale), "麦酒能喝")
	fm.eat(ale)
	var input := CompileInput.of(run.effective_baseline())
	fm.compile_into(input)
	t.eq(int(input.axes.get(StatAxes.ATTACK_SPEED, 0)), 6, "麦酒：开战加速 6 层")
	t.eq(int(input.axes.get(StatAxes.DAMAGE_TAKEN, 0)), 1, "麦酒：易伤 1 层（取舍）")
	var food_note := false
	for p in BattlePassives.of(run):
		if String((p as PassiveNote).id) == "food:ale":
			food_note = true
	t.check(food_note, "buff 栏有一格饱食·麦酒")
	# 新食物都能吃、说明留空
	for id in [&"vegetable_soup", &"meat_stew", &"dried_fruit", &"candied_fruit", &"ale", &"mead", &"fruit_wine", &"strong_spirits"] + Roast.TIERS:
		var d := run.items.get_def(id)
		t.not_null(d, "%s 在内容库里" % id)
		if d != null:
			t.check(FoodModule.is_edible(d), "%s 能吃" % id)
			t.eq(Names.description_of(d), "", "%s 说明留空（作者写）" % id)
	for i in Roast.TIERS.size():
		t.eq(run.items.get_def(Roast.TIERS[i]).rarity, i, "烤肉第 %d 档稀有度 = %d" % [i, i])
	t.check(not run.items.ids().has(&"roast_meat_0"), "烤肉不进随机来源（只能烤）")
	# 篝火烤肉
	t.check(Roast.is_raw_meat(run.items.get_def(&"game_meat")), "兽肉是生肉")
	t.check(Roast.is_raw_meat(run.items.get_def(&"whole_fowl")), "整禽也是生肉")
	t.check(not Roast.is_raw_meat(run.items.get_def(&"wolf_heart")), "器官不算生肉")
	t.eq(Roast.roast_id(run.items.get_def(&"game_meat")), &"roast_meat_0", "白档生肉 → 烤肉块")
	t.eq(Roast.roast_id(run.items.get_def(&"prime_game_meat")), &"roast_meat_1", "绿档生肉 → 烤肉排")
	t.eq(Roast.roast_id(run.items.get_def(&"vulture_breast")), &"roast_meat_2", "蓝档生肉 → 香烤肉排")
	var meat := _add(run, &"prime_game_meat")
	t.check(not Roast.at_fire(run), "出生点不是篝火")
	t.check(Roast.roast_on_board(run, meat) == null, "不在篝火边烤不了")
	var rest := -1
	for id in run.map.node_ids():
		if NodeEvents.effective_type(run.map.get_node(id)) == &"rest":
			rest = id
			break
	if rest >= 0:
		run.travel.current_id = rest
		t.check(Roast.at_fire(run), "站在休息点上 = 篝火边")
		var roast := Roast.roast_on_board(run, meat)
		t.not_null(roast, "烤成了")
		if roast != null:
			t.eq(roast.def.id, &"roast_meat_1", "上等兽肉（绿）→ 烤肉排（绿）")
			t.check(not run.board.has_item(meat.uid), "生肉没了")
			t.check(run.board.has_item(roast.uid) or run.storage.get_item(roast.uid) != null, "烤肉在棋盘上（放不下落地）")
		_add(run, &"game_meat")
		_add(run, &"meat_scrap")
		t.eq(Roast.roast_all_on_board(run), 2, "全部烤：两件")
	# 食堂烤肉
	var meta := f.meta
	if meta.canteen != null and meta.canteen.store != null:
		var raw := ItemInstance.create(run.items.get_def(&"game_meat"))
		raw.uid = meta.allocate_uid()
		meta.canteen.store.try_add(raw, true)
		var made := Roast.roast_pantry(meta, run.items)
		t.eq(int(made.get(&"roast_meat_0", 0)), 1, "食堂：仓库里的兽肉烤成一件烤肉块")
		t.check(meta.canteen.store.get_item(raw.uid) == null, "食堂：生肉离开食材仓库")
	Support.cleanup(PREFIX + "_b")
