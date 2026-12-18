extends RefCounted
## MOD-256：同刻倒下与胜负依据。实战一方存活；衰竭一刻同时压死双方，对照前生命不同、同血不同伤害、完全相同；
## 安全上限平局；缺前生命只列已知结论；两轮存读回读一致；读取不跑模拟、不改结果。

const K := preload("res://core/run/mod_256/mod256_keys.gd")
const M := preload("res://core/run/mod_256/mod256_basis.gd")
const ONE := 10000


static func _spec(defs: Array, hp: float) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	for d in defs:
		var inst := ItemInstance.create(d)
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
	return BattleCompiler.compile(g, CompileInput.of(CombatantBaseline.with_hp(hp)))


## 双方空手：[param hp_a] / [param hp_b] 是生命上限，[param hits] = [[打人的一方, 点数], …] 开战前的真实伤害；
## 衰竭第 [param decay_at] 秒一次掉 1000 上限，同一刻压死双方（decay_at 很大 = 不衰竭）
static func _fight(hp_a: float, hp_b: float, hits: Array, decay_at: float = 1.0, limit: float = 30.0) -> BattleResult:
	var a := CombatantRuntime.from_spec(_spec([], hp_a), 0)
	var b := CombatantRuntime.from_spec(_spec([], hp_b), 1)
	var ctx := BattleContext.create(a, b, RandomNumberGenerator.new())
	var o := OvertimeRules.new()
	o.starts_at_sec = 500.0
	o.decay_starts_at_sec = decay_at
	o.decay_amount = 1000.0
	ctx.overtime = o
	for h in hits:
		var src := int(h[0])
		var p := DamagePacket.create(DamageTypes.PHYSICAL, int(h[1]) * ONE, ctx.sides[1 - src], src, 0, DamagePacket.Route.ATTACK)
		p.pure = true
		DamageResolver.resolve(ctx, p)
	return BattleSim.run_context(ctx, limit)


static func _pick(r: Dictionary) -> Array:
	return [r["basis"], r["derived"], r["agrees"], r["dead"]]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-256 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve(null) == {"on": true, "why": "default"}, "没有开关表 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: 1}) == {"on": false, "why": "bad_value"}, "数字：只停这一项")
	t.check(K.resolve({K.KEY: "true"}) == {"on": false, "why": "bad_value"}, "字符串：只停这一项")


static func run_survivor(t: TestCase) -> void:
	t.begin("MOD-256 · 实战：小刀打空手，一方存活")
	var db := TestSupport.load_content("free_mode", ["buffs"]).items
	var rng := RandomNumberGenerator.new()
	rng.seed = 2561
	var r := BattleSim.run(_spec([db.get_def(&"knife")], 300.0), _spec([], 60.0), rng, 120.0)
	var before := BattleSim.started
	var dump := JSON.stringify(r.to_dict())
	var m := M.read(r)
	t.check(BattleSim.started == before, "读取不跑模拟")
	t.check(JSON.stringify(r.to_dict()) == dump, "读取不改结果")
	t.check(r.winner == 0, "原版：0 号胜")
	t.check(_pick(m) == ["survivor", 0, true, [false, true]], "依据 = 一方存活（%s）" % [_pick(m)])
	t.check(m["known"] == ["survivor"], "已知结论只有存活")
	var off := M.read(r, {K.KEY: false})
	t.check(off == {"on": false, "why": "set", "winner": 0}, "关掉：只回记录的胜负")
	var bad := M.read(r, {K.KEY: "x"})
	t.check(bad["on"] == false and bad["why"] == "bad_value" and bad["winner"] == 0 and not bad.has("basis"), "坏值：停明细、胜负照记录")


static func run_simultaneous(t: TestCase) -> void:
	t.begin("MOD-256 · 衰竭同刻压死双方：前生命、伤害、玩家优先三级逐一起作用")
	var cases := [
		# [说明, 上限 A, 上限 B, 开战伤害, 期望依据, 期望胜方, 期望前生命]
		["前生命不同：A 先打 B 50", 100.0, 100.0, [[0, 50]], "pre_hp", 0, [100, 50]],
		["前生命不同：B 先打 A 30", 100.0, 100.0, [[1, 30]], "pre_hp", 1, [70, 100]],
		["同血不同伤害：A 打 B 10", 110.0, 120.0, [[0, 10]], "dealt", 0, [110, 110]],
		["同血不同伤害：B 打 A 10", 120.0, 110.0, [[1, 10]], "dealt", 1, [110, 110]],
		["完全相同：都没出手", 100.0, 100.0, [], "player_tie", 0, [100, 100]],
		["同血同伤害：互打 20", 100.0, 100.0, [[0, 20], [1, 20]], "player_tie", 0, [80, 80]],
	]
	for c in cases:
		var r := _fight(c[1], c[2], c[3])
		var m := M.read(r)
		var pre: Array = [floori(float(m["pre_hp"][0]) / ONE), floori(float(m["pre_hp"][1]) / ONE)]
		t.check(m["dead"] == [true, true] and m["last_time"] == ONE, "%s：同一刻（1 秒）双双倒下" % c[0])
		t.check(r.winner == c[5], "%s：原版判 %d 胜（实际 %d）" % [c[0], c[5], r.winner])
		t.check(m["basis"] == c[4] and m["derived"] == c[5] and m["agrees"] == true, "%s：依据 %s（%s）" % [c[0], c[4], [m["basis"], m["derived"]]])
		t.check(pre == c[6] and m["pre_src"] == ["event", "event"], "%s：前生命 %s（%s）" % [c[0], c[6], pre])
	var dd := M.read(_fight(110.0, 120.0, [[0, 10]]))
	t.check(dd["dealt"] == [10 * ONE, 0], "伤害照原版 damage_dealt 记（A 10 点）")


static func run_limit(t: TestCase) -> void:
	t.begin("MOD-256 · 安全上限：双方都活着，平局")
	var r := _fight(100.0, 100.0, [[0, 5]], 900.0, 5.0)
	var m := M.read(r)
	t.check(r.winner == -1, "原版判平局")
	t.check(_pick(m) == ["limit", -1, true, [false, false]], "依据 = 安全上限（%s）" % [_pick(m)])
	t.check(m["known"] == ["both_alive"], "已知结论：双方存活")


static func run_missing(t: TestCase) -> void:
	t.begin("MOD-256 · 旧战报缺前生命：只列已知结论，不重判，不改战报")
	var r := _fight(100.0, 100.0, [[1, 30]])
	var old := BattleResult.from_dict(r.to_dict())
	var keep: Array[BattleEvent] = []
	for e in old.log:
		if not (e.name == BattleEvent.RESOURCE_CHANGED and String(e.payload.get("key", "")) == "hp"):
			keep.append(e)
	old.log = keep
	old.initial = {}
	var dump := JSON.stringify(old.to_dict())
	var before := BattleSim.started
	var m := M.read(old)
	t.check(BattleSim.started == before and JSON.stringify(old.to_dict()) == dump, "不跑模拟、不改战报")
	t.check(m["basis"] == "unknown" and m["derived"] == null and m["agrees"] == null, "依据未知，不给推断")
	t.check(m["winner"] == 1, "胜负照记录（1 号）")
	t.check(m["known"] == ["both_dead", "pre_hp_unknown", "dealt_more_1"], "已知：双双倒下、前生命缺、1 号伤害多（%s）" % [m["known"]])
	t.check(m["pre_src"] == ["none", "none"], "前生命来源：无")
	var bare := BattleResult.new()
	bare.winner = 0
	var b := M.read(bare)
	t.check(b["basis"] == "unknown" and b["known"] == ["alive_unknown"] and b["winner"] == 0, "空战报：存活都未知，胜负照记录")
	var only_init := BattleResult.from_dict(r.to_dict())
	only_init.log = keep.duplicate()
	var mi := M.read(only_init)
	t.check(mi["pre_src"] == ["none", "initial"] and mi["basis"] == "unknown" and mi["agrees"] == null, "留开战快照、删生命变动：挨过打的 0 号前生命仍未知，不拿快照硬比（%s）" % [[mi["pre_src"], mi["basis"]]])
	t.check(only_init.winner == 1 and mi["winner"] == 1, "胜负照记录")


static func run_roundtrip(t: TestCase) -> void:
	t.begin("MOD-256 · 两轮存读：回读的依据与原件一致")
	for hits in [[[0, 50]], [[0, 10]], []]:
		var hp_b := 120.0 if hits == [[0, 10]] else 100.0
		var hp_a := 110.0 if hits == [[0, 10]] else 100.0
		var r := _fight(hp_a, hp_b, hits)
		var m0 := M.read(r)
		var cur := r
		for i in 2:
			cur = BattleResult.from_dict(JSON.parse_string(JSON.stringify(cur.to_dict())))
		var m2 := M.read(cur)
		t.check([m2["basis"], m2["derived"], m2["agrees"], m2["pre_hp"], m2["dealt"], m2["dead"]] == [m0["basis"], m0["derived"], m0["agrees"], m0["pre_hp"], m0["dealt"], m0["dead"]], "%s：两轮存读后一致（%s）" % [hits, m2["basis"]])
		t.check(int(cur.winner) == r.winner, "%s：胜负照存" % [hits])
