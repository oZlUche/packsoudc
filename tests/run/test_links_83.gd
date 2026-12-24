extends RefCounted

const Rules := preload("res://core/run/role_rules.gd")
const Moves := preload("res://core/run/roles/scavenger_run.gd")
const Ledger := preload("res://tests/run/test_p02_ledger.gd")


static func run_salvage(t: TestCase) -> void:
	t.begin("拆东补西 · 注入牌权，只读正式拆分来源")
	var r := Ledger.Preview._run(Ledger.Base._content(), 5)
	t.check(r.pick_spawn(r.map.entry_ids[0]), "出生")
	r.character_id = &"scavenger"
	var lv := LevelModule.of(r)
	var board := r.board
	r.board = GridInventory.new(Vector2i(9, 9), 97)
	var source := ItemInstance.create(r.items.get_def(&"brass_plating"))
	var target := ItemInstance.create(r.items.get_def(&"tower_shield"))
	source.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "rolls": [{"id": "flat", "value": ItemAffixes.value_of(&"flat", source.def)}]}
	t.check(r.board.try_add(source) and r.board.try_add(target), "自有装备")
	var before := r.board.to_dict()
	t.check(Moves.options(r, source, target).is_empty(), "无牌无入口")
	lv.taken["card_scavenger_transfer"] = 1
	lv.taken["card_scavenger_clean"] = 3
	for i in 4:
		lv.taken["card_scavenger_retain"] = i
		var rows := Moves.options(r, source, target)
		t.eq(rows.size(), 1, "兼容词条唯一空位")
		if not rows.is_empty():
			t.eq(rows[0].chance, i * 25, "物尽其用按级")
			t.eq(rows[0].parts.size(), 2, "只取原表，不叠拆得干净")
	t.check(Moves.options(r, target, source).is_empty(), "非拆分来源拒绝")
	t.eq(r.board.to_dict(), before, "保留两件及原词条")
	r.board = board
	r.dispose()


static func run_order(t: TestCase) -> void:
	t.begin("避忌 · 拒绝不可达的候选顺序")
	var pool := ["rest", "shop", "search", "event", "chest"]
	var row := AstrologerChart.Redraw.start(pool, 2)
	row.cards.reverse()
	t.check(not AstrologerChart.Redraw.valid(pool, row, 2), "未刷新不能颠倒")
	t.check(AstrologerChart.Redraw.replace_one(pool, row, 0).is_empty(), "错序不能继续刷新")
	row = AstrologerChart.Redraw.start(pool, 2)
	row.cursor = 4
	row.left = 1
	t.check(not AstrologerChart.Redraw.valid(pool, row, 2), "刷新后应当出现最新类型")
