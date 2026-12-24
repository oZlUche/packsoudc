## FLASK-01：火油罐、石灰包、铁蒺藜、蚀甲瓶 —— 上方挨着的武器第一次出手时跟着扔出去，每场一次
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const H := preload("res://tests/battle/test_weapon_habits.gd")
const JAR := &"fire_jar"
const LIME := &"lime_pouch"
const SPIKES := &"caltrops"
const ACID := &"acid_vial"
const FLASKS: Array[StringName] = [JAR, LIME, SPIKES, ACID]
const SWORD := &"shortsword"


## 武器竖着摆在 (3,0) 起，返回它最左一列正下方那格
static func _under(db: ItemDatabase, id: StringName, rot: int = 0) -> Vector2i:
	var low := -1
	var left := 99
	for c in db.get_def(id).cells_rotated(rot):
		left = mini(left, c.x)
	for c in db.get_def(id).cells_rotated(rot):
		if c.x == left:
			low = maxi(low, c.y)
	return Vector2i(3 + left, low + 1)


## 短剑下面垫一只 [param flask]
static func _armed(db: ItemDatabase, flask: StringName) -> CombatantSpec:
	return H._kit(db, [[SWORD, Vector2i(3, 0)], [flask, _under(db, SWORD)]])


static func _applied(r: BattleResult, buff: StringName, side: int = 1) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_STACKED and e.side == side and e.get_name(&"buff") == buff)


static func _notes(r: BattleResult, phase: String) -> Array:
	return U1._effect(r, FlaskToss.EFFECT).filter(func(e: BattleEvent) -> bool: return String(e.payload["phase"]) == phase)


static func _with_armor(spec: CombatantSpec, points: float) -> CombatantSpec:
	spec.baseline.ensure(BattleStats.MAX_ARMOR).base = StatMath.from_float(points)
	return spec


static func run_catalog(t: TestCase) -> void:
	t.begin("FLASK-01 · 四只都在：一格、重 1、稀有度、材质、说明留空，搜得到，铁匠铺各一张配方")
	var db := U1._db()
	var want := {JAR: [2, "clay"], LIME: [1, "cloth"], SPIKES: [1, "metal"], ACID: [3, "clay"]}
	var cands := SearchSession.candidates(SearchRules.new(), db)
	var recipes := SmithRecipeDef.load_all()
	for id in FLASKS:
		var d := db.get_def(id)
		t.eq([d.cell_count(), d.weight, d.rarity, d.material, d.description], [1, 1] + want[id] + [""], "%s 的数据" % id)
		t.check(cands.has(id) and not d.is_no_random_source(), "%s 搜得到" % id)
		var made := recipes.filter(func(r: SmithRecipeDef) -> bool: return r.output == id)
		t.eq(made.size(), 1, "%s 一张配方" % id)
		for input: StringName in made[0].inputs:
			t.check(db.get_def(input) != null and not db.get_def(input).is_no_random_source(), "%s 的材料 %s 平常就有" % [id, input])


static func run_each(t: TestCase) -> void:
	t.begin("FLASK-01 · 四种各扔一次：武器第一次出手时扔，之后不再扔；下一场又是满的")
	var db := U1._db()
	for id in FLASKS:
		var me := _armed(db, id)
		for round_ in 2:
			var r := U1._fight(me, _with_armor(U1._dummy(), 500.0), 12.0)
			var swings := H._fires(r, me, SWORD)
			t.check(swings.size() >= 3, "%s 短剑出手好几次（%d）" % [id, swings.size()])
			t.eq(H._fires(r, me, id), swings.slice(0, 1), "%s 第 %d 场：只在第一次出手时扔" % [id, round_ + 1])


static func run_place(t: TestCase) -> void:
	t.begin("FLASK-01 · 只认它指着的武器：没转时朝上，左、右、下方、隔一格、指着别的东西都不扔；转了就认另一边")
	var db := U1._db()
	var cell := _under(db, SWORD)
	var spots := {"左边": Vector2i(2, 0), "隔一格": cell + Vector2i.DOWN, "没挨着": Vector2i(7, 5)}
	var right := 0
	for c in db.get_def(SWORD).cells_rotated(0):
		right = maxi(right, c.x)
	spots["右边"] = Vector2i(3 + right + 1, 0)
	for where: String in spots:
		var me := H._kit(db, [[SWORD, Vector2i(3, 0)], [JAR, spots[where]]])
		t.eq(H._fires(U1._fight(me, U1._dummy(), 6.0), me, JAR), [], "武器在%s：不扔" % where)
	var over := H._kit(db, [[SWORD, Vector2i(3, 1)], [JAR, Vector2i(3, 0)]])
	t.eq(H._fires(U1._fight(over, U1._dummy(), 6.0), over, JAR), [], "武器在下方：不扔")
	var shield := H._kit(db, [[SWORD, Vector2i(3, 0)], [&"bandage", Vector2i(0, 0)], [JAR, Vector2i(0, 1)]])
	t.eq(H._fires(U1._fight(shield, U1._dummy(), 6.0), shield, JAR), [], "头顶是纱布：不扔")
	for rot in 4:
		var me := H._kit(db, [[SWORD, Vector2i(3, 0)], [JAR, cell, rot]])
		t.eq(H._fires(U1._fight(me, U1._dummy(), 6.0), me, JAR).size(), int(rot == 0), "武器在上方，转 %d 下" % rot)
		var low := H._kit(db, [[SWORD, Vector2i(3, 1)], [JAR, Vector2i(3, 0), rot]])
		t.eq(H._fires(U1._fight(low, U1._dummy(), 6.0), low, JAR).size(), int(rot == 2), "武器在下方，转 %d 下" % rot)


static func run_benched(t: TestCase) -> void:
	t.begin("FLASK-01 · 上方的武器标了不参战：不扔")
	var db := U1._db()
	var board := U1._board()
	var sword := U1._put(board, db, SWORD, Vector2i(3, 0))
	var jar := U1._put(board, db, JAR, _under(db, SWORD))
	t.check(FlaskToss.tip_line(jar, board).contains(Names.of_item(sword)), "提示写跟着谁")
	sword.set_benched(true)
	var me := U1._spec(board, 1000.0, 1000.0, 100.0)
	t.eq(me.item_of(jar.uid).above, [] as Array[int], "不算上方有武器")
	t.check(FlaskToss.tip_line(jar, board).contains(UiText.t("tip.flask_idle")), "提示写不会扔")


static func run_row(t: TestCase) -> void:
	t.begin("FLASK-01 · 一把宽武器下面垫三只，一次全扔")
	var db := U1._db()
	var rot := 1
	var cells := db.get_def(&"longsword").cells_rotated(rot)
	t.check(cells.size() >= 3 and cells.all(func(c: Vector2i) -> bool: return c.y == cells[0].y), "长剑横放是一排")
	var rows: Array = [[&"longsword", Vector2i(0, 0), rot]]
	for i in 3:
		rows.append([[JAR, LIME, SPIKES][i], Vector2i(i, 1)])
	var me := H._kit(db, rows)
	var r := U1._fight(me, U1._dummy(), 8.0)
	var first: Array = H._fires(r, me, &"longsword").slice(0, 1)
	for id: StringName in [JAR, LIME, SPIKES]:
		t.eq(H._fires(r, me, id), first, "%s 同一下扔出去" % id)
	var two := H._kit(db, [rows[0], [JAR, Vector2i(0, 1)], [JAR, Vector2i(1, 1)]])
	var burns := _applied(U1._fight(two, U1._dummy(), 3.0), &"scorch")
	t.eq(burns.map(func(e: BattleEvent) -> int: return e.get_int(&"delta")), [2, 2], "同一种垫两只：各算各的")


static func run_tired(t: TestCase) -> void:
	t.begin("FLASK-01 · 武器耐力不够没打出去：不扔；攒够了打出去那一下才扔")
	var db := U1._db()
	var rows := [[SWORD, Vector2i(3, 0)], [JAR, _under(db, SWORD)]]
	var none := H._kit(db, rows, 1000.0, 1.0, 0.0)
	var r := U1._fight(none, U1._dummy(), 8.0)
	t.check(U1._count(r, BattleEvent.ITEM_SKIPPED, 0) > 0 and H._fires(r, none, SWORD).is_empty(), "一直没打出去")
	t.eq(H._fires(r, none, JAR), [], "没扔")


static func run_fire(t: TestCase) -> void:
	t.begin("FLASK-01 · 火油罐：先打一下火焰伤害，再给 2 层灼伤；免疫的写明无效")
	var db := U1._db()
	var me := _armed(db, JAR)
	var r := U1._fight(me, U1._dummy(), 6.0)
	t.eq(_applied(r, &"scorch").map(func(e: BattleEvent) -> int: return e.get_int(&"delta")), [2], "两层，一次")
	var hits := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == H._uid(me, JAR))
	t.eq(hits.map(func(e: BattleEvent) -> int: return int(StatMath.to_float(e.get_int(&"amount")))), [24], "扔中那一下 24 点，一次")
	t.eq(_notes(r, FlaskToss.VOID_STATUS).size(), 0, "沾上了不写无效")
	var iron := U1._dummy()
	iron.immune_buffs = [&"scorch"] as Array[StringName]
	var flame := U1._dummy()
	flame.element_body = &"fire"
	for foe: CombatantSpec in [iron, flame]:
		var none := U1._fight(me, foe, 6.0)
		t.eq([_applied(none, &"scorch").size(), _notes(none, FlaskToss.VOID_STATUS).size()], [0, 1], "免疫的没沾上，写一次无效")
		var said := "\n".join(_lines(none, me))
		t.check(said.contains("火油罐无效") and said.contains("免疫"), "战记写清楚")


static func run_lime(t: TestCase) -> void:
	t.begin("FLASK-01 · 石灰包：对手接下来 3 次直接攻击减半，第 4 次照旧；身上的持续伤害不占次数")
	var db := U1._db()
	var foe_kit := func() -> CombatantSpec: return H._steady(H._kit(db, [[&"greatsword", Vector2i(0, 0)]]))
	var bare := U1._fight(H._steady(H._kit(db, [[SWORD, Vector2i(3, 0)]])), foe_kit.call(), 40.0)
	var r := U1._fight(H._steady(_armed(db, LIME)), foe_kit.call(), 40.0)
	var took := func(res: BattleResult) -> Array:
		return res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0 and DamagePacket.event_is_attack(e)).map(func(e: BattleEvent) -> float: return StatMath.to_float(e.get_int(&"amount")))
	var a: Array = took.call(bare)
	var b: Array = took.call(r)
	t.check(a.size() >= 5 and b.size() >= 5, "对手至少打了五下")
	for i in 5:
		t.check(absf(b[i] - a[i] * (0.5 if i < 3 else 1.0)) < 0.01, "第 %d 下：%.1f，平时 %.1f" % [i + 1, b[i], a[i]])


static func run_spikes(t: TestCase) -> void:
	t.begin("FLASK-01 · 铁蒺藜：对手每出手一次受 3 点，到 12 次为止；对手不出手就不受伤")
	var db := U1._db()
	var foe := H._kit(db, [[&"dagger" if db.get_def(&"dagger") != null else SWORD, Vector2i(0, 0)]])
	var me := _armed(db, SPIKES)
	var r := U1._fight(me, foe, 40.0)
	var pricks := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"source_side") == -1)
	t.eq(pricks.size(), 12, "正好十二次")
	t.check(pricks.all(func(e: BattleEvent) -> bool: return e.get_int(&"amount") == 3 * StatMath.ONE), "每次三点")
	var after := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 1).size()
	t.check(after > 14, "对手后面还在出手（共 %d 次）" % after)
	var idle := U1._fight(me, U1._dummy(), 10.0)
	t.eq(idle.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"source_side") == -1).size(), 0, "不出手就不受伤")


static func run_acid(t: TestCase) -> void:
	t.begin("FLASK-01 · 蚀甲瓶：打掉现有护甲四成、至少 40、最多打光，不伤生命；没有护甲写明无效")
	var db := U1._db()
	var me := _armed(db, ACID)
	for armor: float in [500.0, 60.0, 30.0]:
		var r := U1._fight(me, _with_armor(U1._dummy(), armor), 3.0)
		var strips := _notes(r, FlaskToss.STRIP)
		t.eq(strips.size(), 1, "护甲 %d：打掉一次" % armor)
		if strips.is_empty():
			continue
		# 短剑那一下先落在护甲上
		var took := 0
		for e: BattleEvent in r.log:
			if e == strips[0]:
				break
			if e.name == BattleEvent.DAMAGE and e.side == 1:
				took += e.get_int(&"absorbed")
		var left := StatMath.from_float(armor) - took
		@warning_ignore("integer_division")
		var want := mini(left, maxi(int(left * 0.4) / StatMath.ONE * StatMath.ONE, 40 * StatMath.ONE))
		t.eq((strips[0] as BattleEvent).get_int(&"amount"), want, "护甲 %d 打掉多少" % armor)
	var none := U1._fight(me, U1._dummy(), 6.0)
	t.eq([_notes(none, FlaskToss.STRIP).size(), _notes(none, FlaskToss.VOID_ARMOR).size()], [0, 1], "没有护甲：写无效")
	t.check("\n".join(_lines(none, me)).contains("没有护甲"), "战记写清楚")


static func _lines(r: BattleResult, me: CombatantSpec) -> Array:
	var names := {}
	for it in me.items:
		names[it.source_uid] = {SWORD: "短剑", JAR: "火油罐", LIME: "石灰包", SPIKES: "铁蒺藜", ACID: "蚀甲瓶"}.get(it.def_id, "?")
	return BattleNarrator.lines(r, ["你", "木桩"], [names, {}]).map(func(row: Dictionary) -> String: return String(row["text"]))


static func run_codec(t: TestCase) -> void:
	t.begin("FLASK-01 · 战斗输入写出再读回，打出来逐条一样；没带的局不写这一项")
	var db := U1._db()
	var me := _armed(db, JAR)
	var rules: Array[AbilityRule] = []
	var d := BattleInputCodec.encode(me, rules, {})
	t.check((d["items"] as Array).any(func(row: Dictionary) -> bool: return row.has("above")), "写了上方是谁")
	var back := BattleInputCodec.decode(d, rules)
	t.eq(H._fires(U1._fight(back, U1._dummy(), 6.0), back, JAR), H._fires(U1._fight(me, U1._dummy(), 6.0), me, JAR), "同一刻扔")
	var plain := BattleInputCodec.encode(H._kit(db, [[SWORD, Vector2i(3, 0)]]), rules, {})
	t.check(not (plain["items"][0] as Dictionary).has("above"), "没带：不写")


static func run_marks(t: TestCase) -> void:
	t.begin("FLASK-01 · 棋盘标记画在它指着的那格，跟着转")
	var db := U1._db()
	for rot in 4:
		t.eq(InventoryView.marker_offsets(db.get_def(JAR), rot).map(func(m: Array) -> Array: return [m[0], m[1]]), [[[Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][rot], "receive"]], "转 %d 下" % rot)
