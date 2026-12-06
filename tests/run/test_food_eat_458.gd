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
	t.check(not FoodModule.is_edible(run.items.get_def(&"wild_berry")), "水果（食材）局内不能生吃")
	var got := fm.eat(ration)
	t.check(not got.is_empty(), "吃下了")
	t.check(not run.board.has_item(ration.uid), "吃下就从棋盘上拿走")
	var steps := int(got["steps"])
	t.check(steps >= 5 and steps <= 7, "口粮 6 步 ±1（%d）" % steps)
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
	for k in 8:
		run.stepped.emit(run.travel.current_id, &"test")
	t.eq(fm.count(), 0, "走 8 步之后都过期了")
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
