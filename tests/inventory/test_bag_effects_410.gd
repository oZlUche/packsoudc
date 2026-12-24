## 410（作者 11-28「背包的效果……使里面的道具获得额外强化」，确认台 123~127 按推荐）：
## 包的效果只给对口的那类道具（[member ItemDef.bag_target_tags]），不对口的放得进、没有加成；
## 包内数值倍率（药草囊）、给出去的加成倍率（箭囊、工具卷）、猎囊卖价负重
extends RefCounted


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _put(board: GridInventory, db: ItemDatabase, id: StringName, at: Vector2i, rot: int = 0) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), rot)
	board.place(inst, at, rot)
	return inst


static func _board() -> GridInventory:
	return GridInventory.new(Vector2i(6, 4), 1, true)


static func run_fanny_pack(t: TestCase) -> void:
	t.begin("410 · ① 腰包：包里的武器耗耐力 −20%、急速 +12%（BAG-EVEN-02）；不是武器的什么都不加（以前每件耐力回复 +0.5）")
	var db := _db()
	var board := _board()
	_put(board, db, &"fanny_pack", Vector2i(0, 0))
	var knife := _put(board, db, &"knife", Vector2i(0, 0), 1)
	_put(board, db, &"fanny_pack", Vector2i(0, 2))
	var ration := _put(board, db, &"ration", Vector2i(0, 2))
	t.check(board.has_item(knife.uid) and board.has_item(ration.uid), "摆上了")
	var spec := BattleCompiler.compile(board, CompileInput.new())
	t.eq(spec.item_of(knife.uid).stats.percent_factor(BattleStats.STAMINA_COST), StatMath.from_float(0.8), "匕首：耗耐力 ×0.8")
	t.eq(spec.item_of(knife.uid).stats.percent_factor(BattleStats.HASTE), StatMath.from_float(1.12), "匕首：急速 ×1.12")
	t.eq(spec.item_of(ration.uid).stats.total_of(BattleStats.MAX_STAMINA), StatMath.from_float(80.0), "口粮：照旧（不对口）")


static func _heal_of(item: CompiledItem) -> float:
	for r in item.rules:
		for e in (r as AbilityRule).effects:
			if e is ChangeResource:
				return (e as ChangeResource).amount
	return 0.0


static func run_herb_pouch(t: TestCase) -> void:
	t.begin("410 · ② 药草囊：包里的药回得多 25%、食物给的耐力和生命多 25%（取整）；定义不改")
	var db := _db()
	var board := _board()
	_put(board, db, &"herb_pouch", Vector2i(0, 0))
	var draught := _put(board, db, &"healing_draught", Vector2i(0, 0))
	var ration := _put(board, db, &"ration", Vector2i(1, 0))
	_put(board, db, &"bag_small", Vector2i(4, 0))
	var outside := _put(board, db, &"healing_draught", Vector2i(4, 0))
	var spec := BattleCompiler.compile(board, CompileInput.new())
	t.eq(_heal_of(spec.item_of(draught.uid)), 135.0, "治愈药剂：108 → 135")
	t.eq(_heal_of(spec.item_of(outside.uid)), 108.0, "小包里的：照旧")
	t.eq(spec.item_of(ration.uid).stats.total_of(BattleStats.MAX_STAMINA), StatMath.from_float(100.0), "口粮耐力上限：80 → 100")
	t.eq(_heal_of_def(db.get_def(&"healing_draught")), 108.0, "定义没被改")


static func _uses_of(item: CompiledItem) -> int:
	for r in item.rules:
		for c in (r as AbilityRule).costs:
			if c is UsesCost:
				return (c as UsesCost).max_uses
	return 0


static func run_potion_belt(t: TestCase) -> void:
	t.begin("443 · 药水带：包里限次的药每场多用 1 次；不限次的、食物、包外的照旧；定义不改")
	var db := _db()
	var board := _board()
	_put(board, db, &"belt_potion", Vector2i(0, 0))
	var salve := _put(board, db, &"salve", Vector2i(0, 0))
	var draught := _put(board, db, &"healing_draught", Vector2i(0, 1))
	_put(board, db, &"belt_potion", Vector2i(1, 0))
	var strong := _put(board, db, &"strong_salve", Vector2i(1, 0))
	var bandage := _put(board, db, &"bandage", Vector2i(1, 1))
	var ration := _put(board, db, &"ration", Vector2i(1, 2))
	_put(board, db, &"bag_small", Vector2i(4, 0))
	var outside := _put(board, db, &"salve", Vector2i(4, 0))
	t.check(board.has_item(draught.uid) and board.has_item(ration.uid), "摆上了")
	var spec := BattleCompiler.compile(board, CompileInput.new())
	t.eq(_uses_of(spec.item_of(salve.uid)), 2, "伤药：1 → 2 次")
	t.eq(_uses_of(spec.item_of(strong.uid)), 3, "浓缩伤药：2 → 3 次")
	t.eq(_uses_of(spec.item_of(draught.uid)), 4, "治愈药剂：3 → 4 次")
	t.eq(_uses_of(spec.item_of(outside.uid)), 1, "小包里的伤药：照旧 1 次")
	t.eq(_uses_of(spec.item_of(bandage.uid)), 0, "纱布不限次：没有次数可加")
	t.eq(spec.item_of(ration.uid).stats.total_of(BattleStats.MAX_STAMINA), StatMath.from_float(80.0), "口粮：照旧（不对口）")
	t.eq(_heal_of(spec.item_of(salve.uid)), 45.0, "回复量不变")
	t.eq(spec.item_of(salve.uid).stats.percent_factor(BattleStats.HASTE), StatMath.ONE, "不再加速")
	var def_uses := 0
	for r in db.get_def(&"salve").combat.rules:
		for c in (r as AbilityRule).costs:
			if c is UsesCost:
				def_uses = (c as UsesCost).max_uses
	t.eq(def_uses, 1, "定义没被改")


static func _heal_of_def(def: ItemDef) -> float:
	for r in def.combat.rules:
		for e in (r as AbilityRule).effects:
			if e is ChangeResource:
				return (e as ChangeResource).amount
	return 0.0


static func run_studded_satchel(t: TestCase) -> void:
	t.begin("410 · ③ 铆钉挎包：包里的防具护甲 +25%；不是防具和盾的不加（以前每件护甲 +5）")
	var db := _db()
	var board := _board()
	_put(board, db, &"studded_satchel", Vector2i(0, 0))
	var armor := _put(board, db, &"studded_leather", Vector2i(0, 0))
	_put(board, db, &"studded_satchel", Vector2i(2, 0))
	var knife := _put(board, db, &"knife", Vector2i(2, 0))
	var spec := BattleCompiler.compile(board, CompileInput.new())
	t.eq(spec.item_of(armor.uid).stats.total_of(BattleStats.MAX_ARMOR), StatMath.from_float(112.5), "镶钉皮甲：90 × 1.25")
	t.eq(spec.item_of(knife.uid).stats.total_of(BattleStats.MAX_ARMOR), 0, "匕首：不加")


static func run_give_mult(t: TestCase) -> void:
	t.begin("410 · ④ 箭囊里的箭给弓的伤害 +50%、工具卷里的晶石和配件给出去的加成 +50%；包外 ×1")
	var db := _db()
	var board := _board()
	_put(board, db, &"quiver", Vector2i(0, 0))
	var arrows := _put(board, db, &"arrows", Vector2i(0, 0))
	_put(board, db, &"tool_roll", Vector2i(1, 3))
	var gear := _put(board, db, &"gear_arm", Vector2i(1, 3), 1)
	var loose := _put(board, db, &"arrows", Vector2i(5, 0))
	t.check(board.has_item(gear.uid), "齿轮臂摆进工具卷")
	t.eq(BattleCompiler.give_mult_of(board, arrows.uid), 1.5, "箭囊里的箭 ×1.5")
	t.eq(BattleCompiler.give_mult_of(board, gear.uid), 1.5, "工具卷里的齿轮臂 ×1.5")
	t.eq(BattleCompiler.give_mult_of(board, loose.uid), 1.0, "包外 ×1")
	var entry := BattleCompiler.loaded_entry_of(arrows.def, arrows.uid, BattleCompiler.give_mult_of(board, arrows.uid))
	t.eq(int(entry["damage"]), StatMath.from_float(9.0), "木箭：+6 → +9")
	var m := BattleCompiler.scaled_mod(gear.def.adjacency.grant_mods[0], 1.5)
	t.eq(m.amount, 15.0, "齿轮臂给邻居的出手快 10% → 15%")


static func run_hunting_bag(t: TestCase) -> void:
	t.begin("410 · ⑤ 猎囊：里面的兽材卖价 +50%、负重减半（不再给伤害）")
	var db := _db()
	var bag := db.get_def(&"hunting_bag")
	t.eq(bag.bag_mods.size(), 0, "没有伤害加成了")
	t.eq([bag.bag_value_mult, bag.bag_weight_mult], [1.5, 0.5], "卖价 ×1.5、负重 ×0.5")


static func run_tooltip(t: TestCase) -> void:
	t.begin("410 · ⑥ 悬浮窗：「包里的某类：效果」一行")
	var db := _db()
	var want := {
		"fanny_pack": "　包里的武器：耐力消耗 -20%，急速 +12%",
		"herb_pouch": "　包里的药剂和食物：数值 +25%",
		"belt_potion": "　包里的药剂：每场多用 1 次",
		"studded_satchel": "　包里的防具和盾：护甲 +25%，格挡 +2",
		"quiver": "　包里的弹药：给别的道具的加成 +50%",
		"tool_roll": "　包里的晶石和零件：给别的道具的加成 +50%",
		"hunting_bag": "",
	}
	for id in want:
		t.eq(ItemTooltip.bag_effect_line(db.get_def(StringName(id))), String(want[id]), id)
	t.check(ItemTooltip.bag_effect_line(db.get_def(&"war_pack")).begins_with("　包里每件东西："), "没写对象的：包里每件东西")
