## 敌人的核心区（作者 2026-12-23）：武器和它的增益、受益件整块放，散件只随机放一遍，放不下的换更小的
extends RefCounted


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func run_open_mask(t: TestCase) -> void:
	t.begin("核心区 · 一次算完整盘的空格，和逐格问能不能放一致（包、只收某类的包、已占的格都算）")
	var c := TestSupport.load_content("free_mode")
	var board := GridInventory.new(Vector2i(7, 5), 0, true)
	for id in [&"bag_leather", &"belt_potion", &"bag_small"]:
		board.try_add(ItemInstance.create(c.items.get_def(id)))
	board.try_add(ItemInstance.create(c.items.get_def(&"salve")))
	for id in [&"knife", &"salve", &"longbow", &"shortsword", &"round_shield"]:
		var d := c.items.get_def(id)
		var slow: Array = []
		for rot in d.shape.distinct_rotation_count():
			for y in board.size.y:
				for x in board.size.x:
					if board.can_place_def(d, Vector2i(x, y), rot):
						slow.append([Vector2i(x, y), rot])
		t.eq(EnemyPlacer._fits(board, d, false), slow, "%s：落点一样" % id)


static func run_block_links(t: TestCase) -> void:
	t.begin("核心区 · 每种拼法里跟着的件都挨着生效，转哪个方向都一样；换种子位置会变")
	var c := TestSupport.load_content("free_mode")
	var spots := {}
	for pair in [[&"longbow", &"arrows"], [&"magic_staff", &"fire_crystal"]]:
		var defs: Array[ItemDef] = [c.items.get_def(pair[0]), c.items.get_def(pair[1])]
		t.check(not CoreBlock.layouts(defs).is_empty(), "%s 有拼法" % pair[0])
		for s in 20:
			var board := GridInventory.new(Vector2i(8, 6))
			var insts := {}
			t.eq(CoreBlock.place(board, defs, [0, 1], _rng(s), insts).size(), 0, "%s 种子 %d：整组都在" % [pair[0], s])
			var holder := int(BattleCompiler.load_assignments(board).get((insts[1] as ItemInstance).uid, -1))
			t.eq(holder, (insts[0] as ItemInstance).uid, "%s 种子 %d：装在武器上" % [pair[0], s])
			spots["%s %s" % [insts[0].origin, insts[0].rotation]] = true
	t.check(spots.size() > 10, "位置和朝向会变（%d 种）" % spots.size())


static func run_too_big(t: TestCase) -> void:
	t.begin("核心区 · 棋盘装不下整块时一件不摆、全部退回当散件")
	var c := TestSupport.load_content("free_mode")
	var defs: Array[ItemDef] = [c.items.get_def(&"longbow"), c.items.get_def(&"arrows")]
	var board := GridInventory.new(Vector2i(2, 2))
	t.eq(CoreBlock.place(board, defs, [0, 1], _rng(1), {}).size(), 2, "两件都退回")
	t.eq(board.item_count(), 0, "棋盘原样")


static func run_swap_smaller(t: TestCase) -> void:
	t.begin("核心区 · 放不下的换更小的：补进来的一定比上限小，身上已有的不重复补，满了就停")
	var c := TestSupport.load_content("free_mode")
	var pool: Array[StringName] = [&"longbow", &"shortsword", &"knife", &"salve"]
	for s in 10:
		var board := GridInventory.new(Vector2i(3, 2))
		var placed: Array = []
		var limit := c.items.get_def(&"shortsword").cell_count()
		while EnemyPlacer._place_smaller(board, pool, limit, c.items, placed, _rng(s)):
			pass
		var ids := placed.map(func(e: Dictionary) -> String: return e["id"])
		t.check(not ids.is_empty() and not ids.has("longbow") and not ids.has("shortsword"), "种子 %d：只补更小的 %s" % [s, ids])
		for id in ids:
			t.eq(ids.count(id), 1, "种子 %d：%s 只有一件" % [s, id])
