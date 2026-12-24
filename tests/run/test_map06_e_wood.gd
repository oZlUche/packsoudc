## MAP06-E 接进第六张主图：带着修枝刀拔根不花行动钟、够换一块的那片自动收、点过【留着】的不收；
## 野蜂蜜只在这张图的搜索里有；两名首领的战利品；根结带得回仓库、打得出修枝刀
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Roots := preload("res://tests/run/test_map06_roots.gd")
const PANEL := preload("res://ui/game/inventory_panel.gd")
const RootsUi := preload("res://tests/ui/test_map06_roots_ui.gd")
const PREFIX := "map06_roots"
const KNOT := &"root_knot"
const HONEY := &"wild_honey"
const BAND := &"living_band"


static func _content() -> TestSupport.Content:
	var c := TestSupport.load_content("free_mode", ["events", "loadouts"])
	c.chapter = c.chapter.duplicate() as ChapterDef
	c.chapter.root_rule = RootRule.new()
	return c


static func _knots(rs: RunState) -> int:
	return rs.storage.items().filter(func(it: ItemInstance) -> bool: return it.def.id == KNOT).size()


static func run_gather(t: TestCase) -> void:
	t.begin("MAP06-E · 修枝刀：没带不自动收；带着就收满 3 格老根的那片，放在地上、不花行动钟；零头和留着的不收")
	var f := Roots._start(_content())
	t.not_null(f, "开得了局")
	if f == null:
		return
	var rs := f.run
	var m := RootModule.of(rs)
	var bag := Roots._clear(rs)
	var row := bag.filter(func(p: Vector2i) -> bool: return p.y == bag[0].y)
	var got: Array = []
	m.gathered.connect(func(items: Array[ItemInstance]) -> void: got.append_array(items))
	Roots._grow(rs, row.slice(0, 3), 20)
	m.steps = -50     # 这一段不让它长新的
	Roots._step(rs)
	t.eq([rs.board.root_cells().size(), got.size(), m.cost()], [3, 0, 1], "没带刀：不动，拔一片花 1")
	var knife := ItemInstance.create(rs.items.get_def(RootModule.KNIFE))
	t.check(rs.board.try_add(knife), "刀放进包里")
	m.toggle_kept(row[0])
	Roots._step(rs)
	t.eq([rs.board.root_cells().size(), got.size(), m.cost()], [3, 0, 0], "留着的不收；拔根不花行动钟")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	var again := RootModule.make(m.rule)
	again.restore(saved)
	t.eq(again.kept, m.kept, "【留着】进存档")
	m.toggle_kept(row[1])
	t.check(m.kept.is_empty(), "点同一片的另一格也能取消")
	var clock := rs.travel.clock.total
	var before := _knots(rs)
	Roots._step(rs)
	t.eq([rs.board.root_cells().size(), got.size(), _knots(rs) - before, rs.travel.clock.total - clock], [0, 1, 1, 0], "自动收成一块根结，落在地上，不花行动钟")
	Roots._grow(rs, row.slice(0, 2), 20)
	Roots._step(rs)
	t.eq([rs.board.root_cells().size(), got.size()], [2, 1], "只有 2 格老根：不收")
	knife.set_staked(true)
	t.eq(m.cost(), 1, "押出去的刀不算带着")
	S.cleanup(PREFIX)


static func frame_keep(t: TestCase, root: Window) -> void:
	t.begin("MAP06-E · 点根须的小牌：带着修枝刀多一个【留着】，点了变【不留了】、那格扎上红绳")
	var f := Roots._start(_content())
	if f == null:
		t.check(false, "开得了局")
		return
	var rs := f.run
	var bag := Roots._clear(rs)
	Roots._grow(rs, [bag[0]], 9)
	var panel := PANEL.new()
	root.add_child(panel)
	panel.setup(rs, UiPalette.cjk_font())
	panel.enable_roots(func(at: Vector2i) -> void: f.pull_roots(at))
	RootsUi._press(panel.board_view, bag[0])
	t.check(panel.root_note.visible and panel.root_note.keep_key == null, "没带刀没有这颗")
	rs.board.try_add(ItemInstance.create(rs.items.get_def(RootModule.KNIFE)))
	RootsUi._press(panel.board_view, bag[0])
	t.eq(panel.root_note.keep_key.text, UiText.t("root.keep"), "带着刀有【留着】")
	panel.root_note.keep_key.pressed.emit()
	t.eq(panel.board_view.root_kept, [bag[0]] as Array[Vector2i], "记号画在那一格")
	RootsUi._press(panel.board_view, bag[0])
	t.eq(panel.root_note.keep_key.text, UiText.t("root.unkeep"), "再点是【不留了】")
	panel.queue_free()
	S.cleanup(PREFIX)


static func run_chapter(t: TestCase) -> void:
	t.begin("MAP06-E · 缠根林海：背包长根须、老根换根结；野蜂蜜只在这张图进搜索")
	var wood := load("res://data/chapters/tangled_wood.tres") as ChapterDef
	t.not_null(wood.root_rule, "这张图长根须")
	if wood.root_rule != null:
		t.eq([wood.root_rule.steps_per_root, wood.root_rule.old_after, wood.root_rule.cells_per_knot, wood.root_rule.knot_item], [3, 6, 3, KNOT], "3 步一格、6 步变老、3 格换一块根结")
	var db := TestSupport.load_content("free_mode", []).items
	t.check(not db.ids().has(HONEY), "别的图搜不到野蜂蜜")
	db.set_local(wood.local_items)
	t.check(db.ids().has(HONEY), "这张图搜得到")
	t.check(SearchSession.weight_mult(db.get_def(HONEY), {"plant": 1.6}) > SearchSession.weight_mult(db.get_def(HONEY), {}), "药圃里更容易搜到")
	db.set_local([] as Array[StringName])


static func run_spoils(t: TestCase) -> void:
	t.begin("MAP06-E · 首领战利品：合抱老树必得树心木，驮蜂巢的熊必得野蜂蜜；活根环各约一半")
	var c := TestSupport.load_content("free_mode", [])
	var pool := load("res://data/enemy_pools/tangled_wood.tres") as EnemyPool
	var sure := {&"elder_tree": &"heartwood", &"hive_bear": HONEY}
	for who: StringName in sure:
		var def := c.enemies.enemy(who)
		t.not_null(def, "有 %s" % who)
		if def == null:
			continue
		t.eq(def.loot_chance, {sure[who]: 1, BAND: 0.5}, "%s 的掉落表" % who)
		var bands := 0
		for s in 60:
			var rng := RandomNumberGenerator.new()
			rng.seed = s
			var spoils: Array = (EnemyPlacer.build_content(def, pool, c.items, 3, rng)["content"] as Dictionary).get("spoils", [])
			if spoils.count(String(sure[who])) != 1:
				t.eq(spoils.count(String(sure[who])), 1, "%s 种子 %d 必得" % [who, s])
			bands += spoils.count(String(BAND))
		t.check(bands >= 18 and bands <= 42, "活根环 60 局里 %d 次" % bands)
