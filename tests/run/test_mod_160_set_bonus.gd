extends RefCounted
## MOD-160：套装计件与战斗效果分离。真实一局 + 测试套装（两件档伤害 +50%），
## 差一件、刚凑齐、卸下、同名两件、无追踪器、重复编译、试算与真打同资格、读档重开。

const W := preload("res://tests/run/test_mod_10_wiring.gd")
const A2 := preload("res://tests/run/test_mod_08_items_a2.gd")
const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")
const M := preload("res://core/run/mod_160/mod160_sets.gd")
const R := preload("res://core/run/mod_160/mod160_run.gd")


static func _content() -> TestSupport.Content:
	var c := TestSupport.load_content("free_mode")
	for id in ["mod160_a", "mod160_b"]:
		if c.items.get_def(StringName(id)) == null:
			c.items.register(A2._set_item(id))
	return c


static func _run(c: TestSupport.Content, switches: Dictionary = {}) -> RunState:
	ItemInstance.reset_uid_counter()
	for seed_ in range(5, 45):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, A2._sets(), [&"bag_leather", &"bag_leather"] as Array[StringName], {},
			[] as Array[StringName], null, [], null, {}, &"", {RunState.SWITCH_INPUT: switches})
		if s != null:
			return s
	return null


static func _put(s: RunState, id: String) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(StringName(id)))
	inst.uid = 960 + s.board.items().size()
	return inst if s.board.try_add(inst) else null


static func _row(f: Dictionary, sid: String) -> Dictionary:
	for r in f["sets"]:
		if r["id"] == sid:
			return r
	return {}


static func _d(res: Dictionary) -> Array:
	return A2._digest(res["spec"])


static func run_split(t: TestCase) -> void:
	t.begin("MOD-160 · 差一件、刚凑齐、卸下：计件照算，套装效果只在编译时按开关给")
	var c := _content()
	var s := _run(c)
	t.not_null(s, "开局")
	if s == null:
		return
	var a := _put(s, "mod160_a")
	t.not_null(a, "放下第一件")
	if a == null:
		s.dispose()
		return
	var f1 := M.facts(s)
	var r1 := _row(f1, "mod08_set")
	t.eq(int(r1.get("count", -1)), 1, "差一件：计 1")
	t.eq(int(r1.get("next", -1)), 2, "差一件：下一档 2")
	t.check(not bool(r1.get("active", true)), "差一件：未激活")
	t.eq(_d(M.compile(s, true)), _d(M.compile(s, false)), "差一件：开关编译一样")
	var b := _put(s, "mod160_b")
	t.not_null(b, "放下第二件")
	if b == null:
		s.dispose()
		return
	var on := M.compile(s, true)
	var off := M.compile(s, false)
	t.eq(A2._dmg(on["spec"], a.uid), 150000, "刚凑齐：开 = 10×1.5")
	t.eq(A2._dmg(off["spec"], a.uid), 100000, "刚凑齐：关 = 原伤害")
	t.eq(A2._dmg(off["spec"], b.uid), 100000, "第二件也回原伤害")
	t.check(on["sets_on"] and not off["sets_on"], "回报的开关")
	var r2 := _row(M.facts(s), "mod08_set")
	t.eq(int(r2.get("count", -1)), 2, "刚凑齐：计 2")
	t.check(bool(r2.get("active", false)), "关时照样记激活")
	t.eq((r2.get("tiers", []) as Array).size(), 1, "激活一档")
	t.eq(M.contribution(s)["mods"].size(), 1, "开：贡献一条修饰")
	s.mod08 = K.snapshot({K.SETS: false})
	t.eq(M.contribution(s)["mods"].size(), 0, "关：贡献为空")
	t.eq(_row(M.facts(s), "mod08_set"), r2, "关：计件事实不变")
	t.eq(s.compile_player(true), null, "宿主关：原编译走空数组分支报错（已报检验）")
	s.mod08 = K.snapshot()
	t.eq(A2._digest(s.compile_player(true)), _d(on), "宿主开 = 本卡开")
	s.board.remove(b.uid)
	var r3 := _row(M.facts(s), "mod08_set")
	t.eq(int(r3.get("count", -1)), 1, "卸下：回到 1")
	t.check(not bool(r3.get("active", true)), "卸下：失活")
	t.eq(_d(M.compile(s, true)), _d(M.compile(s, false)), "卸下：开关编译一样")
	t.eq(A2._dmg(M.compile(s, true)["spec"], a.uid), 100000, "卸下：没有套装加成")
	s.dispose()


static func run_keep_others(t: TestCase) -> void:
	t.begin("MOD-160 · 关套装只去套装那份：普通增益、负重、词条与阶段键照旧；词条关不顶替套装")
	var c := _content()
	var s := _run(c)
	if s == null:
		t.check(false, "开局")
		return
	var a := _put(s, "mod160_a")
	var b := _put(s, "mod160_b")
	t.check(a != null and b != null, "两件齐")
	if a == null or b == null:
		s.dispose()
		return
	var off := M.compile(s, false)
	var kept := s.tracker
	var bare := SetTracker.create(A2._sets())
	bare.bind(GridInventory.new(Vector2i(1, 1), 1, true))
	s.tracker = bare
	var empty := A2._digest(s.compile_player(true))
	s.tracker = kept
	t.eq(_d(off), empty, "关套装 = 换一个不计件的追踪器（其余修饰一样）")
	s.mod08 = K.snapshot({K.AFFIX_EFFECTS: false})
	var aff_off := M.compile(s)
	t.eq(A2._dmg(aff_off["spec"], a.uid), 150000, "词条效果关：套装照给")
	t.check(not s.item_on(K.AFFIX_EFFECTS), "编完词条键仍是关")
	var both := M.compile(s, false)
	t.eq(A2._dmg(both["spec"], a.uid), 100000, "两键都关：套装不给")
	var snap := M.with_sets(s.mod08, false)
	for k in K.keys():
		if k != K.SETS:
			t.eq(snap["keys"][k], s.mod08["keys"][k], "只盖套装键：" + k)
	t.eq(String(snap["keys"][K.SETS]["why"]), K.WHY_OFF, "盖的键记 off")
	s.mod08 = K.snapshot()
	s.dispose()


static func run_clean(t: TestCase) -> void:
	t.begin("MOD-160 · 重复编译不改追踪器，试算与真打同资格")
	var c := _content()
	var s := _run(c)
	if s == null:
		t.check(false, "开局")
		return
	_put(s, "mod160_a")
	_put(s, "mod160_b")
	var p0 := M.tracker_print(s)
	t.eq(p0.size(), 1, "一档指纹")
	var first := _d(M.compile(s))
	for i in 4:
		var res := M.compile(s, i % 2 == 0)
		t.check(res["clean"], "第 %d 次：指纹前后一致" % i)
	t.eq(M.tracker_print(s), p0, "四次后指纹不变")
	t.eq(_d(M.compile(s)), first, "四次后编译一样")
	var tier: SetTier = s.tracker.active_tiers(&"mod08_set")[0]
	t.eq(tier.mods.size(), 1, "档位修饰仍是 1 条")
	t.eq(tier.rules.size(), 0, "档位规则仍是 0 条")
	var c1 := M.contribution(s)
	(c1["mods"] as Array).append(StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, 50.0))
	t.eq(tier.mods.size(), 1, "改贡献数组不碰档位")
	var pre := M.compile(s, null, true)
	var real := M.compile(s, null, false)
	t.eq(pre["stamp"], real["stamp"], "试算与真打同资格戳")
	t.eq(_d(pre), _d(real), "试算与真打编译一样")
	var dump: Dictionary = R.dump(s)[R.KEY]
	t.eq(dump["stamp"], pre["stamp"], "导出的资格戳一致")
	s.dispose()


static func run_same_and_none(t: TestCase) -> void:
	t.begin("MOD-160 · 同名两件只算一件；无追踪器时计件为空、编译照常")
	var c := _content()
	var s := _run(c)
	if s == null:
		t.check(false, "开局")
		return
	var a := _put(s, "mod160_a")
	_put(s, "mod160_a")
	var r := _row(M.facts(s), "mod08_set")
	t.eq(int(r.get("count", -1)), 1, "同名两件：计 1")
	t.check(not bool(r.get("active", true)), "同名两件：未激活")
	t.eq(A2._dmg(M.compile(s, true)["spec"], a.uid), 100000, "同名两件：没有套装加成")
	var kept := s.tracker
	s.tracker = null
	var f := M.facts(s)
	t.check(not f["tracker"], "无追踪器")
	t.eq(String(f["why"]), M.WHY_NO_TRACKER, "原因 no_tracker")
	t.eq((f["sets"] as Array).size(), 0, "无计件")
	t.eq(M.contribution(s)["mods"].size(), 0, "无贡献")
	var res := M.compile(s, true)
	t.not_null(res["spec"], "无追踪器也能编")
	t.check(res["clean"], "无追踪器：指纹空且一致")
	s.tracker = kept
	t.eq(M.facts(null)["why"], M.WHY_NO_RUN, "无一局")
	t.eq(M.compile(null)["spec"], null, "无一局不编")
	s.dispose()


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-160 · 读档重开：计件、资格戳、编译与本趟开关原样")
	var c := _content()
	for sw in [{}, {K.SETS: false}]:
		var s := _run(c, sw)
		if s == null:
			t.check(false, "开局")
			return
		_put(s, "mod160_a")
		_put(s, "mod160_b")
		var want_on: bool = (sw as Dictionary).is_empty()
		t.eq(M.on(s), want_on, "开局开关 %s" % str(want_on))
		var f0 := M.facts(s)
		var st := M.stamp(s)
		var d0 := _d(M.compile(s))
		var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
		s.dispose()
		var back := RunState.from_dict(d, c.chapter, c.items, c.enemies, A2._sets())
		t.not_null(back, "读得回")
		if back == null:
			return
		t.eq(M.on(back), want_on, "读回开关")
		t.eq(M.facts(back), f0, "读回计件")
		t.eq(M.stamp(back), st, "读回资格戳")
		t.eq(_d(M.compile(back)), d0, "读回编译")
		if not want_on:
			t.eq(M.why_off(back), K.WHY_OFF, "读回原因 off")
			var forced := M.compile(back, true)
			t.check(forced["sets_on"], "单次盖开")
			t.check(not M.on(back), "盖完恢复本趟关")
		back.dispose()
