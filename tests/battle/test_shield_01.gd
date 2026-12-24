## SHIELD-01：回字盾、蜡封盾、钉板、弹簧圆盾、油布伞 —— 特点在战斗里、提示上、战报里都对得上；格挡照旧只算最高
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const WH := preload("res://tests/battle/test_weapon_habits.gd")
const NEW := {&"ring_shield": [8, 3, 7, 10.0], &"wax_shield": [4, 2, 3, 12.0], &"spiked_board": [3, 1, 4, 3.0],
	&"spring_buckler": [4, 2, 4, 5.0], &"oilskin_umbrella": [3, 2, 2, 2.0]}


## 对手：[param id] 一直打。锤每下 50，格挡减多少看得清；短剑打得勤
static func _foe(db: ItemDatabase, id: StringName = &"shortsword") -> CombatantSpec:
	return WH._steady(WH._kit(db, [[id, Vector2i(0, 0)]]))


static func _marcus(spec: CombatantSpec) -> CombatantSpec:
	spec.block_rule = P07MarcusGuardRun.rule_for(P07MarcusGuardRun.shields_of(spec))
	return spec


## 挨的每一下被格挡掉多少（点）
static func _blocks(r: BattleResult) -> Array:
	var out := []
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 0:
			out.append(StatMath.to_float(e.get_int(&"block")))
	return out


static func _near(t: TestCase, got: float, want: float, eps: float, msg: String) -> void:
	t.check(absf(got - want) <= eps, "%s（要 %.2f，得 %.2f）" % [msg, want, got])


static func _haste(spec: CombatantSpec, uid: int) -> float:
	return StatMath.to_float(spec.item_of(uid).stats.total_of(BattleStats.HASTE))


## 提示正文，去掉排版标记和空格
static func _tip(db: ItemDatabase, id: StringName) -> String:
	var body := str((ItemTooltip.describe_full(ItemInstance.create(db.get_def(id))) as Dictionary)["body"])
	return RegEx.create_from_string("\\[[^\\]]*\\]").sub(body, "", true).replace(" ", "").replace("　", "")


static func run_catalog(t: TestCase) -> void:
	t.begin("SHIELD-01 · 五面都在：格数、稀有度、重量、格挡，说明留空，搜得到；铁匠铺各一张配方")
	var db := U1._db()
	var cands := SearchSession.candidates(SearchRules.new(), db)
	for id: StringName in NEW:
		var d := db.get_def(id)
		t.eq([d.cell_count(), d.rarity, int(d.weight), float(d.combat.base_stats["block"])], NEW[id], "%s 的数" % id)
		t.check(d.description == "" and d.tags.has(&"shield") and cands.has(id), "%s 是盾、说明空、搜得到" % id)
		var recipe: SmithRecipeDef = load("res://data/smith_recipes/smith_%s.tres" % id)
		t.check(recipe != null and String(recipe.output) == String(id), "%s 有配方" % id)


static func run_ring(t: TestCase) -> void:
	t.begin("SHIELD-01 · 回字盾：正中那件急速 +60%，摆外面不加；占八格；转四个方向都一样；拿得出来")
	var db := U1._db()
	for rot in 4:
		var board := U1._board()
		t.check(U1._put(board, db, &"ring_shield", Vector2i(1, 1), rot) != null, "转 %d 下放得下" % rot)
		var inside := U1._put(board, db, &"brass_gear", Vector2i(2, 2))
		var outside := U1._put(board, db, &"brass_gear", Vector2i(4, 2))
		t.check(inside != null and outside != null, "正中和外面都放得进")
		var spec := U1._spec(board)
		if inside != null and outside != null:
			_near(t, _haste(spec, inside.uid) - _haste(spec, outside.uid), 0.6, 0.001, "正中那件多 60%")
			t.check(board.remove(inside.uid) != null and board.cell_uid(Vector2i(2, 2)) == GridInventory.EMPTY_UID, "拿得出来")
	var full := U1._board()
	U1._put(full, db, &"ring_shield", Vector2i(1, 1))
	t.check(U1._put(full, db, &"shortsword", Vector2i(2, 2)) == null, "占一格以上的放不进正中")


static func run_ring_bags(t: TestCase) -> void:
	t.begin("SHIELD-01 · 回字盾跨包：正中没有包格就放不进东西；另一只包垫上以后放得进，照样加")
	var db := U1._db()
	var board := GridInventory.new(Vector2i(8, 6), 0, true)
	for at: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 0), Vector2i(1, 2), Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2)]:
		board.place(ItemInstance.create(_cell_bag()), at, 0)
	t.check(U1._put(board, db, &"ring_shield", Vector2i.ZERO) != null, "八只一格的包，盾跨着放")
	t.check(U1._put(board, db, &"brass_gear", Vector2i(1, 1)) == null, "正中没有包格：放不进")
	board.place(ItemInstance.create(_cell_bag()), Vector2i(1, 1), 0)
	var gear := U1._put(board, db, &"brass_gear", Vector2i(1, 1))
	t.check(gear != null, "垫了包：放得进")
	if gear != null:
		_near(t, _haste(U1._spec(board), gear.uid), 1.6, 0.001, "照样加")


static func _cell_bag() -> ItemDef:
	var d := ItemDef.new()
	d.id = &"cell_bag"
	d.is_bag = true
	d.shape = ItemShape.new()
	d.shape.cells = [Vector2i.ZERO] as Array[Vector2i]
	return d


static func run_wax(t: TestCase) -> void:
	t.begin("SHIELD-01 · 蜡封盾：每挨两下 −1，最低 3；掉到比别的盾低就换那面；下一场重新算；战报写出来")
	var db := U1._db()
	var spec := WH._kit(db, [[&"wax_shield", Vector2i(0, 0)]])
	var r := U1._fight(spec, _foe(db, &"granite_maul"), 70.0)
	t.eq(_blocks(r).slice(0, 20), [12.0, 12.0, 11.0, 11.0, 10.0, 10.0, 9.0, 9.0, 8.0, 8.0, 7.0, 7.0, 6.0, 6.0, 5.0, 5.0, 4.0, 4.0, 3.0, 3.0], "逐下")
	t.eq(U1._effect(r, WearOwnBlock.EFFECT).size(), 9, "减了九次")
	t.eq(_blocks(U1._fight(spec, _foe(db, &"granite_maul"), 70.0))[0], 12.0, "下一场又是 12")
	var two := WH._kit(db, [[&"wax_shield", Vector2i(0, 0)], [&"steel_round_shield", Vector2i(3, 0)]])
	t.eq(_blocks(U1._fight(two, _foe(db, &"granite_maul"), 70.0)).slice(0, 13), [12.0, 12.0, 11.0, 11.0, 10.0, 10.0, 9.0, 9.0, 8.0, 8.0, 7.0, 7.0, 7.0], "旁边有 7 的盾")
	t.check(_tip(db, &"wax_shield").contains("最低3"), "提示写着最低 3")


static func run_spikes(t: TestCase) -> void:
	t.begin("SHIELD-01 · 钉板：每格挡 3 次给 2 层流血；自己不是最高的那面也算；没被格挡的不算")
	var db := U1._db()
	for rows: Array in [[[&"spiked_board", Vector2i(0, 0)]], [[&"spiked_board", Vector2i(0, 0)], [&"kite_shield", Vector2i(2, 0)]]]:
		var r := U1._fight(WH._kit(db, rows), _foe(db), 20.0)
		var seen := 0
		var given := 0
		var right := true
		for e: BattleEvent in r.log:
			if e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"block") > 0:
				seen += 1
			elif e.name == BattleEvent.STATUS_STACKED and e.side == 1 and String(e.payload["buff"]) == "bleed":
				given += 1
				right = right and seen == given * 3 and e.get_int(&"delta") == 2
		t.check(given >= 2 and right, "%d 面盾：格挡 %d 次，给了 %d 次" % [rows.size(), seen, given])
	var bare := U1._fight(WH._kit(db, [[&"spiked_board", Vector2i(0, 0)]]), WH._kit(db, [[&"poisoned_knife", Vector2i(0, 0)]]), 10.0)
	var dots := bare.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"block") == 0)
	t.check(not dots.is_empty(), "中毒掉血不走格挡，也不攒次数")


static func run_spring(t: TestCase) -> void:
	t.begin("SHIELD-01 · 弹簧圆盾：每格挡 4 次，挨着的武器提前 0.4 秒；隔一格、不是武器不动；命中不推")
	var db := U1._db()
	var spring := [&"spring_buckler", Vector2i(2, 2)]
	var run := func(rows: Array) -> Array:
		var spec := WH._kit(db, rows)
		var r := U1._fight(spec, _foe(db), 20.0)
		return [WH._phase(r, WeaponHabits.PUSH), WH._fires(r, spec, &"granite_maul").size(), r, spec]
	var near: Array = run.call([spring, [&"granite_maul", Vector2i(4, 2)]])
	var far: Array = run.call([spring, [&"granite_maul", Vector2i(5, 2)]])
	var blocked := _blocks(near[2]).filter(func(n: float) -> bool: return n > 0.0).size()
	t.check(not (near[0] as Array).is_empty() and (near[0] as Array).size() <= blocked >> 2, "格挡 %d 次，推了 %d 次" % [blocked, (near[0] as Array).size()])
	t.check((near[0] as Array).all(func(e: BattleEvent) -> bool: return e.get_int(&"fp") <= StatMath.from_float(0.4)), "每次最多 0.4 秒")
	t.check(near[1] > far[1], "挨着多出手：%d 比 %d" % [near[1], far[1]])
	t.eq((far[0] as Array).size(), 0, "隔一格：不推")
	t.eq(((run.call([spring, [&"brass_gear", Vector2i(4, 2)]]) as Array)[0] as Array).size(), 0, "挨着的不是武器：不推")
	var rules: Array[AbilityRule] = []
	var back := BattleInputCodec.decode(BattleInputCodec.encode(near[3], rules, {}), rules)
	t.eq(U1._fight(back, _foe(db), 20.0).log.size(), (near[2] as BattleResult).log.size(), "战斗输入写出再读回，打出来一样")
	var tip := _tip(db, &"spring_buckler")
	t.check(tip.contains("0.4秒") and not tip.contains("命中后"), "提示只写一遍，不写命中后")


static func run_umbrella(t: TestCase) -> void:
	t.begin("SHIELD-01 · 油布伞：另给 4 点庇护，和格挡只算高的那个")
	var db := U1._db()
	var r := U1._fight(WH._kit(db, [[&"oilskin_umbrella", Vector2i(0, 0)]]), _foe(db), 6.0)
	var hits := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0)
	t.check(not hits.is_empty() and hits.all(func(e: BattleEvent) -> bool: return e.get_int(&"aegis") == StatMath.from_float(4.0)), "物理攻击减 4")


static func run_marcus(t: TestCase) -> void:
	t.begin("SHIELD-01 · 马库斯：最高的全算，其余算四成；蜡封盾掉下来以后主副跟着换；别人照旧只算最高")
	var db := U1._db()
	var rows := [[&"wax_shield", Vector2i(0, 0)], [&"steel_round_shield", Vector2i(3, 0)]]
	var got := _blocks(U1._fight(_marcus(WH._kit(db, rows)), _foe(db, &"granite_maul"), 40.0)).slice(0, 13)
	var want := [14.8, 14.8, 13.8, 13.8, 12.8, 12.8, 11.8, 11.8, 10.8, 10.8, 9.8, 9.8, 9.4]
	for i in want.size():
		_near(t, got[i], want[i], 0.01, "第 %d 下" % (i + 1))
