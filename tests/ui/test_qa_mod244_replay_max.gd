## QA-Entrust-Coverage MOD-244 P2：生命上限单独降低（当前值没变）时，回放面板同一刻刷新上限。
## 上限单变只记一条仅回放用的 resource_max（规则不听，不多发 resource_changed）；
## 播放、暂停、跳转、回跳、BattleResult 存读一致；阈值反击、受击、实伤、胜负与修前基线一致。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const HP := BattleStats.RES_HP


static func _hp(v: BattleView) -> Array:
	return v.panel(0)._resources.get("hp", [])


static func run_pool_signals(t: TestCase) -> void:
	t.begin("mod244_pool_signals")
	var pool := ResourcePool.new()
	pool.define(HP, 1200000)
	pool.change(HP, -400000, BattleEvent.REASON_DAMAGE)
	var changes := []
	var maxes := []
	pool.changed.connect(func(k, d, r) -> void: changes.append([k, d, r]))
	pool.max_changed.connect(func(k) -> void: maxes.append(k))
	pool.set_max(HP, 1050000)     # 80/120 → 80/105：当前值没变
	t.eq(changes.size(), 0, "上限单降不发 changed")
	t.eq(maxes, [HP], "上限单降发一次 max_changed")
	t.eq([pool.current(HP), pool.maximum(HP)], [800000, 1050000], "80/105")
	pool.set_max(HP, 1050000)
	t.eq(maxes.size(), 1, "上限不变不发")
	pool.set_max(HP, 750000)     # 压到 75/75：当前值变了，照旧走 changed
	t.eq(changes, [[HP, -50000, BattleEvent.REASON_MAX_CHANGED]], "截断走 changed")
	t.eq(maxes.size(), 1, "截断不另发 max_changed")
	pool.set_max(HP, 900000)     # 上限加：当前值同量加，走 changed
	t.eq(changes.size(), 2, "上限加走 changed")
	t.eq(maxes.size(), 1, "上限加不发 max_changed")
	t.eq([pool.current(HP), pool.maximum(HP)], [900000, 900000], "90/90")


## 检验线构造：1 秒 +50 上限，2 秒 -30 上限并扣 40 血（80/120），3 秒上限 -10 + 衰竭一层（80/105），4 秒压到 75/75，5 秒 +15，6 秒扣 1
static func _constructed() -> BattleResult:
	var ctx: BattleContext = H._battle(H._spec(100.0, []), H._spec(100.0, []), 7)
	var rt: CombatantRuntime = ctx.sides[0]
	var replay := BattleResult.new()
	replay.initial = ctx.snapshot()
	for i in range(1, 7):
		ctx.now = i * 10000
		rt.add_max(HP, [50, -30, -10, -30, 15, 0][i - 1] * 10000)
		if i == 2:
			rt.resources.change(HP, -400000, BattleEvent.REASON_DAMAGE)
		if i == 3:
			rt.apply_buff(OvertimeRules.or_default(null).decay_buff(), 1, ctx.now)
			rt.stat(BattleStats.MAX_HP)
		if i == 6:
			rt.resources.change(HP, -10000, BattleEvent.REASON_DAMAGE)
	replay.log = ctx.log
	replay.duration = 60000
	replay.final = ctx.snapshot()
	return replay


static func frame_constructed_replay(t: TestCase, root: Node) -> void:
	t.begin("mod244_constructed_replay")
	var b := _constructed()
	var at3 := []
	var zero := 0
	for e in b.log:
		if e.side == 0 and e.time == 30000 and (e.name == BattleEvent.RESOURCE_MAX or e.name == BattleEvent.RESOURCE_CHANGED):
			at3.append([String(e.name), e.get_int(&"current"), e.get_int(&"max")])
		if e.name == BattleEvent.RESOURCE_CHANGED and e.get_int(&"delta") == 0:
			zero += 1
	t.check(at3.has(["resource_max", 800000, 1050000]), "3 秒记一条 resource_max 80/105")
	t.check(not at3.any(func(r) -> bool: return r[0] == "resource_changed"), "3 秒不多发 resource_changed")
	t.eq(zero, 0, "没有零变化的 resource_changed")
	var v := BattleView.new()
	root.add_child(v)
	v.play(b)
	v.set_speed(1.0)
	var seen := {}
	for j in 60:
		v._process(0.1)
		seen[j + 1] = _hp(v).duplicate()
	t.eq(seen[25], [80, 120], "播放 2.5 秒 80/120")
	t.eq(seen[31], [80, 105], "播放 3.1 秒 80/105")
	t.eq(seen[41], [75, 75], "播放 4.1 秒 75/75")
	t.eq(seen[51], [90, 90], "播放 5.1 秒 90/90")
	v.seek(3.1)
	v.toggle_play()
	v._process(0.3)
	t.eq(_hp(v), [80, 105], "暂停中 80/105")
	v.toggle_play()
	for pt in [[2.1, [80, 120]], [3.1, [80, 105]], [4.1, [75, 75]], [5.1, [90, 90]], [2.1, [80, 120]], [3.1, [80, 105]]]:
		v.seek(pt[0])
		t.eq(_hp(v), pt[1], "跳转 %.1f 秒" % pt[0])
	for pass_no in 2:
		var back := BattleResult.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), b.buffs)
		v.play(back)
		v.seek(3.1)
		t.eq(_hp(v), [80, 105], "存读 %d 后跳到 3.1 秒 80/105" % pass_no)
		v.seek(2.1)
		t.eq(_hp(v), [80, 120], "存读 %d 后回跳 2.1 秒 80/120" % pass_no)
		b = back
	v.free()


## 检验线阈值反击场景（双方 100 血，每 11 秒打 6，生命 ≤90% 反击 1）：修前基线受击 [7, 6]、实伤 [676000, 116000]、77 秒 1 方胜
static func frame_threshold_unchanged(t: TestCase, root: Node) -> void:
	t.begin("mod244_threshold_unchanged")
	for traced in [false, true]:
		var below := OnResourceBelow.new()
		below.percent = 90
		var a: CombatantSpec = H._spec(100.0, [H._compiled(1, "threshold", {}, [H._rule(below, Always.new(), [H._damage(1.0)])])])
		var b: CombatantSpec = H._spec(100.0, [H._compiled(2, "attack", {}, [H._rule(OnSchedule.new(), H._cooldown(11.0), [H._damage(6.0)])])])
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var trace: BattleTrace = BattleTrace.new() if traced else null
		var result := BattleSim.run(a, b, rng, 150.0, null, trace)
		var hits := [0, 0]
		var lost := [0, 0]
		var fired := 0
		for e in result.log:
			if e.name == BattleEvent.DAMAGE:
				hits[e.side] += 1
				lost[e.side] += e.get_int(&"amount")
			if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
				fired += 1
		var tag := "trace=%s" % traced
		t.eq(hits, [7, 6], tag + " 受击次数同修前")
		t.eq(lost, [676000, 116000], tag + " 实伤同修前")
		t.eq(result.winner, 1, tag + " 胜方同修前")
		t.eq(result.duration_sec(), 77.0, tag + " 时长同修前")
		t.eq(fired, 6, tag + " 阈值反击 6 次同修前")
		if traced:
			var v := BattleView.new()
			root.add_child(v)
			v.play(result)
			# 衰竭每秒降 5 上限、当前 58 不变：64 秒起 58/75，65 秒起 58/70（修前一直停在 58/100）
			v.seek(64.5)
			t.eq(_hp(v), [58, 75], "64.5 秒面板 58/75")
			v.seek(65.5)
			t.eq(_hp(v), [58, 70], "65.5 秒面板 58/70")
			v.seek(62.5)
			t.eq(_hp(v), [58, 85], "回跳 62.5 秒 58/85")
			v.seek(66.5)
			t.eq(_hp(v), [42, 65], "66.5 秒受击后 42/65")
			v.free()
