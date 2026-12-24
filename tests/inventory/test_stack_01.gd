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
	var weight := ItemWeight.of(sword.def) + ItemWeight.of(shield.def)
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
	t.eq([_nums(b, sword)[3], ItemWeight.of(sword.def) + ItemWeight.of(shield.def), ItemValue.of(sword.def)], [cost, weight, ItemValue.of(c.items.get_def(&"shortsword"))], "耐力、重量、卖价不变")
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
	var b := _board(c, 4)
	var hole := _put(c, b, &"plate_cuirass", Vector2i(0, 0))
	t.eq(_why(c, b, &"salve", Vector2i(1, 2)), BoardStack.X_NONE, "落在空洞里：照普通摆放")
	t.check(_put(c, b, &"salve", Vector2i(1, 2)) != null and b.shared_count() == 0, "不扣额度")
	t.eq(BoardStack.shown(b, hole.uid), Vector2i(8, 8), "没被遮")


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
	var far := _put(c, b, &"greatsword", Vector2i(8, 0))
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
	t.check(not sword.state.has(BoardStack.KEY), "真拿走了，记号擦掉")
	t.check(not b.place(shield, Vector2i(2, 0)), "以后再放就是普通摆放")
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
