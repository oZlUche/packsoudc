## MAP04-C 沉根矿井两名首领：菌床母体（蓄力复苏可打断，最多回两次）、秤砣巨像（开战按超重档加护甲）。
## 战斗规则用手搭的对手验时间线；首领数据、二选一、迹象、战前敌情、读档、首杀从正式开局验
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Mine := preload("res://tests/map/test_map04_sunken_mine.gd")
const U := StatMath.ONE
const SLOT := "map04_c"


## 每秒打一下、每下 [param dmg] 的对手，打一个 1000 血、带复苏的母体
static func _mother_fight(dmg: float, secs: float = 40.0) -> BattleResult:
	var weapon := H._compiled(7, "weapon", {}, [H._rule(OnSchedule.new(), H._cooldown(1), [H._damage(dmg)])])
	var boss := H._spec(1000, [])
	boss.mother_revive = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return BattleSim.run(H._spec(100000, [weapon]), boss, rng, secs)


static func _rows(result: BattleResult, effect: StringName) -> Array:
	var out := []
	for e: BattleEvent in result.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == effect:
			out.append(e)
	return out


static func run_mother_rule(t: TestCase) -> void:
	t.begin("MAP04-C 母体复苏：8 秒起蓄力 2 秒；蓄力时掉血不到 6% 回 7%，最多两次；掉够 6% 就打断、不算次数")
	var soft := _mother_fight(10.0)     # 蓄力两秒只挨两三下：30 < 60，没打断
	var rows := _rows(soft, MotherRevive.EFFECT)
	var phases: Array = rows.map(func(e: BattleEvent) -> String: return String(e.get_name(&"phase")))
	t.eq(phases, ["charge", "healed", "charge", "healed"], "两次蓄力都回血，之后不再复苏")
	t.eq(rows.map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time)), [8.0, 10.0, 16.0, 18.0], "第 8、16 秒蓄力，第 10、18 秒回血")
	for e: BattleEvent in rows:
		if e.get_name(&"phase") == &"healed":
			t.eq(StatMath.to_float(e.get_int(&"amount")), 70.0, "回最大生命的 7%")
			t.check(e.get_int(&"lost") < e.get_int(&"threshold"), "蓄力时掉血没到打断线")
	var hard := _mother_fight(40.0)     # 两秒挨三下 120 ≥ 60：每次都打断，一直到打死
	var hrows := _rows(hard, MotherRevive.EFFECT)
	var broken := hrows.filter(func(e: BattleEvent) -> bool: return e.get_name(&"phase") == &"broken")
	t.check(broken.size() >= 2, "连续打断 %d 次（打断不算次数，下一个 8 秒照样蓄力）" % broken.size())
	t.eq(hrows.filter(func(e: BattleEvent) -> bool: return e.get_name(&"phase") == &"healed").size(), 0, "一直打断就一次没回")
	# 战记写明
	var text := MotherRevive.message(rows[1]) if rows.size() > 1 else ""
	t.check(text.contains("没打断") and text.contains("70"), "战记：没打断，回了多少（%s）" % text)
	text = MotherRevive.message(broken[0]) if not broken.is_empty() else ""
	t.check(text.contains("打断"), "战记：打断（%s）" % text)


static func _colossus(load_level: int) -> CombatantSpec:
	var boss := H._spec(1000, [])
	boss.colossus = true
	boss.baseline = StatSet.new()
	ColossusWeigh.weigh(boss, load_level)
	return boss


static func run_colossus_rule(t: TestCase) -> void:
	t.begin("MAP04-C 巨像称包：超重 0 / 1 / 2 档多 0 / 45 / 90 护甲，3 档也只算两档；开战第一笔战记写出来")
	for row in [[0, 0], [1, 45], [2, 90], [3, 90]]:
		var spec := _colossus(row[0])
		var rt := CombatantRuntime.from_spec(spec, 1)
		var key := BattleStats.resource_of_max(BattleStats.MAX_ARMOR)
		t.eq(StatMath.to_int(rt.resources.maximum(key)), row[1], "超重 %d 档：护甲 %d" % row)
		t.eq(StatMath.to_int(rt.resources.current(key)), row[1], "开场就满")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var fight := BattleSim.run(H._spec(1000, []), _colossus(2), rng, 3)
	var rows := _rows(fight, ColossusWeigh.EFFECT)
	t.eq(rows.size(), 1, "称一次")
	if not rows.is_empty():
		t.eq([rows[0].time, rows[0].get_int(&"levels"), rows[0].get_int(&"armor")], [0, 2, 90], "开战那一刻，2 档 90")
		t.check(ColossusWeigh.message(rows[0]).contains("90"), "战记：%s" % ColossusWeigh.message(rows[0]))
	# 回放编解码保留
	var rules: Array[AbilityRule] = []
	var enc := BattleInputCodec.encode(_colossus(1), rules, {})
	var back := BattleInputCodec.decode(enc, rules)
	t.check(back.colossus and back.colossus_load == 1, "回放：巨像与档数留着")
	var m := H._spec(10, [])
	m.mother_revive = true
	t.check(BattleInputCodec.decode(BattleInputCodec.encode(m, rules, {}), rules).mother_revive, "回放：母体复苏留着")


## 正式开局（正常难度、小图）；返回空 = 开不了
static func _start(t: TestCase, c: TestSupport.Content, run_seed: int, who: StringName = &"") -> Array:
	var f := Mine._fresh(c)
	f.meta.grant_unlock(&"main:sunken_mine")
	var ch: CharacterDef = f.character_of(who) if who != &"" else null
	var r := f.begin(f.chapter_of(Mine.MINE), null, run_seed, [], ch, [], Mine._normal(f), &"small")
	if r == null:
		t.check(false, "矿井开局 %d" % run_seed)
		return []
	f.pick_spawn(r.map.entry_ids[0])
	S.settle(f)
	return [f, r]


static func run_in_run(t: TestCase) -> void:
	t.begin("MAP04-C 正式开局：三名首领机会一样、整局固定、读档不换；数值按设计；入图迹象")
	var c := Base._content()
	var seen := {}
	for s in 60:
		var got := _start(t, c, 100 + s)
		if got.is_empty():
			continue
		var f: GameFlow = got[0]
		var r: RunState = got[1]
		var boss := MineCore.boss_of(r)
		seen[boss] = int(seen.get(boss, 0)) + 1
		if s == 0:
			t.check(boss in MineCore.BOSSES, "核心点是三名之一（%s）" % boss)
			t.eq(r.sign_enemy, String(boss), "入图迹象指向这一名")
			if f.save() and f.continue_run():
				t.eq(MineCore.boss_of(f.run), boss, "读档不换首领")
		f.run.dispose()
	t.eq(seen.keys().size(), 3, "60 局三名都出现（%s）" % [seen])
	for k in seen:
		t.check(int(seen[k]) >= 10, "%s 出现 %d 次，大约各三分之一" % [k, seen[k]])
	S.cleanup(SLOT)
	S.cleanup(Mine.SLOT)


## 找一局首领是 [param want] 的种子
static func _with_boss(t: TestCase, c: TestSupport.Content, want: StringName, who: StringName = &"") -> Array:
	for s in 60:
		var got := _start(t, c, 300 + s, who)
		if got.is_empty():
			continue
		if MineCore.boss_of(got[1]) == want:
			return got
		(got[1] as RunState).dispose()
	t.check(false, "找不到首领是 %s 的种子" % want)
	return []


static func _core(r: RunState) -> MapNode:
	for id in r.map.node_ids():
		if r.map.get_node(id).type == &"core":
			return r.map.get_node(id)
	return null


static func run_boss_numbers(t: TestCase) -> void:
	t.begin("MAP04-C 首领数值（正常难度核心点）：母体生命约 1668、格挡约 3；巨像生命约 1524、格挡约 5；天生武器伤害 36 / 81")
	var c := Base._content()
	for want: StringName in MineCore.BOSSES:
		var got := _with_boss(t, c, want)
		if got.is_empty():
			continue
		var r: RunState = got[1]
		var spec := EnemyKit.spec_of(_core(r).content, r.enemies, r.pool, r.items, true)
		var rt := CombatantRuntime.from_spec(spec, 1)
		var hp := StatMath.to_float(spec.max_hp)
		var block := StatMath.to_float(rt.stat(BattleStats.BLOCK))
		if want == &"mycelium_mother":
			t.check(absf(hp - 1668.0) <= 31.0, "母体生命 %s" % hp)
			t.check(absf(block - 3.0) <= 0.5, "母体格挡 %s" % block)
			t.check(spec.mother_revive, "母体带复苏")
		elif want == &"counterweight_colossus":
			t.check(absf(hp - 1524.0) <= 26.0, "巨像生命 %s" % hp)
			t.check(absf(block - 5.0) <= 0.5, "巨像格挡 %s" % block)
			t.check(spec.colossus, "巨像会称包")
		r.dispose()
	S.cleanup(Mine.SLOT)


static func run_colossus_in_run(t: TestCase) -> void:
	t.begin("MAP04-C 巨像正式战：战前敌情写现在超重几档、多多少护甲，放下东西立刻变；开战的护甲和战前写的一样；首杀记核心胜利")
	var c := Base._content()
	var got := _with_boss(t, c, &"counterweight_colossus", &"marcus")     # 有负重的角色
	if got.is_empty():
		return
	var r: RunState = got[1]
	var core := _core(r)
	r.player_baseline = CombatantBaseline.with_hp(100000)
	# 背重：包里塞几块铁矿，再把上限压到刚好超重两档
	var heavy := r.items.get_def(&"iron_ore")
	var added: Array[int] = []
	for i in 8:
		var it := ItemInstance.create(heavy)
		it.uid = 900000 + i
		if r.board.try_add(it):
			added.append(it.uid)
	var w := r.carry_weight()
	var cap := 1
	while cap < w and r.encumbrance.level_of(w, cap) > 2:
		cap += 1
	var ch := r.character.duplicate() as CharacterDef
	ch.weight_capacity = cap
	r.set_character(ch)
	var level := r.encumbrance_level()
	t.check(level >= 1, "背到超重（%d 档）" % level)
	r.travel.start_at(core.id)
	r.events.pending_battle = {"node": core.id, "type": "core", "content": core.content, "kind": "node"}
	var hint := preload("res://ui/game/prebattle_screen.gd").colossus_hint(r, r.events.pending_battle_spec())
	t.check(hint.contains("%d 档" % mini(level, 2)) and hint.contains(str(ColossusWeigh.bonus(level))), "战前敌情：%s" % hint)
	# 放下一些再看
	while r.encumbrance_level() >= level and not added.is_empty():
		r.board.remove(added.pop_back())
	var lighter := r.encumbrance_level()
	var hint2 := preload("res://ui/game/prebattle_screen.gd").colossus_hint(r, r.events.pending_battle_spec())
	t.check(lighter < level and hint2 != hint, "放下东西立刻变：%s" % hint2)
	var shown := StatMath.to_int(CombatantRuntime.from_spec(r.events.pending_battle_spec(), 1).resources.maximum(BattleStats.resource_of_max(BattleStats.MAX_ARMOR)))
	var traced: Array = []
	r.events.battle_finished.connect(func(_n: MapNode, done: BattleResult, _w: bool) -> void: traced.append(done))
	r.events.start_pending_battle()
	if traced.is_empty():
		t.check(false, "打了一场")
		return
	var res: BattleResult = traced[0]
	var weigh := _rows(res, ColossusWeigh.EFFECT)
	t.eq(weigh.size(), 1, "战记里称了一次")
	if not weigh.is_empty():
		t.eq(weigh[0].get_int(&"levels"), ColossusWeigh.levels(lighter), "开战档数 = 战前此刻的档数")
	var armor_now := StatMath.to_int(CombatantRuntime.from_spec(r.events.last_battle.get("enemy"), 1).resources.maximum(BattleStats.resource_of_max(BattleStats.MAX_ARMOR))) if r.events.last_battle.get("enemy") != null else -1
	t.eq(armor_now, shown, "开战护甲 %d = 战前显示 %d" % [armor_now, shown])
	r.dispose()
	# 首杀：另开一局，走到核心点按正式结算记一次胜利
	var again := _with_boss(t, c, &"mycelium_mother")
	if again.is_empty():
		return
	var f2: GameFlow = again[0]
	var r2: RunState = again[1]
	var core2 := _core(r2)
	r2.travel.start_at(core2.id)
	r2.events._settle_won(core2, &"core", core2.content)
	t.check(r2.boss_cleared, "首杀记为打掉首领")
	f2.resume()
	t.check(f2.meta.core_clears.has(Mine.MINE), "首杀计入矿井核心胜利")
	r2.dispose()
	S.cleanup(Mine.SLOT)
