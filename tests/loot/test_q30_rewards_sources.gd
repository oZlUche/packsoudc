extends RefCounted


static func _roll(db: ItemDatabase, content: Dictionary, rule: DropRule, ctx: LootContext, tracked: bool = true) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return DropResolver.roll(content, rule, ctx, db, rng, true, false, false, tracked)


static func _rng(chance: int, kind: int = 60) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	for i in 50000:
		rng.seed = i
		if rng.randi_range(1, 100) == chance and rng.randi_range(1, 100) == kind:
			rng.seed = i
			return rng
	return null


static func run_sources(t: TestCase) -> void:
	t.begin("Q30 原掉落与逐份来源")
	var db := TestSupport.load_content("free_mode", ["events"]).items
	var ctx := LootContext.new()
	ctx.drop_owned_chance = StatMath.ONE
	var rule := DropRule.new()
	var content := {"items": [{"id": "mainspring"}]}
	var ordinary := _roll(db, content, rule, ctx)
	var plain := ordinary.duplicate(true)
	plain.erase("core_sources")
	t.eq(plain, _roll(db, content, rule, ctx, false), "不开记录时同序同保底")
	t.eq(ordinary.core_sources[0].slot, 0, "概率来源")
	content.guaranteed_drops = ["mainspring"]
	var protected := _roll(db, content, rule, ctx)
	t.eq(protected.dropped, ordinary.dropped, "单件同表")
	t.check(protected.core_sources[0].is_empty(), "单件实际抵数")
	var events := NodeEvents.new()
	events.drop_rule = rule
	events.items = db
	var node := MapNode.new()
	node.content = content
	events._bless_rolled(node, protected)
	t.check(protected.core_sources[0].is_empty(), "赐福未启用也保护")
	content.items.append({"id":"mainspring"})
	var pair := _roll(db, content, rule, ctx)
	t.eq(pair.core_sources[1].slot, 1, "多余普通仍可换")
	events.hooks.register(&"bless_substitute", func(ids, _a, _b, _rng): return ids)
	events._bless_rolled(node, pair)
	t.eq(pair.core_sources[0].slot, 1, "普通前移")
	t.check(pair.core_sources[1].is_empty(), "必掉移尾")
	var choice := CoreRewards.resolve(&"great_clock", 0, false, content, pair, db, _rng(25))
	t.eq(choice.get("item"), "brass_gear", "蓝30同格数")
	pair.bags = [] as Array[StringName]
	var packed := CoreRewards.pack(content, pair, db, choice)
	t.eq(pair.dropped, [&"brass_gear", &"mainspring"], "只换普通一件")
	t.eq(packed.items().size(), 2 + pair.treasure.size(), "不丢保底")
	for level in [0, 3, 4, 8, 9, 12]:
		var bound := 35 if level >= 9 else 30 if level >= 4 else 25
		for offset in [0, 1]:
			var chosen := CoreRewards.resolve(&"great_clock", level, false, {}, ordinary, db, _rng(bound + offset))
			t.eq(chosen.get("kind") == "item", offset == 0, "进阶边界")
	t.check(CoreRewards.resolve(&"grand_magus", 0, false, {}, ordinary, db, _rng(1)).is_empty(), "缺材料不补抽")
	t.check(CoreRewards.resolve(&"great_clock", 0, false, {}, ordinary, db, _rng(1, 61)).is_empty(), "无等值不补抽")
	t.eq(CoreRewards.resolve(&"great_clock", 0, false, {}, ordinary, db, _rng(1, 91)).kind, "clue", "仅线索")
	t.check(CoreRewards.resolve(&"great_clock", 0, true, {}, ordinary, db, _rng(1, 91)).get("kind") != "clue", "已知移除")
	t.eq(CoreRewards.resolve(&"great_clock", 0, false, content, protected, db, _rng(90)).kind, "clue", "无普通位")
	t.check(CoreRewards.resolve(&"great_clock", 0, true, content, protected, db, _rng(90)).is_empty(), "不重复")
	for id in ["mainspring", "brass_gear"]:
		for key in [CrystalRoll.CHARGES, ItemInstance.QUALITY_KEY]:
			var extra := {"id":id}
			extra[key] = 1
			var guarded := {"items":[{"id":"mainspring"},extra]}
			t.check(CoreRewards.resolve(&"great_clock", 0, false, guarded, ordinary, db, _rng(1)).is_empty(), "双向回填歧义")
	var faith := &""
	for id in db.ids():
		if db.get_def(id).has_faith():
			faith = id
			break
	t.check(faith != &"", "信仰定义")
	var batch := _roll(db, {"items":content.items}, rule, ctx)
	node.content = {}
	events.hooks.register(&"bless_substitute", func(ids, _a, _b, _rng): return [faith, ids[1]])
	events._bless_rolled(node, batch)
	t.check(batch.core_sources[0].is_empty(), "变体退出")
	events._strip_faith(batch)
	t.eq(batch.core_sources.size(), 1, "移除变体")
	t.eq(batch.core_sources[0].slot, 1, "过滤后同一来源")
	CoreRewards.align(batch, [&"other"])
	t.check(CoreRewards.resolve(&"great_clock", 0, false, {}, batch, db, _rng(1)).is_empty(), "来源不明不补线索")
	# 同款歧义排除不连累其他组。实际进入尸体的品质与剩余次数必须与原队列相同。
	var gear := {"items": [{"id":"shortsword", ItemInstance.QUALITY_KEY:2},
		{"id":"fire_crystal_low", CrystalRoll.CHARGES:1}, {"id":"mainspring"}]}
	var group := _roll(db, gear, rule, ctx)
	group.bags = [] as Array[StringName]
	var swap := CoreRewards.resolve(&"great_clock", 0, false, gear, group, db, _rng(1))
	t.eq(swap.get("slot"), 2, "跳过有状态物")
	var box := CoreRewards.pack(gear, group, db, swap)
	var actual := {}
	for inst in box.items():
		if inst.def.id == &"shortsword":
			actual["quality"] = inst.quality()
		elif inst.def.id == &"fire_crystal_low":
			actual["charges"] = inst.charges()
	t.eq(actual, {"quality":2, "charges":1}, "实物回填无损")
	print("RESTORED ", actual, " swap=", swap)
	var no_drop := LootContext.new()
	no_drop.drop_mult = 0.0
	rule.min_drops = 1
	var filled := _roll(db, {"items":[{"id":"mainspring"}]}, rule, no_drop)
	t.eq(filled.core_sources, [{}], "最低件数补足保护")
	rule.carried_always_drop = true
	var carried := _roll(db, {"items":[{"id":"mainspring","carried":true}]}, rule, ctx)
	t.eq(carried.core_sources, [{}], "携带必掉保护")
	var changed := ordinary.duplicate(true)
	changed.dropped.append(&"brass_gear")
	CoreRewards.align(changed, ordinary.dropped)
	t.check(changed.core_sources[1].is_empty() and changed.core_sources[0].slot == 0, "尾部追加保护")
