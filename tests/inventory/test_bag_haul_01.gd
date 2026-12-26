## BAG-HAUL-01：运输架、活扣肩带（蓝紫金）减材料计重，只取最高、最低 0；折返包走回实际走过的路时袋内按一半算这一步的超重
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const IDS: Array[StringName] = [&"cargo_rack", &"cargo_rack_braced", &"cargo_rack_master", &"slip_strap", &"slip_strap_padded", &"slip_strap_twin", &"return_pack"]


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _put(board: GridInventory, db: ItemDatabase, id: StringName, at: Vector2i, rot: int = 0, extra := 0) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), rot)
	if extra != 0:
		inst.state[ItemInstance.WEIGHT_ADD_KEY] = extra
	return inst if board.place(inst, at, rot) else null


## 设计稿的例子：上排左 3、中 5、右 3，下排空
static func _example(db: ItemDatabase, rack: StringName) -> Dictionary:
	var board := GridInventory.new(Vector2i(6, 4), 1, true)
	_put(board, db, rack, Vector2i(0, 0))
	return {"board": board, "l": _put(board, db, &"copper_ore", Vector2i(0, 0)), "m": _put(board, db, &"copper_ore", Vector2i(1, 0), 0, 2),
		"r": _put(board, db, &"copper_ore", Vector2i(2, 0))}


static func _net(board: GridInventory) -> int:
	return ItemWeight.total(board) - HaulRelief.total(board)


static func run_catalog(t: TestCase) -> void:
	t.begin("BAG-HAUL-01 · 七件都在、稀有度按档、形状按设计；包进普通包池，肩带走普通搜索")
	var db := _db()
	var want := {&"cargo_rack": [2, true, 6], &"cargo_rack_braced": [3, true, 6], &"cargo_rack_master": [4, true, 6],
		&"slip_strap": [2, false, 2], &"slip_strap_padded": [3, false, 2], &"slip_strap_twin": [4, false, 2], &"return_pack": [2, true, 6]}
	for id in want:
		var d := db.get_def(id)
		t.check(d != null, "%s 在" % id)
		if d == null:
			continue
		t.eq([d.rarity, d.is_bag, d.cell_count()], want[id], "%s 稀有度、是不是包、格数" % id)
		t.eq(d.description, "", "%s 说明留空" % id)
	t.eq(db.get_def(&"return_pack").shape.size_rotated(0), Vector2i(2, 3), "折返包 2×3")
	t.eq(db.get_def(&"cargo_rack").shape.size_rotated(0), Vector2i(3, 2), "运输架 3×2")
	var pool := load("res://data/bag_pools/standard.tres") as BagPool
	var ids: Array = pool.entries.map(func(e: BagPoolEntry) -> StringName: return e.bag)
	for id: StringName in [&"cargo_rack", &"cargo_rack_braced", &"cargo_rack_master", &"return_pack"]:
		t.check(ids.has(id), "%s 进标准包池" % id)
	var cands := SearchSession.candidates(SearchRules.new(), db)
	for id: StringName in [&"slip_strap", &"slip_strap_padded", &"slip_strap_twin"]:
		t.check(cands.has(id), "%s 能搜出来" % id)


static func run_rack_example(t: TestCase) -> void:
	t.begin("BAG-HAUL-01 · 设计稿例子：左 3 中 5 右 3，蓝架总重 11 变 7；拿走一侧立刻恢复；不占满也没有空格奖励")
	var db := _db()
	var ex := _example(db, &"cargo_rack")
	var board: GridInventory = ex["board"]
	t.check(ex["l"] != null and ex["m"] != null and ex["r"] != null, "三件都摆进架子")
	t.eq(ItemWeight.total(board), 11, "减重前 11")
	t.eq(_net(board), 7, "蓝架：中件减 4 → 7")
	t.eq(int(HaulRelief.cut_of(board, (ex["m"] as ItemInstance).uid).get("cut", 0)), 4, "减的是中列那件")
	var side: ItemInstance = board.remove((ex["r"] as ItemInstance).uid)
	t.eq(_net(board), 8, "拿走右边：两侧不再都有货，恢复 3 + 5")
	board.place(side, Vector2i(2, 1))
	t.eq(_net(board), 7, "放回右列下排：两侧仍 3 对 3，又减 4")
	var heavy := board.remove(side.uid)
	heavy.state[ItemInstance.WEIGHT_ADD_KEY] = 1
	board.place(heavy, Vector2i(2, 0))
	t.eq(_net(board), 12, "蓝架：两侧 3 对 4 不减")
	var purple := _example(db, &"cargo_rack_braced")
	var pb: GridInventory = purple["board"]
	var pr: ItemInstance = pb.remove((purple["r"] as ItemInstance).uid)
	pr.state[ItemInstance.WEIGHT_ADD_KEY] = 1
	pb.place(pr, Vector2i(2, 0))
	t.eq(_net(pb), 12 - 5, "紫架：相差 1 也算，中件重 5，减 6 减到 0")
	var gold := _example(db, &"cargo_rack_master")
	var gb: GridInventory = gold["board"]
	_put(gb, db, &"copper_ore", Vector2i(1, 1))
	t.eq(ItemWeight.total(gb), 14, "金架中列再放一件：减重前 14")
	t.eq(_net(gb), 14 - 5 - 3, "金架：中列两件各减 5，最低 0")


static func run_strap_no_stack(t: TestCase) -> void:
	t.begin("BAG-HAUL-01 · 加肩带不再叠：同一件只取最高；肩带自己挑还没受益的那件（贴左侧另减 1）；最低 0")
	var db := _db()
	var ex := _example(db, &"cargo_rack")
	var board: GridInventory = ex["board"]
	var strap := _put(board, db, &"slip_strap", Vector2i(0, 1), 1)     # 横放在下排左、中：贴着左件和中件
	t.check(strap != null, "肩带横放进架子下排")
	t.eq(ItemWeight.of(strap.def), 0, "器具本身不算重（同包）")
	t.eq(_net(board), 6, "中件已被架子减 4，蓝肩带的 1 不叠，改贴左件另减 1：11 → 6")
	var cuts := HaulRelief.cuts(board)
	t.eq(int((cuts.get((ex["m"] as ItemInstance).uid, {}) as Dictionary).get("cut", 0)), 4, "中件只算架子的 4")
	t.eq(int((cuts.get((ex["l"] as ItemInstance).uid, {}) as Dictionary).get("cut", 0)), 1, "左件肩带减 1")
	var bag := GridInventory.new(Vector2i(4, 4), 1, true)
	_put(bag, db, &"bag_leather", Vector2i(0, 0))
	var ore := _put(bag, db, &"copper_ore", Vector2i(1, 0))
	_put(bag, db, &"slip_strap", Vector2i(0, 0))
	_put(bag, db, &"slip_strap_padded", Vector2i(2, 0))
	t.eq(int(HaulRelief.cut_of(bag, ore.uid).get("cut", 0)), 2, "两条肩带夹一件：只取加厚的 2")
	var light := GridInventory.new(Vector2i(4, 4), 1, true)
	_put(light, db, &"bag_leather", Vector2i(0, 0))
	var herb := _put(light, db, &"dried_herbs", Vector2i(1, 0))
	_put(light, db, &"slip_strap_padded", Vector2i(0, 0))
	t.eq(ItemWeight.of_in(herb, light) - int(HaulRelief.cut_of(light, herb.uid).get("cut", 0)), 0, "1 重的草药减 2：最低 0")
	var twin := GridInventory.new(Vector2i(4, 4), 1, true)
	_put(twin, db, &"bag_leather", Vector2i(0, 0))
	_put(twin, db, &"copper_ore", Vector2i(0, 0))
	_put(twin, db, &"copper_ore", Vector2i(2, 0))
	_put(twin, db, &"slip_strap_twin", Vector2i(1, 0))
	t.eq(HaulRelief.total(twin), 4, "双扣肩带：左右两件各减 2")
	var apart := GridInventory.new(Vector2i(6, 4), 1, true)
	_put(apart, db, &"bag_small", Vector2i(0, 0))
	_put(apart, db, &"bag_small", Vector2i(2, 0))
	_put(apart, db, &"slip_strap", Vector2i(1, 0))
	_put(apart, db, &"copper_ore", Vector2i(2, 0))
	t.eq(HaulRelief.total(apart), 0, "隔着包边贴着：不算同包，不减")


static func run_tooltip(t: TestCase) -> void:
	t.begin("BAG-HAUL-01 · 悬停：器具写规则和现在减了几；被减的材料写谁减了几，脚注重量是减后的")
	var db := _db()
	var ex := _example(db, &"cargo_rack")
	var board: GridInventory = ex["board"]
	var rack: ItemInstance = null
	for it: ItemInstance in board.items():
		if it.def.id == &"cargo_rack":
			rack = it
	var rack_lines := ItemTooltip.haul_lines(rack, board)
	t.check(rack_lines.size() == 2 and rack_lines[0].contains("中列") and rack_lines[1].contains("减重 4"), "架子：规则 + 现在减重 4（%s）" % [rack_lines])
	var mid_lines := ItemTooltip.haul_lines(ex["m"], board)
	t.check(mid_lines.size() == 1 and mid_lines[0].contains("运输架：减重 4"), "中件：运输架减了 4（%s）" % [mid_lines])
	t.eq(ItemTooltip.haul_lines(ex["l"], board), [] as Array[String], "左件没被减：不写")
	t.eq(ItemTooltip.haul_lines(ItemInstance.create(db.get_def(&"return_pack")), null), [UiText.t("tip.haul_return"), UiText.t("tip.haul_backs") % 2] as Array[String], "折返包：两句规则")


static func _run(t: TestCase) -> RunState:
	var c := CS._content()
	var ch: CharacterDef = null
	for x in c.characters:
		if x.weight_capacity > 0:
			ch = x
			break
	var s := CS._start(c, ch)
	if s == null:
		t.check(false, "开局")
		return null
	if s.encumbrance == null:
		s.encumbrance = EncumbranceRules.standard()
	s.character = s.character.duplicate()
	return s


static func run_run_weight(t: TestCase) -> void:
	t.begin("BAG-HAUL-01 · 局内负重读数：摆上就减、丢掉就恢复、存读一致")
	var s := _run(t)
	if s == null:
		return
	var db := s.items
	s.board.clear()
	_put(s.board, db, &"cargo_rack", Vector2i(0, 0))
	var l := _put(s.board, db, &"copper_ore", Vector2i(0, 0))
	_put(s.board, db, &"copper_ore", Vector2i(1, 0), 0, 2)
	_put(s.board, db, &"copper_ore", Vector2i(2, 0))
	t.check(l != null, "摆进局内棋盘")
	var w := s.carry_weight()
	t.eq(ItemWeight.total(s.board) - w, 4, "读数减 4")
	s.board.remove(l.uid)
	t.eq(ItemWeight.total(s.board) - s.carry_weight(), 0, "丢掉一侧：立刻恢复")
	s.board.place(l, Vector2i(0, 0))
	var back := RunState.from_dict(s.to_dict(), s.chapter, s.items, s.enemies, s.sets)
	t.check(back != null, "读档")
	if back != null:
		t.eq(back.carry_weight(), w, "读回来读数一样")
		back.dispose()
	s.dispose()


static func run_return_pack(t: TestCase) -> void:
	t.begin("BAG-HAUL-01 · 折返包：走回实际走过的路，袋内按一半算这一步的超重；第一次走、传送点亮的路不减；上限照旧；存读后仍认")
	var s := _run(t)
	if s == null:
		return
	var db := s.items
	s.board.clear()
	_put(s.board, db, &"return_pack", Vector2i(0, 0))
	_put(s.board, db, &"iron_ore", Vector2i(0, 0))
	_put(s.board, db, &"iron_ore", Vector2i(1, 0))
	_put(s.board, db, &"copper_ore", Vector2i(0, 2))
	_put(s.board, db, &"copper_ore", Vector2i(1, 2))
	t.eq(ItemWeight.total(s.board), 18, "袋里 18 重")
	s.character.weight_capacity = 6
	s.refresh_encumbrance()
	var cap := s.carry_capacity()
	var full := s.encumbrance.travel_mult_of(s.encumbrance.level_of(18, cap))
	var half := s.encumbrance.travel_mult_of(s.encumbrance.level_of(9, cap))
	t.check(full > half, "这个上限下全重走路 ×%d、一半 ×%d（上限 %d）" % [full, half, cap])
	t.eq(s.carry_weight(), 18, "读数仍按全重")
	var here := s.travel.current_id
	var to: int = s.travel.available_moves()[0]
	var go := MoveIntent.step(here, to, 1)
	t.eq(s.travel.cost_of(go), full, "第一次走：全重")
	s.travel.step_to(to)
	t.check(s.travel.walked.has(MapTravel.seg_key(here, to)), "走过的路段记下了")
	var back := MoveIntent.step(to, here, 1)
	t.eq([s.travel.cost_of(back), s.return_backs_left()], [0, 2], "头两步回头路不花")
	s.map.layout_meta[HaulRelief.BACKS_KEY] = 2     # 免的两步用掉了
	t.eq(s.travel.cost_of(back), half, "走回头路：袋内按一半")
	var lit := -1
	for id in s.map.node_ids():
		if id != here and id != to and not s.travel.arrivals.has(id) and s.map.neighbors(to).has(id):
			lit = id
			break
	if lit >= 0:
		s.travel.arrivals[lit] = true     # 传送点亮了那头，但这段路没走过
		t.eq(s.travel.cost_of(MoveIntent.step(to, lit, 1)), full, "两端到过但路没走过：不减")
		s.travel.arrivals.erase(lit)
	t.eq(s.travel.cost_of(MoveIntent.teleport(to, here, 1)), full, "传送：不减")
	var d := s.to_dict()
	var re := RunState.from_dict(d, s.chapter, s.items, s.enemies, s.sets)
	if re != null:
		re.character = s.character
		re.refresh_encumbrance()
		t.eq(re.travel.cost_of(back), half, "存读后回头路仍认")
		re.dispose()
	s.board.clear()
	_put(s.board, db, &"bag_leather", Vector2i(0, 0))
	_put(s.board, db, &"iron_ore", Vector2i(0, 0))
	s.refresh_encumbrance()
	t.eq(s.travel.cost_of(back), s.travel.action_cost_mult, "没带折返包：回头路照常")
	s.dispose()


static func run_free_backs(t: TestCase) -> void:
	t.begin("BAG-EVEN-02 · 折返包：每张图头两步回头路不花行动点，预览和真走一致，存读接着数；空包、没走过的路不免")
	var s := _run(t)
	if s == null:
		return
	var db := s.items
	s.board.clear()
	var bag := _put(s.board, db, &"return_pack", Vector2i(0, 0))
	var here := s.travel.current_id
	var to: int = s.travel.available_moves()[0]
	s.travel.step_to(to)
	t.eq([s.return_backs_left(), s.travel.cost_of(MoveIntent.step(to, here, 1))], [0, 1], "空包：不免")
	_put(s.board, db, &"iron_ore", Vector2i(0, 0))
	s.refresh_encumbrance()
	t.eq(ItemTooltip.haul_lines(bag, s.board).size(), 2, "悬浮窗两句规则")
	var seen: Array = [here, to]
	var fresh: Array = Array(s.map.neighbors(to)).filter(func(id: int) -> bool: return not seen.has(id))
	if not fresh.is_empty():
		t.eq(s.travel.cost_of(MoveIntent.step(to, fresh[0], 1)), 1, "没走过的路照付")
	t.eq(s.travel.cost_of(MoveIntent.teleport(to, here, 1)), 1, "传送照付")
	t.eq(ActionPreview.of(s, [here, to, here] as Array[int])[ActionPreview.ACTIONS], 1, "连着三步的预览：两步免、一步照付")
	var spent: Array[int] = []
	var left: Array[int] = []
	for id: int in [here, to]:
		spent.append(int(ActionPreview.of(s, [id] as Array[int])[ActionPreview.ACTIONS]))
		s.travel.apply(MoveIntent.step(s.travel.current_id, id, 1))
		spent.append(s.travel.last_cost)
		left.append(s.return_backs_left())
	t.eq([spent, left], [[0, 0, 0, 0], [1, 0]], "预览和真走都是 0，剩 1、剩 0")
	var re := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), s.chapter, s.items, s.enemies, s.sets)
	if re != null:
		re.character = s.character
		re.refresh_encumbrance()
		t.eq([re.return_backs_left(), re.travel.cost_of(MoveIntent.step(to, here, 1))], [0, 1], "存读后不会重新数")
		re.dispose()
	s.travel.apply(MoveIntent.step(to, here, 1))
	t.eq(s.travel.last_cost, 1, "第三步照付")
	s.dispose()


static func run_backs_ahead(t: TestCase) -> void:
	t.begin("CHK-1225-61 · 折返包：画来回走的路，前面画过的也算走过；免的用完了，背得重也照一半算")
	for heavy in [false, true]:
		var s := _run(t)
		if s == null:
			return
		var db := s.items
		s.travel.retained_erosion = null
		s.travel.on_node_event = Callable()
		s.travel.arrival_gate = Callable()
		s.board.clear()
		_put(s.board, db, &"return_pack", Vector2i(0, 0))
		_put(s.board, db, &"iron_ore", Vector2i(0, 0))
		if heavy:
			_put(s.board, db, &"iron_ore", Vector2i(1, 0))
			_put(s.board, db, &"copper_ore", Vector2i(0, 2))
			_put(s.board, db, &"copper_ore", Vector2i(1, 2))
			s.character.weight_capacity = 6
			s.map.layout_meta[HaulRelief.BACKS_KEY] = 2
		s.refresh_encumbrance()
		var here := s.travel.current_id
		var to: int = s.travel.available_moves()[0]
		var path := [to, here, to] as Array[int]
		var told: Array[int] = []
		for n in 3:
			told.append(int(ActionPreview.of(s, path.slice(0, n + 1))[ActionPreview.ACTIONS]))
		t.check(s.travel.walked.is_empty(), "看预告不记走过的路")
		var from := s.travel.clock.total
		var real: Array[int] = []
		for id in path:
			s.travel.step_to(id)
			real.append(s.travel.clock.total - from)
		t.eq(told, real, "%s：写的和真走一样" % ("背得重" if heavy else "不重"))
		t.eq(real, [2, 3, 4] if heavy else [1, 1, 1], "回头路真的便宜")
		s.dispose()
