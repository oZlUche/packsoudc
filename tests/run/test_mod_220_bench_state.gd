extends RefCounted
## MOD-220：背包参战标记与本场编译快照。真开局（战袋棋盘）放两把武器：同件退出与恢复、重复点击、换同名件、
## 冻结后旧回调与冻结期改动、阶段外拒收；对照占格、重量、移动、真实编译来源与同种子战果；本场快照与下一次编译的边界；
## 两轮存读；开关只动回执。

const K := preload("res://core/run/mod_220/mod220_keys.gd")
const M := preload("res://core/run/mod_220/mod220_bench.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["buffs"])


static func _run(c: TestSupport.Content) -> RunState:
	var s := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [] as Array[StringName], null,
		[{"id": "war_pack", "origin": [0, 0], "rot": 0}])
	s.meta = MetaState.new()
	s.phase = RunState.Phase.ON_MAP
	return s


## 一件会参战、只占一格的武器 def
static func _weapon_ids(s: RunState) -> Array:
	var ids: Array = s.items.ids_where(func(d: ItemDef) -> bool:
		return d.combat != null and d.eat_steps == 0 and d.has_tag(&"weapon") and d.shape.cells.size() <= 2)
	ids.sort()
	return ids


static func _put(s: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id))
	for y in s.board.size.y:
		for x in s.board.size.x:
			if s.board.can_place_item(inst, Vector2i(x, y), 0) and s.board.place(inst, Vector2i(x, y), 0):
				return inst
	return null


static func _fighters(spec: CombatantSpec) -> Array:
	var out: Array = spec.active_items().map(func(ci: CompiledItem) -> int: return ci.source_uid)
	out.sort()
	return out


static func _rest(inst: ItemInstance) -> Dictionary:
	var d := inst.state.duplicate(true)
	d.erase(ItemInstance.BASIS_KEY)
	d.erase(ItemInstance.BENCHED_KEY)
	return d


static func _fight(a: CombatantSpec, b: CombatantSpec) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2201
	var r := BattleSim.run(a, b, rng)
	return [r.winner, r.duration, r.log.size()]


static func run_target_and_repeat(t: TestCase) -> void:
	t.begin("MOD-220 · 明确目标值：退出、重复点击、恢复参战；对照占格、重量、移动、耐久")
	var c := _content()
	var s := _run(c)
	var ids := _weapon_ids(s)
	t.check(ids.size() >= 2, "有两种单格武器可试（%d）" % ids.size())
	if ids.size() < 2:
		return
	var a := _put(s, ids[0])
	var b := _put(s, ids[1])
	t.check(a != null and b != null, "两把都放上了")
	var bench := M.of(s)
	var w0 := s.carry_weight()
	var cells0 := a.cells()
	var rest0 := _rest(a)
	t.check(_fighters(s.compile_player()).has(a.uid), "起初 A 参战")
	var r1 := bench.set_target(a.uid, false, a.def.id)
	t.eq([r1["ok"], r1["changed"], a.is_benched()], [true, true, true], "A 设成不参战")
	var r2 := bench.set_target(a.uid, false, a.def.id)
	t.eq([r2["ok"], r2["changed"], r2["why"], a.is_benched()], [true, false, "same", true], "重复点同一个值：不再翻")
	t.check(not _fighters(s.compile_player()).has(a.uid) and _fighters(s.compile_player()).has(b.uid), "真实编译：A 不进、B 照进")
	t.eq([s.carry_weight(), a.cells(), s.board.has_item(a.uid)], [w0, cells0, true], "占格、重量照旧")
	t.eq(_rest(a), rest0, "别的状态（耐久等）没动")
	var free := Vector2i(-1, -1)
	for y in s.board.size.y:
		for x in s.board.size.x:
			if free.x < 0 and s.board.can_place_item(a, Vector2i(x, y), 0) and Vector2i(x, y) != a.origin:
				free = Vector2i(x, y)
	t.check(free.x >= 0 and InventoryService.move(s.board, a.uid, s.board, free, 0) and s.board.get_item(a.uid).is_benched(), "不参战的件照样能挪，挪完标记还在")
	var r3 := bench.set_target(a.uid, true, a.def.id)
	t.eq([r3["changed"], a.is_benched(), a.state.has(ItemInstance.BENCHED_KEY)], [true, false, false], "恢复参战：键摘掉（同原版不写键）")
	var r4 := bench.set_target(a.uid, true)
	t.eq([r4["why"], r4["changed"]], ["same", false], "已参战再点参战：same")


static func run_same_name_and_refusals(t: TestCase) -> void:
	t.begin("MOD-220 · 换同名件、不该标的件、阶段外：拒收且不改原件")
	var c := _content()
	var s := _run(c)
	var ids := _weapon_ids(s)
	if ids.size() < 2:
		t.check(false, "缺武器")
		return
	var a := _put(s, ids[0])
	var bench := M.of(s)
	var old_uid := a.uid
	s.board.remove(a.uid)
	var a2 := _put(s, ids[0])
	t.check(a2 != null and a2.uid != old_uid, "换了一件同名的")
	t.eq(bench.set_target(old_uid, false, ids[0])["why"], "missing", "拿旧件 uid：missing")
	t.eq(bench.set_target(a2.uid, false, ids[1])["why"], "other_instance", "件名对不上：other_instance")
	t.check(not a2.is_benched(), "新件没被顺手标上")
	var bag: ItemInstance = null
	for it in s.board.items():
		if (it as ItemInstance).def.id == &"war_pack":
			bag = it
	t.eq(bench.set_target(bag.uid, false)["why"], "not_benchable", "包：not_benchable")
	t.check(not bag.is_benched(), "包没被标")
	bench.set_target(a2.uid, false)
	s.phase = RunState.Phase.EXTRACTED
	var r := bench.set_target(a2.uid, true)
	t.eq([r["ok"], r["why"], a2.is_benched()], [false, "phase", true], "离开地图阶段：拒收，已存的选择保留")


static func run_freeze_and_boundary(t: TestCase) -> void:
	t.begin("MOD-220 · 战前冻结：冻结后回调与改动退回；同种子战果；本场快照与下一次编译的边界")
	var c := _content()
	var s := _run(c)
	var ids := _weapon_ids(s)
	if ids.size() < 2:
		t.check(false, "缺武器")
		return
	var a := _put(s, ids[0])
	var b := _put(s, ids[1])
	var bench := M.of(s)
	bench.set_target(b.uid, false)
	var seen := bench.gen
	var fz := bench.freeze()
	var spec: CombatantSpec = fz["spec"]
	t.eq(fz["snap"]["fighters"], _fighters(s.compile_player()), "快照的参战名单 = 原版编译来源")
	t.check((fz["snap"]["fighters"] as Array).has(a.uid) and not (fz["snap"]["fighters"] as Array).has(b.uid), "A 参战、B 不参战")
	t.eq(bench.set_target(a.uid, false, &"", seen)["why"], "stale", "冻结前发起的回调：stale")
	t.eq(bench.set_target(a.uid, false)["why"], "frozen", "冻结期间改：frozen")
	t.check(not a.is_benched() and b.is_benched(), "两件都没变")
	var foe := _run(c).compile_player()
	var r1 := _fight(spec, foe)
	var kept: Array = (fz["snap"]["fighters"] as Array).duplicate()
	t.eq(_fight(s.compile_player(), foe), r1, "冻结期间再编译一次，同种子战果一样")
	bench.thaw()
	t.check(bench.boundary()["same"], "解冻：此刻与快照相同")
	bench.set_target(b.uid, true)
	bench.set_target(a.uid, false)
	var bd := bench.boundary()
	t.eq([bd["same"], bd["now"], bd["snap"]], [false, [a.uid], [b.uid]], "解冻后改动只记在下一次编译")
	t.eq(fz["snap"]["fighters"], kept, "已冻结的快照不跟着变")
	var nxt := _fighters(s.compile_player())
	t.check(nxt.has(b.uid) and not nxt.has(a.uid), "下一次编译用新的选择")
	t.eq(bench.set_target(a.uid, true, &"", seen)["why"], "stale", "更早的回调解冻后也退回")


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-220 · 两轮存读：标记跟件走，编译来源一样")
	var c := _content()
	var s := _run(c)
	var ids := _weapon_ids(s)
	if ids.size() < 2:
		t.check(false, "缺武器")
		return
	var a := _put(s, ids[0])
	var b := _put(s, ids[1])
	M.of(s).set_target(a.uid, false)
	var want := _fighters(s.compile_player())
	var cur := s
	for turn in 2:
		var d: Variant = JSON.parse_string(JSON.stringify(cur.to_dict()))
		cur = RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets)
		t.check(cur != null and cur.board.get_item(a.uid).is_benched() and not cur.board.get_item(b.uid).is_benched(), "第 %d 次读回：A 仍不参战，B 参战" % (turn + 1))
		t.eq(_fighters(cur.compile_player()), want, "第 %d 次读回：编译来源一样" % (turn + 1))


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-220 · 回执开关：关 / 坏值只去回执，标记一样")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: 1}]:
		var c := _content()
		var s := _run(c)
		var ids := _weapon_ids(s)
		var a := _put(s, ids[0])
		var bench := M.of(s)
		var r := bench.set_target(a.uid, false, &"", -1, cfg)
		var fz := bench.freeze(cfg)
		res.append([r["changed"], a.is_benched(), (r["receipt"] as Dictionary).size(), fz["snap"].has("receipt"), r["assist_why"]])
	t.eq([res[0][2] > 0, res[0][3]], [true, true], "开：有回执")
	t.eq([res[1][2], res[1][3], res[2][2], res[2][3], res[2][4]], [0, false, 0, false, "bad_value"], "关 / 坏值：没回执")
	t.eq([res[1][0], res[1][1], res[2][0], res[2][1]], [res[0][0], res[0][1], res[0][0], res[0][1]], "标记一样")
