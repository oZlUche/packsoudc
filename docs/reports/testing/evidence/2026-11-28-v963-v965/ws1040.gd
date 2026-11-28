extends SceneTree
## v9.63（PR #1040）磨刀石邻接：周围六格的武器伤害 +1，一把挨两格只算一份
var bad := 0
var db: ItemDatabase

func ok(c: bool, msg: String) -> void:
	print("WS1040 %s %s" % ["OK " if c else "BAD", msg])
	if not c: bad += 1

func _dmg(spec: CombatantSpec, inst: ItemInstance) -> float:
	var it = spec.item_of(inst.uid)
	return StatMath.to_float(it.stats.total_of(BattleStats.DAMAGE)) if it != null else -1.0

func _new(id: StringName) -> ItemInstance:
	return ItemInstance.create(db.get_def(id))

func _base(id: StringName) -> float:
	var b := GridInventory.new(Vector2i(6, 6), 0, false)
	var w := _new(id); b.place(w, Vector2i(0, 0), 0)
	return _dmg(BattleCompiler.compile(b, CompileInput.new()), w)

func _init() -> void:
	db = ItemDatabase.new(); db.load_dir()
	var d := db.get_def(&"whetstone")
	print("WS1040 磨刀石：形状 %s，标签 %s，可堆叠 %s，价值 %d" % [str(d.shape.cells if d.shape != null else "?"), str(d.tags), str(d.stackable), ItemValue.of(d)])
	var kb := _base(&"knife")
	print("WS1040 匕首自身伤害 %.1f" % kb)
	# 1 四个朝向：用一格的测试匕首（复制匕首、形状改成 1 格）逐格扫，看哪些格吃到 +1
	var one := db.get_def(&"knife").duplicate() as ItemDef
	one.shape = ItemShape.new()
	var all_ok := true
	for rot in 4:
		var g0 := GridInventory.new(Vector2i(7, 7), 0, false)
		var st0 := ItemInstance.create(db.get_def(&"whetstone"))
		if not g0.place(st0, Vector2i(3, 3), rot): print("WS1040 朝向 %d 放不下" % rot); continue
		var sc: Array = []
		for yy in 7:
			for xx in 7:
				if g0.cell_uid(Vector2i(xx, yy)) == st0.uid: sc.append(Vector2i(xx, yy))
		var hits := []
		for y in 7:
			for x in 7:
				var c := Vector2i(x, y)
				if sc.has(c): continue
				var g := GridInventory.new(Vector2i(7, 7), 0, false)
				var st := ItemInstance.create(db.get_def(&"whetstone")); g.place(st, Vector2i(3, 3), rot)
				var k := ItemInstance.create(one)
				if not g.place(k, c, 0): continue
				var dv := _dmg(BattleCompiler.compile(g, CompileInput.new()), k)
				if is_equal_approx(dv, kb + 1.0): hits.append(c)
		# 期望：沿长边两侧各两格、两端各一格
		var lo: Vector2i = sc[0]; var hi: Vector2i = sc[0]
		for c in sc: lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y)); hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
		var want := []
		if lo.x == hi.x: want = [Vector2i(lo.x, lo.y - 1), Vector2i(lo.x, hi.y + 1), Vector2i(lo.x - 1, lo.y), Vector2i(lo.x - 1, hi.y), Vector2i(lo.x + 1, lo.y), Vector2i(lo.x + 1, hi.y)]
		else: want = [Vector2i(lo.x - 1, lo.y), Vector2i(hi.x + 1, lo.y), Vector2i(lo.x, lo.y - 1), Vector2i(hi.x, lo.y - 1), Vector2i(lo.x, lo.y + 1), Vector2i(hi.x, lo.y + 1)]
		var same := hits.size() == want.size()
		for w in want: if not hits.has(w): same = false
		all_ok = all_ok and same
		print("WS1040 朝向 %d：磨刀石占 %s；吃到 +1 的格 %s%s" % [rot, str(sc), str(hits), "" if same else "（应 %s）" % str(want)])
	ok(all_ok, "四个朝向：吃到 +1 的都正好是四周六格（沿长边两侧各两格、两端各一格），对角不吃")
	# 2 盾 / 护甲不吃，只认武器
	var b2 := GridInventory.new(Vector2i(4, 4), 0, false)
	var s2 := _new(&"whetstone"); b2.place(s2, Vector2i(1, 1), 0)
	var sh := _new(&"round_shield")
	var placed_sh := b2.place(sh, Vector2i(2, 1), 0)
	var sp2 := BattleCompiler.compile(b2, CompileInput.new())
	var it = sp2.item_of(sh.uid)
	ok(placed_sh and (it == null or it.stats.total_of(BattleStats.DAMAGE) == 0), "旁边是圆盾：不加伤害")
	# 3 两块磨刀石夹一把：+2
	var b3 := GridInventory.new(Vector2i(4, 3), 0, false)
	var sa := _new(&"whetstone"); var sb := _new(&"whetstone"); var mid := _new(&"knife")
	b3.place(sa, Vector2i(0, 0), 0); b3.place(mid, Vector2i(1, 0), 0); b3.place(sb, Vector2i(2, 0), 0)
	var v3 := _dmg(BattleCompiler.compile(b3, CompileInput.new()), mid)
	ok(is_equal_approx(v3, kb + 2.0), "两块磨刀石夹一把匕首：%.1f（自身 %.1f，各算一份 = +2）" % [v3, kb])
	# 4 标了不参战的磨刀石不给
	sa.set_benched(true); sb.set_benched(true)
	var v4 := _dmg(BattleCompiler.compile(b3, CompileInput.new()), mid)
	ok(is_equal_approx(v4, kb), "两块都标不参战：%.1f（不加）" % v4)
	# 5 大武器（双手剑类，多格）挨着两格：只 +1
	var b5 := GridInventory.new(Vector2i(4, 5), 0, false)
	var s5 := _new(&"whetstone"); b5.place(s5, Vector2i(0, 1), 0)
	var big := _new(&"flame_bonesteel_broadsword")
	var bb := _base(&"flame_bonesteel_broadsword")
	var ok5 := false
	for rot in 4:
		if b5.place(big, Vector2i(1, 0), rot): ok5 = true; break
	var v5 := _dmg(BattleCompiler.compile(b5, CompileInput.new()), big) if ok5 else -1.0
	pass
	ok(ok5 and is_equal_approx(v5, bb + 1.0), "多格的骨钢阔剑贴着磨刀石两格：%.1f（自身 %.1f）" % [v5, bb])
	print("WS1040 完 BAD %d" % bad)
	quit(0)
