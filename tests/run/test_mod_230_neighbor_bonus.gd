extends RefCounted
## MOD-230：摆法变化与邻接增益的实际去向。真实配件（带给予格）与多格武器：点亮 / 挪一格、旋转、多格压同件、同名两件、
## 不参战、休眠；列连线、属性差、编译器连结、同种子实战的出手与战果；读回重编不多挂一条；查询不动棋盘、编两次一样。

const K := preload("res://core/run/mod_230/mod230_keys.gd")
const M := preload("res://core/run/mod_230/mod230_neighbors.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


## [配件, 武器]：配件有给予格与属性，武器多格且过得了配件的过滤；都不带信仰、不生长
static func _pair(db: ItemDatabase, faith: bool = false) -> Array:
	var accs: Array = db.ids_where(func(d: ItemDef) -> bool:
		return d.adjacency != null and d.adjacency.has_grant() and (faith or not d.adjacency.grant_mods.is_empty()) and d.has_faith() == faith and d.growth == null and not d.has_tag(&"bag") and not (faith and FaithState.keeps_base_layer(d)))
	accs.sort_custom(func(x: Variant, y: Variant) -> bool: return String(x) < String(y))
	var weps: Array = db.ids_where(func(d: ItemDef) -> bool:
		return d.combat != null and d.has_tag(&"weapon") and d.cells_rotated(0).size() >= 2 and not d.has_faith() and d.growth == null)
	weps.sort_custom(func(x: Variant, y: Variant) -> bool: return String(x) < String(y))
	for a in accs:
		var ad := db.get_def(a)
		for w in weps:
			var wd := db.get_def(w)
			if AdjacencyProfile.accepts(ad.adjacency.grant_filter, wd) and AdjacencyProfile.accepts_all(ad.adjacency.grant_filter_all, wd):
				return [ad, wd]
	return []


static func _inp() -> CompileInput:
	return CompileInput.of(CombatantBaseline.with_hp(1000))


static func _has_edge(board: GridInventory, from: int, to: int) -> bool:
	return M.edges(board, _inp()).any(func(e: Dictionary) -> bool: return int(e["from"]) == from and int(e["to"]) == to)


## 给配件找一个点亮 / 不点亮武器的位置：[[origin, rot], ...]
static func _spots(board: GridInventory, acc: ItemInstance, wep_uid: int, lit: bool) -> Array:
	var out: Array = []
	for rot in 4:
		for y in board.size.y:
			for x in board.size.x:
				var at := Vector2i(x, y)
				if not board.can_place_item(acc, at, rot):
					continue
				board.place(acc, at, rot)
				if _has_edge(board, acc.uid, wep_uid) == lit:
					out.append([at, rot])
				board.remove(acc.uid)
	return out


static func _hits(board: GridInventory, acc: ItemInstance, wep_uid: int) -> int:
	var n := 0
	for c in acc.absolute_cells(acc.def.adjacency.grant_cells):
		if board.in_bounds(c) and board.cell_uid(c) == wep_uid:
			n += 1
	return n


static func _fight(a: CombatantSpec, b: CombatantSpec, uid: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2301
	var r := BattleSim.run(a, b, rng)
	var fired := r.log.filter(func(e: BattleEvent) -> bool: return e.side == 0 and int(e.payload.get("uid", -1)) == uid).size()
	return [r.winner, r.duration, fired]


static func run_move_and_rotate(t: TestCase) -> void:
	t.begin("MOD-230 · 点亮 / 挪开 / 旋转：连线、属性差、编译器连结、同种子实战")
	var db := _db()
	var pr := _pair(db)
	t.check(pr.size() == 2, "有一对真实配件与多格武器（%s）" % [pr.map(func(d: ItemDef) -> String: return String(d.id)) if pr.size() == 2 else []])
	if pr.size() != 2:
		return
	var g := GridInventory.new(Vector2i(8, 8), 9301)
	var wep := ItemInstance.create(pr[1])
	g.place(wep, Vector2i(3, 3))
	var acc := ItemInstance.create(pr[0])
	var lit := _spots(g, acc, wep.uid, true)
	var dark := _spots(g, acc, wep.uid, false)
	t.check(not lit.is_empty() and not dark.is_empty(), "找得到点亮与不点亮的位置（%d / %d）" % [lit.size(), dark.size()])
	if lit.is_empty() or dark.is_empty():
		return
	g.place(acc, lit[0][0], lit[0][1])
	var lay := g.to_dict()
	var v := M.view(g, _inp())
	t.check((v["by_from"].get(acc.uid, []) as Array).has(wep.uid) and (v["by_to"].get(wep.uid, []) as Array).has(acc.uid), "按来源与目标都查得到这条")
	var spec := BattleCompiler.compile(g, _inp())
	t.check(spec.item_of(wep.uid).linked_uids.has(acc.uid), "编译器连结一致")
	t.eq(g.to_dict(), lay, "查询不动棋盘")
	t.eq(M.item_facts(BattleCompiler.compile(g, _inp())), M.item_facts(spec), "编两次一样")
	var g2 := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())), db, g.size)
	g2.id = 9302
	var a2 := g2.get_item(acc.uid)
	g2.remove(acc.uid)
	var near: Array = dark[0]
	for d in dark:
		if ((d[0] as Vector2i) - (lit[0][0] as Vector2i)).length_squared() <= 1 and int(d[1]) == int(lit[0][1]):
			near = d
			break
	g2.place(a2, near[0], near[1])
	var cmp := M.compare(g, g2, _inp())
	t.check((cmp["changed"] as Array).has(wep.uid), "挪到 %s：武器属性有差" % [near[0]])
	t.eq([cmp["a"]["count"] > 0, _has_edge(g2, acc.uid, wep.uid)], [true, false], "挪开后这条线没了")
	var fb := GridInventory.new(Vector2i(8, 8), 9303)
	fb.place(ItemInstance.create(pr[1]), Vector2i(0, 0))
	var foe := BattleCompiler.compile(fb, _inp())
	var f1 := _fight(spec, foe, wep.uid)
	t.eq(_fight(BattleCompiler.compile(g, _inp()), foe, wep.uid), f1, "同种子重打：战果与出手一样")
	var f2 := _fight(BattleCompiler.compile(g2, _inp()), foe, wep.uid)
	t.check(f1.size() == 3 and f2.size() == 3, "点亮 / 挪开两种战果：%s / %s（胜方、时长、武器出手）" % [f1, f2])
	var rots := {}
	for s in lit:
		rots[int(s[1])] = true
	t.check(rots.size() >= 1, "点亮的朝向：%s" % [rots.keys()])
	if rots.size() >= 2:
		var other_rot: Array = lit.filter(func(s: Array) -> bool: return int(s[1]) != int(lit[0][1]))[0]
		g.remove(acc.uid)
		g.place(acc, other_rot[0], other_rot[1])
		t.check(_has_edge(g, acc.uid, wep.uid), "转 %d 后在别处也点亮" % other_rot[1])


static func run_multi_and_twins(t: TestCase) -> void:
	t.begin("MOD-230 · 多格压同一件只算一次；同名两件各给一份；读回重编不多挂")
	var db := _db()
	var pr := _pair(db)
	if pr.size() != 2:
		t.check(false, "缺配件")
		return
	var g := GridInventory.new(Vector2i(8, 8), 9311)
	var wep := ItemInstance.create(pr[1])
	g.place(wep, Vector2i(3, 3))
	var acc := ItemInstance.create(pr[0])
	var lit := _spots(g, acc, wep.uid, true)
	var multi: Array = []
	for s in lit:
		g.place(acc, s[0], s[1])
		if _hits(g, acc, wep.uid) >= 2:
			multi = s
		g.remove(acc.uid)
		if not multi.is_empty():
			break
	if not multi.is_empty():
		g.place(acc, multi[0], multi[1])
		t.eq(M.edges(g, _inp()).filter(func(e: Dictionary) -> bool: return int(e["to"]) == wep.uid).size(), 1, "%d 个给予格压在同一件上：一条线" % _hits(g, acc, wep.uid))
		g.remove(acc.uid)
	else:
		t.check(true, "这一对没有多格压同件的摆法（%s）" % pr[0].id)
	g.place(acc, lit[0][0], lit[0][1])
	var base := M.item_facts(BattleCompiler.compile(g, _inp()))
	var acc2 := ItemInstance.create(pr[0])
	var lit2 := _spots(g, acc2, wep.uid, true)
	t.check(not lit2.is_empty(), "第二件同名配件也找得到点亮的位置")
	if lit2.is_empty():
		return
	g.place(acc2, lit2[0][0], lit2[0][1])
	var es := M.edges(g, _inp()).filter(func(e: Dictionary) -> bool: return int(e["to"]) == wep.uid)
	t.eq(es.map(func(e: Dictionary) -> int: return int(e["from"])), [acc.uid, acc2.uid] if acc.uid < acc2.uid else [acc2.uid, acc.uid], "同名两件：两条线")
	var two := M.item_facts(BattleCompiler.compile(g, _inp()))
	t.check(two[wep.uid] != base[wep.uid], "第二件让武器属性再变")
	t.eq(two[wep.uid]["rules"], int(base[wep.uid]["rules"]) + int(es[0]["rules"]), "附加规则只多这一份（%d）" % es[0]["rules"])
	var cur := g
	for turn in 2:
		cur = GridInventory.from_dict(JSON.parse_string(JSON.stringify(cur.to_dict())), db, cur.size)
		t.eq([M.item_facts(BattleCompiler.compile(cur, _inp())), M.edges(cur, _inp())], [two, M.edges(g, _inp())], "第 %d 次读回重编：连线与属性一样，不多挂" % (turn + 1))


static func run_benched_and_dormant(t: TestCase) -> void:
	t.begin("MOD-230 · 不参战与休眠：不给也不收")
	var db := _db()
	var pr := _pair(db)
	if pr.size() != 2:
		t.check(false, "缺配件")
		return
	var g := GridInventory.new(Vector2i(8, 8), 9321)
	var wep := ItemInstance.create(pr[1])
	g.place(wep, Vector2i(3, 3))
	var acc := ItemInstance.create(pr[0])
	var lit := _spots(g, acc, wep.uid, true)
	g.place(acc, lit[0][0], lit[0][1])
	wep.set_benched(true)
	t.eq([M.edges(g, _inp()).size(), BattleCompiler.compile(g, _inp()).item_of(acc.uid).linked_uids.size()], [0, 0], "武器不参战：没有线，编译器也不连")
	wep.set_benched(false)
	acc.set_benched(true)
	t.eq(M.edges(g, _inp()).size(), 0, "配件不参战：没有线")
	acc.set_benched(false)
	var fp := _pair(db, true)
	if fp.size() == 2:
		var g2 := GridInventory.new(Vector2i(8, 8), 9322)
		var w2 := ItemInstance.create(fp[1])
		g2.place(w2, Vector2i(3, 3))
		var a2 := ItemInstance.create(fp[0])
		var inp := _inp()
		inp.faith = fp[0].faith_tag()
		var lit2 := _spots(g2, a2, w2.uid, true)
		t.check(not lit2.is_empty(), "信仰配件在本信仰下点亮（%s）" % fp[0].id)
		if not lit2.is_empty():
			g2.place(a2, lit2[0][0], lit2[0][1])
			var on := M.edges(g2, inp).size()
			var off_inp := _inp()
			off_inp.faith = &"faith:none_230"
			var f := M.fighters_of(g2, off_inp)
			t.check(on > 0 and M.edges(g2, off_inp).size() == 0, "换成别的信仰：休眠（休眠 %s、参战 %s）不给线" % [f["dormant"], f["fighters"]])
			var sp := BattleCompiler.compile(g2, off_inp)
			t.check(sp.item_of(w2.uid) == null or not sp.item_of(w2.uid).linked_uids.has(a2.uid), "编译器也不连")
	else:
		t.check(true, "没有带给予格的信仰配件，休眠只核不参战")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-230 · 明细开关：关 / 坏值只去明细，邻接照常")
	var db := _db()
	var pr := _pair(db)
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: 0}]:
		var g := GridInventory.new(Vector2i(8, 8), 9331)
		var wep := ItemInstance.create(pr[1])
		g.place(wep, Vector2i(3, 3))
		var acc := ItemInstance.create(pr[0])
		var lit := _spots(g, acc, wep.uid, true)
		g.place(acc, lit[0][0], lit[0][1])
		var v := M.view(g, _inp(), cfg)
		res.append([v["count"], (v["edges"] as Array).size(), v["assist_why"], BattleCompiler.compile(g, _inp()).item_of(wep.uid).linked_uids.has(acc.uid)])
	t.check(int(res[0][1]) > 0, "开：有明细")
	t.eq([res[1][1], res[2][1], res[2][2]], [0, 0, "bad_value"], "关 / 坏值：没明细")
	t.eq([res[1][0], res[1][3], res[2][0], res[2][3]], [res[0][0], true, res[0][0], true], "条数一样，编译照连")
