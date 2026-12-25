## STACK-01 叠放工艺：谁能垫底、遮几格、全盘额度、换层、拿走上下、跟着包搬、存读、战斗里的折减
extends RefCounted


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["characters"])


## 一块 12×8 的棋盘，左上起并排 [param bags] 只 6×4 的普通包
static func _board(c: TestSupport.Content, quota := 1, bags := 1) -> GridInventory:
	var b := GridInventory.new(Vector2i(12, 8), RunState.BOARD_ID, true)
	b.stack_quota = quota
	var def := c.items.get_def(&"bag_leather").duplicate() as ItemDef
	def.shape = ItemShape.from_ascii(["111111", "111111", "111111", "111111"])
	for i in bags:
		b.place(ItemInstance.create(def), Vector2i(i * 6, 0), 0)
	return b


## 摆一件；[param stack] = 选着「叠放」摆。放不下返回 null
static func _put(c: TestSupport.Content, b: GridInventory, id: StringName, at: Vector2i, rot := 0, stack := false) -> ItemInstance:
	var it := ItemInstance.create(c.items.get_def(id))
	return it if _move(b, it, at, rot, stack) else null


static func _move(b: GridInventory, it: ItemInstance, at: Vector2i, rot := 0, stack := false) -> bool:
	b.stack_mode = stack
	var ok := b.place(it, at, rot)
	b.stack_mode = false
	return ok


static func _why(c: TestSupport.Content, b: GridInventory, id: StringName, at: Vector2i, rot := 0) -> String:
	return BoardStack.why(b, ItemInstance.create(c.items.get_def(id)), at, rot)


## 编出来的 [伤害, 格挡, 护甲, 耐力消耗]
static func _nums(b: GridInventory, it: ItemInstance) -> Array:
	for x: CompiledItem in BattleCompiler.compile(b).items:
		if x.source_uid == it.uid:
			return [BattleStats.DAMAGE, BattleStats.BLOCK, BattleStats.MAX_ARMOR, BattleStats.STAMINA_COST].map(func(k: StringName) -> float: return snappedf(StatMath.to_float(x.stats.total_of(k)), 0.01))
	return []


static func run_table(t: TestCase) -> void:
	t.begin("STACK-01 · 稿里那张桌子：分放、剑在上、盾在上三行数；换两次层回到原值；耐力、重量、卖价不变")
	var c := _content()
	var b := _board(c)
	var sword := _put(c, b, &"shortsword", Vector2i(0, 0), 1)
	var shield := _put(c, b, &"round_shield", Vector2i(3, 0))
	var cost: float = _nums(b, sword)[3]
	var weight := ItemWeight.total(b)
	t.eq([_nums(b, sword)[0], _nums(b, shield)[1], b.shared_count()], [8.0, 5.0, 0], "分放")
	b.remove(sword.uid)
	b.remove(shield.uid)
	t.check(_move(b, shield, Vector2i(2, 0)), "盾")
	t.check(not _move(b, sword, Vector2i(0, 0), 1), "没选叠放照旧放不下")
	t.check(_move(b, sword, Vector2i(0, 0), 1, true), "剑叠上去")
	t.eq([_nums(b, sword)[0], _nums(b, shield)[1], b.shared_count()], [8.0, 3.75, 1], "剑在上，盾露出 3/4")
	t.eq([b.cell_uid(Vector2i(2, 0)), b.under_uid(Vector2i(2, 0))], [sword.uid, shield.uid], "共用格对外是上面那件")
	t.check(BoardStack.swap(b, shield.uid), "换层")
	t.eq([_nums(b, sword)[0], _nums(b, shield)[1], b.shared_count()], [5.33, 5.0, 1], "盾在上，剑露出 2/3")
	t.eq([_nums(b, sword)[3], ItemWeight.total(b), ItemValue.of(sword.def)], [cost, weight, ItemValue.of(c.items.get_def(&"shortsword"))], "耐力、重量、卖价不变")
	t.check(BoardStack.swap(b, sword.uid), "再换回来")
	t.eq([_nums(b, sword)[0], _nums(b, shield)[1]], [8.0, 3.75], "从原值重算，不连着打折")
	t.check(_put(c, b, &"knife", Vector2i(0, 1), 1) != null, "省出来的两格横放一把匕首")


static func run_areas(t: TestCase) -> void:
	t.begin("STACK-01 · 面积表：几格的下层最多遮几格、各剩几成；空洞不算；至少留一格在外")
	for row in [[1, 0], [2, 1], [3, 1], [4, 1], [5, 1], [6, 2], [8, 2], [10, 2], [12, 2]]:
		t.eq(BoardStack.cap_of(row[0]), row[1], "%d 格" % row[0])
	var c := _content()
	for row in [["11", 1, 0.5], ["111", 1, 0.667], ["1111", 1, 0.75], ["11111", 1, 0.8], ["111111", 1, 0.833], ["111111", 2, 0.667]]:
		var b := _board(c, 4)
		var def := c.items.get_def(&"round_shield").duplicate() as ItemDef
		def.shape = ItemShape.from_ascii([row[0]])
		var low := ItemInstance.create(def)
		b.place(low, Vector2i(0, 0))
		for i in row[1]:
			t.check(_put(c, b, &"salve", Vector2i(i, 0), 0, true) != null, "%s 遮第 %d 格" % [row[0], i + 1])
		t.check(absf(_nums(b, low)[1] - 5.0 * row[2]) < 0.02, "%s 遮 %d 格剩 %s（%s）" % [row[0], row[1], row[2], _nums(b, low)[1]])
		if row[1] == BoardStack.cap_of(def.cell_count()) and def.cell_count() > row[1]:
			t.eq(_why(c, b, &"salve", Vector2i(row[1], 0)), BoardStack.X_CAP, "再遮一格不行")
	var far := _board(c, 4)
	var hole := _put(c, far, &"plate_cuirass", Vector2i(0, 0))
	t.eq(_why(c, far, &"salve", Vector2i(1, 2)), BoardStack.X_NONE, "落在空洞里：照普通摆放")
	t.check(_put(c, far, &"salve", Vector2i(1, 2)) != null and far.shared_count() == 0, "不扣额度")
	t.eq(BoardStack.shown(far, hole.uid), Vector2i(8, 8), "没被遮")


static func run_rules(t: TestCase) -> void:
	t.begin("STACK-01 · 判例：第二件单格物、三层、单格垫底、整件压住、跨包、特殊能力、特别的包、没研究")
	var c := _content()
	var b := _board(c, 2, 2)
	var shield := _put(c, b, &"round_shield", Vector2i(0, 0))
	_put(c, b, &"salve", Vector2i(0, 0), 0, true)
	t.eq([_why(c, b, &"salve", Vector2i(1, 0)), _why(c, b, &"salve", Vector2i(0, 0))], [BoardStack.X_CAP, BoardStack.X_THIRD], "四格的不收第二件；同一格不压第二层")
	var coat := _put(c, b, &"leather_armor", Vector2i(3, 0))
	t.eq(_why(c, b, &"knife", Vector2i(3, 0)), BoardStack.X_WHOLE, "两格的整件压在六格上：不行")
	t.eq(_why(c, b, &"shortsword", Vector2i(3, 0)), BoardStack.X_QUOTA, "三格遮两格外伸一格：规矩对，额度不够（用了 1，剩 1）")
	b.stack_quota = 3
	t.eq(_why(c, b, &"shortsword", Vector2i(3, 0)), "", "三级就行")
	t.eq(_why(c, b, &"shortsword", Vector2i(3, 1)), "", "只压一格也行")
	_put(c, b, &"salve", Vector2i(3, 0), 0, true)
	t.eq(_why(c, b, &"shortsword", Vector2i(4, 1)), BoardStack.X_MANY, "单格和多格不混着压")
	var two := _put(c, b, &"salve", Vector2i(5, 1), 0, true)
	t.eq([two != null, BoardStack.shown(b, coat.uid), _nums(b, coat)[2]], [true, Vector2i(4, 6), 70.0], "六格的收第二件单格物，剩 4/6，不是两次 5/6")
	t.eq(_why(c, b, &"salve", Vector2i(1, 1)), BoardStack.X_CAP, "盾那边还是满的")
	b.remove(two.uid)
	t.eq([b.shared_count(), _nums(b, coat)[2]], [2, 87.5], "拿走一件立刻还一格")
	var pill := _put(c, b, &"salve", Vector2i(0, 3))
	t.eq(_why(c, b, &"knife", Vector2i(0, 2)), BoardStack.X_SMALL, "单格的不能垫底")
	b.remove(pill.uid)
	var axe := _put(c, b, &"broadsword", Vector2i(6, 0))
	t.eq([axe != null, _why(c, b, &"salve", Vector2i(6, 0))], [true, BoardStack.X_LOWER], "有特殊能力的只能放上面")
	var far := _put(c, b, &"twin_blades", Vector2i(8, 0))
	t.check(far != null and _why(c, b, &"shortsword", Vector2i(5, 3), 1) == BoardStack.X_NONE, "没压着东西")
	var edge := _put(c, b, &"iron_spear", Vector2i(5, 3), 1)
	t.eq([edge != null, _why(c, b, &"salve", Vector2i(6, 3))], [true, BoardStack.X_BAG], "下面那件跨着两只包：不行")
	t.eq(BoardStack.why(b, shield, Vector2i(3, 0), 0), BoardStack.X_THIRD, "垫着底的不能再去压别人")
	b.stack_quota = 0
	t.eq(_why(c, b, &"salve", Vector2i(8, 0)), BoardStack.X_LEVEL, "没研究")
	b = _board(c, 4)
	var bag: ItemInstance = b.bags()[0]
	_put(c, b, &"round_shield", Vector2i(0, 0))
	bag.state[BagFold.KEY] = [[0, 0, 6, 0]]
	t.eq(_why(c, b, &"salve", Vector2i(0, 0)), BoardStack.X_BAG, "折过角的包不能叠")
	bag.state.erase(BagFold.KEY)
	b.add_root(Vector2i(5, 3))
	t.eq(_why(c, b, &"salve", Vector2i(0, 0)), BoardStack.X_BAG, "长着根须的包不能叠")


static func run_moves(t: TestCase) -> void:
	t.begin("STACK-01 · 拿走下面的上面留在原格；放回原处还叠着；挪开就散；普通东西把两件一起顶开；跟着包搬、转；自动找位不会叠")
	var c := _content()
	var b := _board(c, 2, 1)
	var shield := _put(c, b, &"round_shield", Vector2i(2, 0))
	var sword := _put(c, b, &"shortsword", Vector2i(0, 0), 1, true)
	b.begin_batch()
	b.remove(shield.uid)
	t.eq([b.shared_count(), b.cell_uid(Vector2i(2, 0)), sword.origin], [0, sword.uid, Vector2i(0, 0)], "强拿走下面的")
	t.check(b.place(shield, Vector2i(2, 0)), "放回原处")
	b.end_batch()
	t.eq([b.shared_count(), BoardStack.lower_of(b, sword.uid)], [1, shield], "还是剑在上")
	b.begin_batch()
	b.remove(sword.uid)
	t.check(b.place(sword, Vector2i(0, 0), 1), "上面的放回原处")
	b.end_batch()
	t.eq(BoardStack.lower_of(b, sword.uid), shield, "还叠着")
	var out: Variant = b.place_displacing(ItemInstance.create(c.items.get_def(&"salve")), Vector2i(2, 0))
	t.eq([(out as Array).size(), b.shared_count(), b.item_count()], [2, 0, 2], "普通摆放落在共用格：两件都让开")
	b = _board(c, 2, 1)
	shield = _put(c, b, &"round_shield", Vector2i(2, 0))
	sword = _put(c, b, &"shortsword", Vector2i(0, 0), 1, true)
	b.remove(shield.uid)
	t.check(b.can_place_item(shield, Vector2i(2, 0), 0), "放回原处算叠着")
	b.place(shield, Vector2i(3, 0))
	t.check(not sword.state.has(BoardStack.KEY), "放到别处就散了")
	b.remove(shield.uid)
	t.check(not b.place(shield, Vector2i(2, 0)), "散了以后就是普通摆放")
	b.place(shield, Vector2i(3, 0))
	b.remove(sword.uid)
	_move(b, sword, Vector2i(1, 0), 1, true)
	var bag: ItemInstance = b.bags()[0]
	var load_ := b.detach_bag(bag.uid)
	t.check(b.attach_bag(load_, Vector2i(6, 1), 1), "整包转 90° 搬走")
	t.eq([b.shared_count(), BoardStack.lower_of(b, sword.uid)], [1, shield], "包里照旧叠着")
	b = _board(c, 4)
	_put(c, b, &"leather_armor", Vector2i(0, 0))
	for i in 18:
		b.try_add(ItemInstance.create(c.items.get_def(&"salve")))
	t.check(not b.try_add(ItemInstance.create(c.items.get_def(&"salve"))) and b.shared_count() == 0, "自动找位只找空格")


static func run_save(t: TestCase) -> void:
	t.begin("STACK-01 · 存读后上下关系、额度、折减不变；没叠过的棋盘存档不多一个键")
	var c := _content()
	var b := _board(c, 3)
	var coat := _put(c, b, &"leather_armor", Vector2i(1, 0))
	_put(c, b, &"salve", Vector2i(1, 0), 0, true)
	_put(c, b, &"salve", Vector2i(3, 1), 0, true)
	var shield := _put(c, b, &"round_shield", Vector2i(2, 2))
	var sword := _put(c, b, &"shortsword", Vector2i(0, 3), 1, true)
	t.check(BoardStack.swap(b, sword.uid), "号小的在上")
	var db := ItemDatabase.new()
	var bag: ItemDef = (b.bags()[0] as ItemInstance).def
	for id in c.items.all_ids():
		db.register(c.items.get_def(id) if id != bag.id else bag)
	var r := GridInventory.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), db)
	t.eq(JSON.stringify(r.to_dict()), JSON.stringify(b.to_dict()), "一字不变")
	t.eq([r.shared_count(), r.stack_quota, BoardStack.lower_of(r, shield.uid).uid], [3, 3, sword.uid], "额度、上下")
	t.eq([_nums(r, coat), _nums(r, sword), r.layout_key()], [_nums(b, coat), _nums(b, sword), b.layout_key()], "折减")
	var copy := b.layout_copy()
	t.eq([copy.shared_count(), _nums(copy, coat)], [3, _nums(b, coat)], "试摆的副本也一样")
	var plain := _board(c, 0)
	_put(c, plain, &"round_shield", Vector2i(0, 0))
	var text := JSON.stringify(plain.to_dict())
	t.check(not text.contains("stack_quota") and not text.contains("\"over\""), "没研究：不多写")


static func run_edges(t: TestCase) -> void:
	t.begin("STACK-01 · 邻接只认共用格上面那件；材料能垫底；叠着的在歪船上不滑")
	var c := _content()
	var b := _board(c, 1)
	var ore := _put(c, b, &"iron_ore", Vector2i(0, 0))
	t.check(_put(c, b, &"salve", Vector2i(0, 0), 0, true) != null and BoardStack.shown(b, ore.uid) == Vector2i(1, 2), "矿石垫底，只花额度")
	b = _board(c, 1)
	var shield := _put(c, b, &"round_shield", Vector2i(2, 0))
	var sword := _put(c, b, &"shortsword", Vector2i(0, 0), 1, true)
	var free := _put(c, b, &"knife", Vector2i(1, 2))
	t.eq(BoardSlide.moved(b, BoardSlide.RIGHT, 2).keys(), [free.uid], "只有没叠的那把滑")
	t.eq([sword.origin, shield.origin], [Vector2i(0, 0), Vector2i(2, 0)], "叠着的没动")


static func run_tech(t: TestCase) -> void:
	t.begin("STACK-01 · 研究：1/2/3/3 见识；加宽背架、加高背架有一样就行；等级推算出额度")
	var defs := GameFlow.load_techs()
	var def := TechService.find(defs, &"board_stack")
	t.eq(def.tiers.map(func(x: TechTier) -> int: return x.insight), [1, 2, 3, 3], "价钱")
	for id in ["board_cols", "board_rows"]:
		var m := MetaState.new(GameFlow.load_meta_rules())
		m.insight = 9
		t.eq(TechService.gates_left(m, def), [{"tech": &"board_cols", "any": [&"board_cols", &"board_rows"] as Array[StringName], "level": 1}] as Array[Dictionary], "两样都没有")
		t.check(not TechService.upgrade(m, def), "升不了")
		m.tech_levels[id] = 1
		for lv in [1, 2, 3, 4]:
			t.check(TechService.upgrade(m, def), "有%s，升到 %d" % [id, lv])
			t.eq([m.stack_level, BoardStack.quota_for(m.stack_level)], [lv, lv], "%d 级共用 %d 格" % [lv, lv])
		t.eq([m.insight, TechService.upgrade(m, def), m.to_dict().has("stack_level")], [0, false, false], "共 9 点，四级到头，不入档")


static func run_layout(t: TestCase) -> void:
	t.begin("STACK-01 · 出征的摆法、照上回再来：叠着的还叠着；没研究就分开落地，东西不丢")
	var c := _content()
	var b := _board(c, 2)
	var sword := _put(c, b, &"shortsword", Vector2i(0, 0), 1)
	var shield := _put(c, b, &"round_shield", Vector2i(3, 1))
	b.remove(sword.uid)
	t.check(_move(b, sword, Vector2i(2, 2), 0, true) or _move(b, sword, Vector2i(1, 1), 1, true), "号小的叠在上面")
	var rows := RunState.layout_of(b)
	t.eq([rows[-1]["id"], rows[-1].get("top"), rows[-1].has("state")], ["shortsword", true, false], "叠在上面的最后摆，不带旧号")
	var db := ItemDatabase.new()
	for id in [&"shortsword", &"round_shield"]:
		db.register(c.items.get_def(id))
	db.register((b.bags()[0] as ItemInstance).def)
	for level in [2, 0]:
		var to := GridInventory.new(Vector2i(12, 8), RunState.BOARD_ID, true)
		to.stack_quota = level
		var ground := ItemStash.new(9, 0)
		RunState.place_layout(to, JSON.parse_string(JSON.stringify(rows)), db, ground)
		t.eq([to.shared_count(), to.item_count() + ground.item_count(), to.stack_mode], [1 if level > 0 else 0, 3, false], "额度 %d" % level)
	var trip := RepeatTrip.row_of(sword)
	t.eq([trip.get("top"), trip.has("mark"), RepeatTrip.clean_row(JSON.parse_string(JSON.stringify(trip))).get("top")], [true, false, true], "照上回再来那一行")
	t.eq(RepeatTrip.row_of(shield).has("top"), false, "下面那件和平常一样")


static func run_neighbours(t: TestCase) -> void:
	t.begin("STACK-01 · 和折角、配重、衬板一只包只能选一样；会歪的船上不能新叠，叠着的能放回去")
	var c := _content()
	var b := GridInventory.new(Vector2i(8, 8), RunState.BOARD_ID, true)
	b.stack_quota = 2
	var bag := ItemInstance.create(c.items.get_def(&"sack"))
	b.place(bag, Vector2i(2, 2))
	var low := _put(c, b, &"iron_ore", Vector2i(2, 2))
	var corner := BagFold.size_of(bag) - Vector2i.ONE
	var moves := []
	for to in BagFold.targets(BagFold.size_of(bag), corner, 3):
		moves = [[corner, to]]
	t.check(BagFold.check(b, bag, moves, 3)["why"] != BagFold.X_STACK, "没叠：照常")
	var top := _put(c, b, &"salve", Vector2i(2, 2), 0, true)
	t.eq([BagFold.check(b, bag, moves, 3)["why"], BagTune.set_ballast(b, bag, 1, false)["why"], BagTune.lining_why(b, bag, low, 1, 1)], [BagFold.X_STACK, BagFold.X_STACK, BagFold.X_STACK], "叠着：都不行")
	t.check(BagFoldBox.why_text({"ok": false, "why": BagFold.X_STACK}) != "", "说得出原因")
	b.stack_shut = true
	b.remove(top.uid)
	t.check(_move(b, top, Vector2i(2, 2), 0, true), "原来那对拿起来能放回去")
	b.remove(top.uid)
	t.eq(_why(c, b, &"salve", Vector2i(2, 2)), BoardStack.X_SHUT, "别的不能新叠")
	for key in [BoardStack.X_LEVEL, BoardStack.X_QUOTA, BoardStack.X_LOWER, BoardStack.X_SMALL, BoardStack.X_CAP, BoardStack.X_WHOLE, BoardStack.X_THIRD, BoardStack.X_MANY, BoardStack.X_PAIR, BoardStack.X_BAG, BoardStack.X_SHUT, BoardStack.X_SPOT]:
		t.check(not UiText.t("stack.why_" + key).begins_with("stack."), "%s 有文案" % key)


## CHK-1225-49：头一次说叠放要等背包里真有两件能叠的
static func run_any_pair(t: TestCase) -> void:
	t.begin("STACK-01 · 有没有能叠的两件：包、挪不动的不算，垫底的得两格起")
	var c := _content()
	var b := _board(c, 1, 2)
	t.check(not BoardStack.any_pair(b), "只有两只包")
	_put(c, b, &"round_shield", Vector2i(3, 0))
	t.check(not BoardStack.any_pair(b), "只有一件")
	var knife := _put(c, b, &"shortsword", Vector2i(0, 0), 1)
	t.check(BoardStack.any_pair(b), "圆盾和短剑：能叠")
	b.remove(knife.uid)
	var pin := _put(c, b, &"shortsword", Vector2i(0, 0), 1)
	pin.state[ItemInstance.PINNED_KEY] = true
	t.check(not BoardStack.any_pair(b), "另一件挪不动")
