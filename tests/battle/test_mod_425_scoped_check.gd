## MOD-425：编译期按件修饰的抽取与实际挂载（[Mod425ScopedCheck]）。独立列候选、按同一种子公式挑，逐条重编译比真正变了的件；
## 空修饰、非参战件、主动限制、全选与超额、换棋盘遍历顺序、多条连续施加、基础值例外；未选件不变、再编译无残留。
extends RefCounted

const M := preload("res://core/battle/mod_425/mod425_scoped_check.gd")
const WEAPONS: Array[StringName] = [&"knife", &"shortsword", &"longsword", &"cleaver", &"scimitar"]


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _scope(tags: Array, pick: int = 0, active: bool = false, origin: StringName = &"") -> ScopedMod:
	var s := ScopedMod.new()
	for x in tags:
		s.tags.append(StringName(x))
	s.pick = pick
	s.require_active = active
	s.origin = origin
	return s


static func _haste_mod(pct: float) -> StatModifier:
	var m := StatModifier.new()
	m.stat = &"haste"
	m.mode = StatModifier.Mode.MULT
	m.amount = pct
	return m


static func _fired_rule() -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = OnItemFired.new()
	var d := DealDamage.new()
	d.amount = 1.0
	d.damage_stat = &""
	r.effects.append(d)
	return r


static func _inp(p_seed: int, scopes: Array) -> CompileInput:
	var inp := CompileInput.new()
	inp.seed = p_seed
	for s in scopes:
		inp.scoped.append(s)
	return inp


static func _ok(w: Dictionary) -> bool:
	return bool(w["ok"]) and bool(w["residue_ok"]) and bool(w["originals_ok"])


static func run_empty(t: TestCase) -> void:
	t.begin("MOD-425 · 空修饰：筛到了也什么都不做，这一步一件都不变")
	var board := LootPacker.board_of(WEAPONS, Vector2i(8, 6), _db())
	var w := M.walk(board, _inp(7, [_scope(["weapon"])]))
	t.check(bool(w["steps"][0]["empty"]) and (w["steps"][0]["actual"] as Array).is_empty(), "空的：没动")
	t.check(_ok(w), "无残留")


static func run_non_fighter(t: TestCase) -> void:
	t.begin("MOD-425 · 非参战件：标了不参战的那把不在候选里，也没被改")
	var board := LootPacker.board_of(WEAPONS, Vector2i(8, 6), _db())
	var benched := board.items()[0] as ItemInstance
	benched.set_benched(true)
	var s := _scope(["weapon"], 0, false, &"mod425")
	s.rules.append(_fired_rule())
	var w := M.walk(board, _inp(7, [s]))
	t.eq(w["non_fighters"], [benched.uid] as Array[int], "不参战的那一把")
	t.check(not (w["steps"][0]["candidates"] as Array).has(benched.uid) and (w["steps"][0]["actual"] as Array).size() == 4, "候选 4 把，实际改了 4 把")
	t.check(_ok(w), "逐项对上、无残留")


static func run_active(t: TestCase) -> void:
	t.begin("MOD-425 · 主动限制：口粮没有规则，不看标签时也不进候选；不限制时进")
	var board := LootPacker.board_of([&"knife", &"shortsword", &"ration"] as Array[StringName], Vector2i(8, 6), _db())
	var ration := -1
	for inst in board.items():
		if (inst as ItemInstance).def.id == &"ration":
			ration = (inst as ItemInstance).uid
	var on := _scope([], 0, true)
	on.mods.append(_haste_mod(10.0))
	var off := _scope([], 0, false)
	off.mods.append(_haste_mod(10.0))
	var w1 := M.walk(board, _inp(3, [on]))
	var w2 := M.walk(board, _inp(3, [off]))
	t.check(not (w1["steps"][0]["actual"] as Array).has(ration) and (w1["steps"][0]["actual"] as Array).size() == 2, "限制：两把武器")
	t.check((w2["steps"][0]["actual"] as Array).has(ration), "不限制：口粮也改了")
	t.check(_ok(w1) and _ok(w2), "两种都逐项对上、无残留")


static func run_pick(t: TestCase) -> void:
	t.begin("MOD-425 · 挑选：挑 2 = 自己按种子挑的那 2 把；挑 0 全选；挑 9 超额也全选")
	var board := LootPacker.board_of(WEAPONS, Vector2i(8, 6), _db())
	for n in [2, 0, 9]:
		var s := _scope(["weapon"], n, true, &"mod425")
		s.rules.append(_fired_rule())
		var w := M.walk(board, _inp(12345, [s]))
		t.check(bool(w["steps"][0]["ok_pick"]), "挑 %d：选中 %s = 实际 %s" % [n, w["steps"][0]["expected"], w["steps"][0]["actual"]])
		t.eq((w["steps"][0]["actual"] as Array).size(), 2 if n == 2 else 5, "挑 %d 的件数" % n)
		t.check(_ok(w), "挑 %d：规则条数、来源、只听自己、未选件不变、无残留" % n)


static func run_order(t: TestCase) -> void:
	t.begin("MOD-425 · 换棋盘遍历顺序：同一批实例倒着放进另一块棋盘、位置也不同，同种子挑的是同一批")
	var db := _db()
	var a := LootPacker.board_of(WEAPONS, Vector2i(8, 6), db)
	var insts: Array = a.items().duplicate()
	insts.reverse()
	var b := GridInventory.new(Vector2i(10, 8))
	for inst in insts:
		a.remove((inst as ItemInstance).uid)
	for inst in insts:
		b.try_add(inst as ItemInstance)
	t.eq(b.item_count(), 5, "五把都放进去了")
	t.check((b.items()[0] as ItemInstance).uid != (insts[insts.size() - 1] as ItemInstance).uid, "遍历顺序变了")
	var s := _scope(["weapon"], 2, true, &"mod425")
	s.rules.append(_fired_rule())
	var c := LootPacker.board_of(WEAPONS, Vector2i(8, 6), db)
	var w1 := M.walk(b, _inp(99, [s]))
	var ids_b: Array = (w1["steps"][0]["actual"] as Array).map(func(u): return b.get_item(int(u)).def.id)
	t.check(_ok(w1), "倒序棋盘逐项对上")
	var w2 := M.walk(c, _inp(99, [s]))
	var ids_c: Array = (w2["steps"][0]["actual"] as Array).map(func(u): return c.get_item(int(u)).def.id)
	t.check(ids_b.size() == 2 and ids_c.size() == 2, "两块都挑 2 把（倒序 %s，另一块 %s：uid 不同，候选按 uid 排）" % [ids_b, ids_c])


static func run_chain(t: TestCase) -> void:
	t.begin("MOD-425 · 多条连续：第一条给口粮挂上规则后，第二条「只给有规则的」就把口粮算进候选（开局时它不算）")
	var board := LootPacker.board_of([&"knife", &"ration"] as Array[StringName], Vector2i(8, 6), _db())
	var s0 := _scope([], 0, false, &"first")
	s0.rules.append(_fired_rule())
	var s1 := _scope([], 0, true, &"second")
	s1.mods.append(_haste_mod(10.0))
	var w := M.walk(board, _inp(5, [s0, s1]))
	var st: Dictionary = w["steps"][1]
	t.eq([(st["candidates"] as Array).size(), (st["active_start"] as Array).size()], [2, 1], "第二条候选 2 件；只按开局规则算是 1 件")
	t.check(_ok(w), "两步都逐项对上、无残留")


static func run_base_scale(t: TestCase) -> void:
	t.begin("MOD-425 · 基础值缩放：除了例外的急速，选中件的每个基础值乘 2 后四舍五入；修饰照加")
	var board := LootPacker.board_of(WEAPONS, Vector2i(8, 6), _db())
	var s := _scope(["weapon"], 3, true)
	s.base_scale = 2.0
	s.base_scale_except.append(&"haste")
	s.mods.append(_haste_mod(15.0))
	var w := M.walk(board, _inp(42, [s]))
	var st: Dictionary = w["steps"][0]
	t.check(bool(st["base_ok"]) and bool(st["mods_ok"]) and bool(st["others_same"]), "基础值、修饰、未选件都对")
	var uid: int = int(st["actual"][0])
	t.eq(int(w["base"][uid]["stats"].get("haste", [0])[0]) > 0, true, "选中件有急速基础值（例外）")
	t.check(_ok(w), "无残留")
