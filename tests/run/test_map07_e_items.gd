extends RefCounted
## MAP07-E 搁浅船骸的五样东西：油缆、船钉、船首像、系缆棒、货网。
## 都不进别的图的随机来源；船钉在船骸搜得到，油缆只在低舷翻得到；两张配方各打一次；系缆棒按开战滑的格数加伤，别的图上没有特殊效果

const S := preload("res://tests/run/flow_support.gd")
const Hull := preload("res://tests/run/test_map07_hull.gd")
const T110 := preload("res://tests/meta/test_tech.gd")
const T251 := preload("res://tests/meta/test_smithy_251.gd")
const PREFIX := "map07_hull"
const ROPE := &"tarred_rope"
const NAIL := &"ship_nail"
const HEAD := &"figurehead"
const PIN := &"belaying_pin"
const NET := &"cargo_net"


static func run_def(t: TestCase) -> void:
	t.begin("MAP07-E 数据：格数、重量、稀有度、材质照设计稿；说明留空；平时不在随机池")
	var db := T110._db()
	var want := {ROPE: [1, 1, 1, "cloth"], NAIL: [1, 1, 0, "metal"], HEAD: [4, 7, 3, "wood"], PIN: [2, 3, 2, "wood"], NET: [6, 0, 2, "cloth"]}
	for id: StringName in want:
		var d: ItemDef = db.get_def(id)
		t.not_null(d, "有 %s" % id)
		if d == null:
			continue
		t.eq([d.cell_count(), ItemWeight.of(d), d.rarity, d.material], want[id], "%s：格数、重量、稀有度、材质" % id)
		t.check(d.is_no_random_source() and not db.ids().has(id), "%s 平时不在随机池" % id)
		t.eq(d.description + String(d.descriptions.get("en", "")), "", "%s 说明留空" % id)
	t.check((db.get_def(NAIL) as ItemDef).has_tag(&"component") and (db.get_def(NET) as ItemDef).is_bag, "船钉是零件，货网是包")
	t.check(ItemValue.of(db.get_def(HEAD)) > ItemValue.of(db.get_def(ROPE)) * 4, "船首像值钱")


static func run_forge(t: TestCase) -> void:
	t.begin("MAP07-E 铁匠铺：系缆棒 = 船钉 ×2 + 油缆；货网 = 油缆 ×2 + 麻绳卷。各打一把")
	var db := T110._db()
	var want := {PIN: {NAIL: 2, ROPE: 1}, NET: {ROPE: 2, &"rope_coil": 1}}
	for r: SmithRecipeDef in SmithRecipeDef.load_all():
		if not want.has(r.output):
			continue
		t.eq(r.inputs, want[r.output], "%s 的料" % r.output)
		var m := T251._meta(3)
		m.funds = r.funds
		t.check(not Smithy.revealed(m, r), "没带回过油缆：配方还没出现")
		for id: StringName in r.inputs:
			for i in int(r.inputs[id]):
				T110._add(m, db, id)
		t.eq(Smithy.can_forge(m, r, db), "", "%s 打得了" % r.output)
		var out := Smithy.forge(m, r, db)
		t.check(out != null and out.def.id == r.output, "打出 %s" % r.output)
		t.eq([m.funds, m.warehouse.items().map(func(i: ItemInstance) -> StringName: return i.def.id), m.rack.items().map(func(i: ItemInstance) -> StringName: return i.def.id)],
			[0, [], [NET]] if r.output == NET else [0, [PIN], []], "钱和料扣光；货网进包架，系缆棒进仓库")
		want.erase(r.output)
	t.eq(want, {}, "两张都试过")


static func run_sources(t: TestCase) -> void:
	t.begin("MAP07-E 来源：船骸的随机池有船钉、没有油缆；低舷的点才翻得到油缆，机会约一半，同一个点每次一样")
	var rs := Hull._start().run
	t.eq([rs.items.ids().has(NAIL), rs.items.ids().has(ROPE), rs.items.ids().has(HEAD)], [true, false, false], "船骸的随机池")
	var hull := HullModule.of(rs)
	var node := rs.map.get_node(rs.map.node_ids()[0])
	for id: int in rs.map.node_ids():
		if rs.map.get_node(id).type == &"search":
			node = rs.map.get_node(id)
	Hull._at(rs, 0)
	node.layout["side"] = -1
	var hits := 0
	for i in 200:
		node.content_seed = i + 1
		hits += int(hull.finds_at(node))
		if hull.finds_at(node) != hull.finds_at(node):
			t.check(false, "同一个点两次不一样")
	t.check(hits > 70 and hits < 130, "200 个点里 %d 个" % hits)
	while not hull.finds_at(node):
		node.content_seed += 1
	var got := []
	for side in [-1, 0, 1]:
		node.layout["side"] = side
		node.content.erase(HullModule.KEY)
		var s := rs.events._search_session(node)
		rs.events.search_opened.emit(node, s)
		got.append(s.fixed_finds.has(ROPE))
	t.eq(got, [true, false, false], "低舷有，船中、高舷没有")
	S.cleanup(PREFIX)


## 船骸的背包换成一排 7 格，系缆棒横着放在第 [param x] 格（占两格）
static func _pin_damage(rs: RunState, x: int, rope_at: int = -1) -> int:
	rs.board.clear()
	for at in [Vector2i(0, 0), Vector2i(3, 0)]:
		rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), at, 0)
	var pin := ItemInstance.create(rs.items.get_def(PIN))
	if not rs.board.place(pin, Vector2i(x, 0), 0):
		return -1
	if rope_at >= 0 and not rs.board.place(ItemInstance.create(rs.items.get_def(ROPE)), Vector2i(rope_at, 0), 0):
		return -1
	return roundi(StatMath.to_float(rs.compile_player(true).item_of(pin.uid).stats.total_of(BattleStats.DAMAGE)))


static func run_pin(t: TestCase) -> void:
	t.begin("MAP07-E 系缆棒：滑 0、1、2 格的伤害是 11、15、19；放平、被油缆拴着、别的图上都是 11；打完不留")
	var rs := Hull._start().run
	Hull._at(rs, 0)
	t.eq([_pin_damage(rs, 0), _pin_damage(rs, 1), _pin_damage(rs, 2), _pin_damage(rs, 4)], [11, 15, 19, 19], "左倾，摆在第 0、1、2、4 列")
	t.eq(_pin_damage(rs, 2, 3), 11, "旁边拴着油缆")
	Hull._at(rs, 4)
	t.eq(_pin_damage(rs, 2), 11, "放平")
	Hull._at(rs, 0)
	_pin_damage(rs, 2)
	var pin: ItemInstance = null
	for inst: ItemInstance in rs.board.items():
		if inst.def.id == PIN:
			pin = inst
	var state := var_to_str(pin.to_dict())
	rs.compile_player(false)
	t.eq([pin.origin, var_to_str(pin.to_dict())], [Vector2i(2, 0), state], "背包里的这一件没变")
	S.cleanup(PREFIX)
	var plain := TestSupport.load_content("free_mode", ["events", "loadouts"])
	var other := S.flow(plain, PREFIX).begin(plain.chapter, null, 5)
	t.eq(_pin_damage(other, 2), 11, "废墟")
	t.check(not other.items.ids().has(NAIL) and other.battle_board() == other.board, "废墟的随机池没有船钉，背包不滑")
	S.cleanup(PREFIX)


static func run_tip(t: TestCase) -> void:
	t.begin("MAP07-E 浮窗：油缆、货网、系缆棒都说明只在船歪着开战时有用；船钉没有这一行")
	var db := T110._db()
	for row in [[ROPE, "tip.slide_beside"], [NET, "tip.slide_inside"], [PIN, "tip.slide_damage"]]:
		var line := UiText.t(row[1]) % [4, 8] if row[0] == PIN else UiText.t(row[1])
		t.check(_tip(db.get_def(row[0])).contains(line), "%s 有这一行" % row[0])
	t.check(not _tip(db.get_def(NAIL)).contains(UiText.t("tip.slide_beside")), "船钉没有")


static func _tip(def: ItemDef) -> String:
	return ItemTooltip.describe(ItemInstance.create(def))
