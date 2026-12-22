extends RefCounted

const B := preload("res://core/run/scavenger_bundle.gd")
const Rules := preload("res://core/run/role_rules.gd")


static func run_positive(t: TestCase) -> void:
	t.begin("sort_85_positive")
	var run := _make_run(8501, true)
	if run == null or int(Rules.rank(run, "ballast")) <= 0:
		t.check(false, "需要取得压舱")
		return
	var rows: Array[Dictionary] = B.sort_preview(run)
	t.eq(rows.size(), 4, "仅纯组件既有稀有度，按档唯一")
	if rows.size() != 4:
		return
	var sorting := int(Rules.rank(run, "sort"))
	var expected_order := [0, 1, 2, 5]
	for i in expected_order.size():
		var row: Dictionary = rows[i]
		var rarity := int(expected_order[i])
		t.eq(int(row.get("rarity", -1)), rarity, "稳定升序")
		t.check(typeof(row.get("before")) == TYPE_INT and typeof(row.get("after")) == TYPE_INT, "整数")
		t.eq(int(row.get("before", -1)), _expected(run, rarity, sorting), "旧档含扎紧")
		t.eq(int(row.get("after", -1)), _expected(run, rarity, sorting + 1), "新档含扎紧")
		t.check(int(row.get("after", 0)) > int(row.get("before", 0)), "分拣提升")
	t.check(_row(rows, 3).is_empty(), "排除材料")
	t.check(_row(rows, 4).is_empty(), "排除可用装备")
	t.eq(int(_row(rows, 0).get("before", -1)), B.capacity(run, run.items.get_def(&"sort_comp_0a")), "复用现有容量")


static func run_negative(t: TestCase) -> void:
	t.begin("sort_85_negative")
	t.eq(B.sort_preview(null).size(), 0, "空运行")
	var other := _make_run(8510, false)
	other.character_id = &"mechanist"
	t.eq(B.sort_preview(other).size(), 0, "非角色不预告")
	var empty_catalog := _make_run(8511, true)
	if int(Rules.rank(empty_catalog, "ballast")) <= 0:
		t.check(false, "压舱前置")
		return
	empty_catalog.items = ItemDatabase.new()
	t.eq(B.sort_preview(empty_catalog).size(), 0, "无纯组件不显示")
	var maxed := _make_run(8512, true)
	var lv = LevelModule.of(maxed)
	if lv == null:
		t.check(false, "等级模块")
		return
	_set_taken(lv, &"card_scavenger_sort", 3)
	t.check(not lv.eligible(&"card_scavenger_sort"), "达到上限")
	t.eq(B.sort_preview(maxed).size(), 0, "上限空预览")
	var paused_run := _make_run(8513, true)
	var paused_lv = LevelModule.of(paused_run)
	if paused_lv == null:
		t.check(false, "等级模块")
		return
	paused_lv.paused = true
	t.eq(B.sort_preview(paused_run).size(), 0, "暂停不预告")
	var sealed_run := _make_run(8514, true)
	var sealed_db := sealed_run.items as ItemDatabase
	_add(sealed_db, &"sort_sealed_3", 3, [&"component"])
	var sealed_def := sealed_db.get_def(&"sort_sealed_3")
	_seal(sealed_def)
	t.check(_row(B.sort_preview(sealed_run), 3).is_empty(), "封存定义不显色")


static func run_seed_rank_stability(t: TestCase) -> void:
	t.begin("sort_85_seed_rank_stability")
	var run := _make_run(8530, true)
	if int(Rules.rank(run, "ballast")) <= 0:
		t.check(false, "需要压舱")
		return
	var first: Array[Dictionary] = B.sort_preview(run)
	t.check(not first.is_empty(), "存在预览")
	var second: Array[Dictionary] = B.sort_preview(run)
	t.eq(second, first, "重复计算一致")
	var original_seed := run.run_seed
	var seed_changed := false
	for delta in range(1, 9):
		run.run_seed = original_seed + delta
		var alt: Array[Dictionary] = B.sort_preview(run)
		for rarity in [2, 5]:
			var base_row := _row(first, int(rarity))
			var alt_row := _row(alt, int(rarity))
			if not base_row.is_empty() and not alt_row.is_empty() \
					and (int(base_row.get("before", -1)) != int(alt_row.get("before", -1)) \
					or int(base_row.get("after", -1)) != int(alt_row.get("after", -1))):
				seed_changed = true
		if seed_changed:
			break
	run.run_seed = original_seed
	t.check(seed_changed, "稀有档由种子确定")
	t.eq(B.sort_preview(run), first, "恢复相同种子一致")
	var lv = LevelModule.of(run)
	if lv != null and lv.eligible(&"card_scavenger_sort"):
		var before_rank := int(Rules.rank(run, "sort"))
		if _take_card(lv, &"card_scavenger_sort"):
			var after_rank := int(Rules.rank(run, "sort"))
			t.check(after_rank > before_rank, "选择后档位推进")
			var progressed: Array[Dictionary] = B.sort_preview(run)
			if lv.eligible(&"card_scavenger_sort"):
				t.check(not progressed.is_empty(), "未满仍预览")
				for row in progressed:
					var rarity := int(row.get("rarity", -1))
					t.eq(int(row.get("before", -1)), _expected(run, rarity, after_rank), "按新档重算")
					t.eq(int(row.get("after", -1)), _expected(run, rarity, after_rank + 1), "按下一档重算")
			else:
				t.eq(progressed.size(), 0, "选满后空")


static func _make_run(seed_num: int, with_ballast: bool) -> RunState:
	var run := RunState.new()
	run.character_id = &"scavenger"
	run.run_seed = seed_num
	run.board = GridInventory.new(Vector2i(8, 8), seed_num + 100, true)
	run.storage = ItemStash.new(seed_num + 101, 8)
	var db := ItemDatabase.new()
	run.items = db
	_add(db, &"sort_comp_0a", 0, [&"component"])
	_add(db, &"sort_comp_0b", 0, [&"component"])
	_add(db, &"sort_comp_1", 1, [&"component"])
	_add(db, &"sort_comp_2", 2, [&"component"])
	_add(db, &"sort_comp_5", 5, [&"component"])
	_add(db, &"sort_material_3", 3, [&"material"])
	_add(db, &"sort_bag_4", 4, [&"component"], true)
	var lv := _attach_level(run)
	if with_ballast and lv != null:
		_set_taken(lv, &"card_scavenger_ballast", 1)
	return run


static func _attach_level(run: RunState) -> LevelModule:
	var lv := LevelModule.new()
	run.modules[LevelModule.ID] = lv
	lv.install(run)
	return lv


static func _set_taken(lv: LevelModule, card: StringName, count: int) -> void:
	lv.taken[String(card)] = count


static func _add(db: ItemDatabase, id: StringName, rarity: int, tags: Array, bag := false) -> void:
	var def := ItemDef.new()
	def.id = id
	def.rarity = rarity
	def.shape = ItemShape.from_bits("1")
	for tag in tags:
		def.tags.append(StringName(tag))
	def.is_bag = bag
	db.register(def)


static func _seal(def: ItemDef) -> void:
	def.tags.append(ItemDef.SEALED)


static func _take_card(lv, card: StringName) -> bool:
	if lv == null:
		return false
	for i in 200:
		if lv.pending() <= 0:
			var old_level := int(lv.level())
			lv.gain(lv.rules().cost_at(int(lv.level())), &"test")
			if int(lv.pending()) <= 0 and int(lv.level()) <= old_level:
				return false
		if not lv.eligible(card):
			lv.pick(0)
			continue
		if lv._next_is_qual() != lv.rules().is_qual(card):
			lv.pick(0)
			continue
		var offered = lv.offer()
		var slot := int(offered.find(card))
		if slot >= 0:
			return lv.pick(slot) == card
		lv.pick(0)
	return false


static func _expected(run: RunState, rarity: int, sorting: int) -> int:
	var bind_rank := int(Rules.rank(run, "bind"))
	if rarity < 2:
		return (10 + 5 * sorting + bind_rank) * (2 if rarity == 0 else 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:sort:%d" % [run.run_seed, rarity])
	var cap := 1
	for i in sorting:
		cap += rng.randi_range(1, 3 if rarity == 2 else 2)
	return cap


static func _row(rows, rarity: int) -> Dictionary:
	for raw in rows:
		var row: Dictionary = raw
		if int(row.get("rarity", -1)) == rarity:
			return row
	return {}
