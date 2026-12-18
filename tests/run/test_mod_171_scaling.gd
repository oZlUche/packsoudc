## MOD-171：普通敌人与首领的难度加成分离（真实 free_mode 开局 + 难度定义；原入口 = RunState.stamp_enemy_hp / NodeEvents 四个倍率 / EnemyKit.spec_of）。
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const C := preload("res://core/run/mod_171/mod171_config.gd")


static func _diff(hp: int = 50, st: int = 30, bhp: int = 40, bsp: int = 20) -> DifficultyDef:
	var d := DifficultyDef.new()
	d.id = &"mod171_probe"
	d.enemy_hp_percent = hp
	d.enemy_stamina_percent = st
	d.boss_hp_percent = bhp
	d.boss_speed_percent = bsp
	return d


static func _start(c: TestSupport.Content, d: DifficultyDef) -> RunState:
	return CS._start(c, null, d)


static func _first(s: RunState, type: StringName) -> MapNode:
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if NodeEvents.effective_type(n) == type and EnemyKit.has_enemy(n.content):
			return n
	return null


## 原开打入口停在战前准备：拿真正要打的那份内容
static func _real_input(s: RunState, n: MapNode) -> Dictionary:
	s.events.pause_before_battle = true
	s.events.pending_battle = {}
	var content := n.content.duplicate(true)
	s.events._battle_at(n, NodeEvents.effective_type(n), content, "node")
	var pb: Dictionary = s.events.pending_battle
	return (pb.get("content", {}) as Dictionary).duplicate(true)


static func run_effective(t: TestCase) -> void:
	t.begin("MOD-171 · 四项有效倍率与来源：难度档 / 带档案的章不吃 / 没难度 / 单关 / 坏值只停这一项")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c, _diff())
	var e := Mod171Scaling.effective(s, Mod171Config.parse({}))
	t.eq([e[C.HP]["value"], e[C.STAMINA]["value"], e[C.BOSS_HP]["value"]], [1.5, 1.3, 1.4], "生命 1.5、耐力 1.3、首领额外 1.4")
	t.check(is_equal_approx(float(e[C.BOSS_SPEED]["value"]), 1.25), "首领速度 1/(1-0.2) = 1.25")
	t.eq(String(e[C.HP]["source"]), Mod171Scaling.SRC_DIFFICULTY, "来源 difficulty")
	var off := Mod171Scaling.effective(s, Mod171Config.parse({C.BOSS_HP: false, C.STAMINA: "x"}))
	t.eq([String(off[C.BOSS_HP]["source"]), float(off[C.BOSS_HP]["value"])], [Mod171Scaling.SRC_OFF, 1.0], "首领额外单关 = 1")
	t.eq([String(off[C.STAMINA]["source"]), float(off[C.STAMINA]["value"])], [Mod171Scaling.SRC_INVALID, 1.0], "耐力坏值 = 1，标 invalid")
	t.eq(float(off[C.HP]["value"]), 1.5, "其他项保留")
	t.eq(Mod171Config.parse({C.STAMINA: "x"}).invalid, [C.STAMINA], "坏值只列这一项")
	var ch := c.chapter.duplicate() as ChapterDef
	ch.profile = &"mod171_profile"
	s.chapter = ch
	var pe := Mod171Scaling.effective(s, Mod171Config.parse({}))
	for k in C.KEYS:
		t.eq([String(pe[k]["source"]), float(pe[k]["value"])], [Mod171Scaling.SRC_PROFILE, 1.0], "%s：带档案的章不吃" % k)
	t.eq(float(pe[C.HP]["value"]), s.enemy_hp_mult(), "与原 enemy_hp_mult 一致（章节例外）")
	s.chapter = c.chapter
	s.difficulty = null
	t.eq(String(Mod171Scaling.effective(s, Mod171Config.parse({}))[C.HP]["source"]), Mod171Scaling.SRC_NONE, "没难度：none")
	s.dispose()


static func run_map_and_twice(t: TestCase) -> void:
	t.begin("MOD-171 · 图上已有敌人：普通 / 核心分别写最终值，= 原 stamp_enemy_hp；再 apply 一次不叠；敌人种类与强度不动")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c, _diff())
	var orig := {}
	for id in s.map.node_ids():
		orig[id] = s.map.get_node(id).content.duplicate(true)
	var m := Mod171Run.attach(s)
	var r := m.apply()
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	var same := 0
	for id in s.map.node_ids():
		if JSON.stringify(s.map.get_node(id).content) == JSON.stringify(orig[id]):
			same += 1
	t.eq(same, s.map.node_ids().size(), "全开 = 原开局写的一样（%d 点）" % same)
	var core := _first(s, &"core")
	t.not_null(core, "有核心点")
	if core != null:
		t.check(is_equal_approx(float(core.content[EnemyKit.HP_MULT]), 1.5 * 1.4), "核心生命 1.5×1.4")
		t.check(is_equal_approx(float(core.content[EnemyKit.SPEED_MULT]), 1.25), "核心速度 1.25")
	var bat := _first(s, &"battle")
	t.check(bat != null and is_equal_approx(float(bat.content[EnemyKit.HP_MULT]), 1.5) and not bat.content.has(EnemyKit.SPEED_MULT), "普通：生命 1.5、无速度")
	var snap := JSON.stringify(s.map.to_dict())
	m.apply()
	m.apply()
	t.eq(JSON.stringify(s.map.to_dict()), snap, "二次、三次标记不叠")
	s.stamp_enemy_hp()
	t.eq(JSON.stringify(s.map.to_dict()), snap, "原 stamp_enemy_hp 再写一次也不叠")
	s.dispose()


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-171 · 单关与组合关：关的项回中性（去键），其他项与章节例外不动；原写法遇 1 不写、旧值会留着（本层去键）；再开回来")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c, _diff())
	var m := Mod171Run.attach(s)
	m.apply()
	var core := _first(s, &"core")
	var bat := _first(s, &"battle")
	var probe := bat.content.duplicate(true)
	EnemyKit.stamp_hp(probe, 1.0)
	t.eq(float(probe[EnemyKit.HP_MULT]), 1.5, "原 stamp_hp(1) 不写：旧的 1.5 还在")
	m.set_config({C.BOSS_HP: false})
	t.check(is_equal_approx(float(core.content[EnemyKit.HP_MULT]), 1.5), "关首领额外：核心生命 = 普通 1.5")
	t.check(is_equal_approx(float(core.content[EnemyKit.SPEED_MULT]), 1.25), "首领速度不受影响")
	t.eq(float(bat.content[EnemyKit.HP_MULT]), 1.5, "普通不受影响")
	m.set_config({C.HP: false})
	t.check(not bat.content.has(EnemyKit.HP_MULT), "关普通生命：普通去键（中性）")
	t.check(is_equal_approx(float(core.content[EnemyKit.HP_MULT]), 1.4), "核心只剩首领额外 1.4")
	m.set_config({C.HP: false, C.STAMINA: false, C.BOSS_HP: false, C.BOSS_SPEED: false})
	for k in Mod171Scaling.KEYS_IN_CONTENT:
		t.check(not core.content.has(k) and not bat.content.has(k), "全关：%s 去键" % k)
	t.eq([s.events.enemy_hp_mult, s.events.enemy_stamina_mult, s.events.boss_hp_mult, s.events.boss_speed_mult], [1.0, 1.0, 1.0, 1.0], "开打与现造的输入同步回 1")
	m.set_config({})
	t.check(is_equal_approx(float(core.content[EnemyKit.HP_MULT]), 2.1) and is_equal_approx(float(bat.content[EnemyKit.HP_MULT]), 1.5), "再开回来")
	t.eq(s.difficulty.enemy_hp_percent, 50, "难度数据没改")
	s.dispose()


static func run_preview_vs_real(t: TestCase) -> void:
	t.begin("MOD-171 · 预览 = 真实出战输入（原 _battle_at 停在战前准备）：普通、核心，各种开关组合；敌人种类、强度、战斗奖励不受无关开关影响")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c, _diff())
	var m := Mod171Run.attach(s)
	var base := {}
	for cfg in [{}, {C.BOSS_HP: false}, {C.HP: false, C.BOSS_SPEED: false}, {C.STAMINA: false}]:
		m.set_config(cfg)
		for type in [&"battle", &"core"]:
			var n := _first(s, type)
			var lk := Mod171Scaling.look(s, m.cfg, n.content, type)
			var real := _real_input(s, n)
			t.eq(JSON.stringify(Mod171Scaling.stats_of(s, real)), JSON.stringify(lk["stats"]), "%s %s：预览读数 = 真实出战" % [str(cfg), type])
			t.eq(JSON.stringify(Mod171Scaling._read(real)), JSON.stringify(lk["mults"]), "%s %s：倍率一致" % [str(cfg), type])
			var key := String(type)
			var who := [String(real.get("enemy", "")), real.get("strength", null), s.events.economy.battle_reward(int(real.get("strength", 0)), 0.0, s.events.difficulty) if s.events.economy != null else 0]
			if not base.has(key):
				base[key] = who
			t.eq(who, base[key], "%s %s：种类、强度、奖励不变" % [str(cfg), type])
	m.set_config({})
	var on_hp := float(Mod171Scaling.stats_of(s, _real_input(s, _first(s, &"battle")))["spec_max_hp"])
	m.set_config({C.HP: false})
	var off_hp := float(Mod171Scaling.stats_of(s, _real_input(s, _first(s, &"battle")))["spec_max_hp"])
	t.check(absf(on_hp - off_hp * 1.5) <= 1.0, "生命：开 = 关 × 1.5（%.1f / %.1f）" % [on_hp, off_hp])
	s.dispose()


static func run_temporary(t: TestCase) -> void:
	t.begin("MOD-171 · 临时遭遇（原 _enemy_for 现造）：按同一组输入写；关普通生命 = 不写；原值为一的难度一个键也不写")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c, _diff())
	var m := Mod171Run.attach(s)
	m.apply()
	var n := _first(s, &"battle")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var a := s.events._enemy_for(n, &"battle", rng)
	t.eq([float(a.get(EnemyKit.HP_MULT, 1.0)), float(a.get(EnemyKit.STAMINA_MULT, 1.0))], [1.5, 1.3], "全开：现造的也 1.5 / 1.3")
	m.set_config({C.HP: false})
	rng.seed = 7
	var b := s.events._enemy_for(n, &"battle", rng)
	t.check(not b.has(EnemyKit.HP_MULT) and is_equal_approx(float(b[EnemyKit.STAMINA_MULT]), 1.3), "关普通生命：现造的不写生命、耐力照写")
	t.eq(String(b.get("enemy", "")), String(a.get("enemy", "")), "同种子同一种敌人")
	s.dispose()
	var one := _start(c, _diff(0, 0, 0, 0))
	var m1 := Mod171Run.attach(one)
	var r := m1.apply()
	var keys := 0
	for row in r["rows"]:
		keys += (row["after"] as Dictionary).values().filter(func(v): return not is_equal_approx(float(v), 1.0)).size()
	t.eq(keys, 0, "原值为一：一个倍率都不写")
	one.dispose()


static func run_save_load(t: TestCase) -> void:
	t.begin("MOD-171 · 存读：图上写的最终值随档；原续玩（GameFlow 只重设普通生命与耐力）后首领两项输入是 1，核心开打会把 2.1 改写成 1.5 —— resume 一次重新对齐；不叠")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c, _diff())
	var m := Mod171Run.attach(s, {C.STAMINA: false})
	m.apply()
	var snap := JSON.stringify(s.map.to_dict())
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var back := RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "读回")
	if back == null:
		return
	t.eq(JSON.stringify(back.map.to_dict()), snap, "图上倍率随档")
	# 原 GameFlow 续玩：找回难度定义后只重设这两项（game_flow.gd 续玩段）
	back.difficulty = _diff()
	back.events.enemy_hp_mult = back.enemy_hp_mult()
	back.events.enemy_stamina_mult = back.enemy_stamina_mult()
	var drift := [back.events.enemy_hp_mult, back.events.enemy_stamina_mult, back.events.boss_hp_mult, back.events.boss_speed_mult]
	t.eq(drift, [1.5, 1.3, 1.0, 1.0], "原续玩后的输入：耐力回到难度值（开关没跟上）、首领两项是 1")
	var core := _first(back, &"core")
	var raw := _real_input(back, core)
	t.check(is_equal_approx(float(raw.get(EnemyKit.HP_MULT, 1.0)), 1.5), "原续玩后核心开打：生命倍率被改写成 %.2f（应 2.1）" % float(raw.get(EnemyKit.HP_MULT, 1.0)))
	var m2 := Mod171Run.attach(back, m.cfg.on)
	m2.resume(back)
	t.eq([back.events.enemy_hp_mult, back.events.enemy_stamina_mult, back.events.boss_hp_mult], [1.5, 1.0, 1.4], "resume 后输入 = 开关")
	t.check(is_equal_approx(back.events.boss_speed_mult, 1.25), "首领速度输入回来")
	var fixed := _real_input(back, core)
	t.check(is_equal_approx(float(fixed.get(EnemyKit.HP_MULT, 1.0)), 2.1) and not fixed.has(EnemyKit.STAMINA_MULT), "resume 后核心开打：生命 2.1、耐力关着不写")
	t.eq(JSON.stringify(back.map.to_dict()), snap, "resume 不叠")
	s.dispose()
	back.dispose()
